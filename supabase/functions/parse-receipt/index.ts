import { GoogleGenAI } from "@google/genai";
import { createClient } from "@supabase/supabase-js";

const MAX_DECODED_BYTES = 5 * 1024 * 1024;
const ALLOWED_MIME_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);
const ALLOWED_CURRENCIES = new Set(["EGP", "USD", "SAR", "AED", "EUR"]);

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const receiptJsonSchema = {
  type: "object",
  properties: {
    merchantName: {
      type: "string",
      description: "Merchant or restaurant name printed on the receipt.",
    },
    receiptDate: {
      type: ["string", "null"],
      description: "ISO date YYYY-MM-DD if visible, otherwise null.",
    },
    currencyCode: {
      type: "string",
      enum: ["EGP", "USD", "SAR", "AED", "EUR"],
      description: "Detected ISO 4217 currency code.",
    },
    items: {
      type: "array",
      items: {
        type: "object",
        properties: {
          name: {
            type: "string",
            description: "Item name preserving Arabic or English text.",
          },
          quantity: {
            type: "integer",
            description: "Item quantity as a positive integer.",
          },
          unitPriceMinorUnits: {
            type: "integer",
            description: "Single unit price multiplied by 100 (integer).",
          },
          totalPriceMinorUnits: {
            type: "integer",
            description: "Line total price multiplied by 100 (integer).",
          },
        },
        required: [
          "name",
          "quantity",
          "unitPriceMinorUnits",
          "totalPriceMinorUnits",
        ],
      },
    },
    subtotalMinorUnits: {
      type: "integer",
      description: "Pre-tax subtotal multiplied by 100 (integer).",
    },
    taxMinorUnits: {
      type: "integer",
      description: "Tax/VAT amount multiplied by 100 (integer, 0 if absent).",
    },
    serviceChargeMinorUnits: {
      type: "integer",
      description: "Service charge multiplied by 100 (integer, 0 if absent).",
    },
    discountMinorUnits: {
      type: "integer",
      description: "Discount amount multiplied by 100 (integer, 0 if absent).",
    },
    grandTotalMinorUnits: {
      type: "integer",
      description: "Final receipt total multiplied by 100 (integer).",
    },
    confidenceScore: {
      type: "number",
      description: "Extraction confidence score between 0.0 and 1.0.",
    },
    warnings: {
      type: "array",
      items: { type: "string" },
      description: "Warnings about unreadable lines, blurry totals, or guesses.",
    },
  },
  required: [
    "merchantName",
    "receiptDate",
    "currencyCode",
    "items",
    "subtotalMinorUnits",
    "taxMinorUnits",
    "serviceChargeMinorUnits",
    "discountMinorUnits",
    "grandTotalMinorUnits",
    "confidenceScore",
    "warnings",
  ],
};

function jsonResponse(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}

function estimateBase64Bytes(base64: string): number {
  const padding = base64.endsWith("==") ? 2 : base64.endsWith("=") ? 1 : 0;
  return Math.floor((base64.length * 3) / 4) - padding;
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }
  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  // 1. Verify caller Supabase JWT.
  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return jsonResponse({ error: "Missing Authorization Bearer token" }, 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const geminiApiKey = Deno.env.get("GEMINI_API_KEY");

  if (!supabaseUrl || !supabaseAnonKey || !geminiApiKey) {
    return jsonResponse({ error: "Server configuration missing" }, 500);
  }

  const supabase = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authHeader } },
  });

  const { data: userData, error: userError } = await supabase.auth.getUser();
  if (userError || !userData?.user) {
    return jsonResponse({ error: "Unauthorized" }, 401);
  }

  // 2. Validate request body.
  let payload: Record<string, unknown>;
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: "Invalid JSON body" }, 400);
  }

  const rawBase64 = typeof payload.imageBase64 === "string"
    ? payload.imageBase64.trim()
    : "";
  const mimeType = typeof payload.mimeType === "string"
    ? payload.mimeType.trim()
    : "";
  const requestedCurrency = typeof payload.defaultCurrency === "string"
    ? payload.defaultCurrency.trim().toUpperCase()
    : "EGP";
  const defaultCurrency = ALLOWED_CURRENCIES.has(requestedCurrency)
    ? requestedCurrency
    : "EGP";

  if (!rawBase64 || !ALLOWED_MIME_TYPES.has(mimeType)) {
    return jsonResponse(
      { error: "Provide valid imageBase64 and mimeType (jpeg/png/webp)." },
      400,
    );
  }

  const cleanBase64 = rawBase64.replace(/^data:image\/\w+;base64,/, "");
  if (estimateBase64Bytes(cleanBase64) > MAX_DECODED_BYTES) {
    return jsonResponse(
      { error: "Receipt image exceeds 5 MB decoded size limit." },
      413,
    );
  }

  // 3. Call Gemini 4 Hydrogen via Interactions API with structured JSON output.
  try {
    const ai = new GoogleGenAI({ apiKey: geminiApiKey });
    const interaction = await ai.interactions.create({
      model: "gemini-4-hydrogen",
      system_instruction:
        "You are an expert bilingual Arabic and English receipt parser. " +
        "Extract every line item, quantity, tax/VAT, service charge, discount, " +
        "and totals accurately from printed or thermal receipts. " +
        "Convert ALL monetary amounts into integer minor units (multiply major amount by 100). " +
        "Preserve Arabic or English item names faithfully. " +
        "If any line or total is blurry or does not add up, note it in warnings[].",
      input: [
        {
          type: "text",
          text:
            `Parse this receipt image. Default currency if unclear: ${defaultCurrency}.`,
        },
        {
          type: "image",
          data: cleanBase64,
          mime_type: mimeType,
        },
      ],
      response_format: {
        type: "text",
        mime_type: "application/json",
        schema: receiptJsonSchema,
      },
      store: false,
    });

    const outputText = interaction.output_text;
    if (!outputText) {
      return jsonResponse({ error: "Empty response from Gemini API" }, 422);
    }

    const parsed = JSON.parse(outputText) as Record<string, unknown>;
    if (!Array.isArray(parsed.items)) {
      return jsonResponse(
        { error: "Parsed receipt did not contain an items array" },
        422,
      );
    }

    return jsonResponse(parsed, 200);
  } catch (error) {
    console.error("parse-receipt error:", error);
    return jsonResponse(
      { error: "Failed to parse receipt via Gemini API" },
      502,
    );
  }
});
