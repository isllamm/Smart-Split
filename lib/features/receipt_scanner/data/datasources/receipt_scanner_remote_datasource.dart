import 'dart:convert';
import 'dart:typed_data';

import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/features/receipt_scanner/data/dtos/parsed_receipt_dto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Remote datasource invoking the authenticated `parse-receipt` Edge Function.
abstract interface class ReceiptScannerRemoteDataSource {
  /// Sends base64 image data to Gemini 4 Hydrogen via Supabase Edge Function.
  Future<ParsedReceiptDto> parseReceipt({
    required Uint8List imageBytes,
    required String mimeType,
    required CurrencyCode defaultCurrency,
  });
}

/// Supabase-backed implementation of [ReceiptScannerRemoteDataSource].
class SupabaseReceiptScannerRemoteDataSource
    implements ReceiptScannerRemoteDataSource {
  /// Creates a [SupabaseReceiptScannerRemoteDataSource].
  const new(this._supabaseClient);

  final SupabaseClient? _supabaseClient;

  @override
  Future<ParsedReceiptDto> parseReceipt({
    required Uint8List imageBytes,
    required String mimeType,
    required CurrencyCode defaultCurrency,
  }) async {
    final client = _supabaseClient;
    if (client == null) {
      throw StateError(
        'Supabase is not configured. Use the sample bilingual receipt or '
        'provide SUPABASE_URL & SUPABASE_PUBLISHABLE_KEY via --dart-define.',
      );
    }

    final response = await client.functions
        .invoke(
          'parse-receipt',
          body: {
            'imageBase64': base64Encode(imageBytes),
            'mimeType': mimeType,
            'defaultCurrency': defaultCurrency.code,
          },
        )
        .timeout(const Duration(seconds: 25));

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ParsedReceiptDto.fromJson(data);
    }
    if (data is String) {
      final decoded = jsonDecode(data);
      if (decoded is Map<String, dynamic>) {
        return ParsedReceiptDto.fromJson(decoded);
      }
    }
    throw const FormatException(
      'Unexpected response payload from Edge Function.',
    );
  }
}
