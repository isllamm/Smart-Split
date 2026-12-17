# AGENTS.md — Smart Split Engineering Contract

> **Role of this file:** This is the mandatory entry point for any AI coding agent (Antigravity, Claude Code, Codex, Cursor, etc.) or engineer working in the **Smart Split** repository. Read this contract completely before creating, editing, or deleting any file.

---

## 1. Project Identity

**Smart Split** is a production-grade, portfolio-showcase Flutter application for **Offline-First AI Receipt Splitting & Smart Debt Simplification**.

- **Architecture:** Feature-First Clean Architecture (`presentation` → `domain` ← `data`) + SOLID Principles
- **State Management:** `flutter_bloc` (**BLoC** for event-driven/async/concurrency-controlled flows; **Cubit** for synchronous UI & preference state) + `bloc_concurrency` + `freezed`
- **Dependency Injection:** `get_it` (explicit composition root in `lib/core/di/injection.dart`)
- **Navigation:** `go_router` with typed route constants, Auth guards, and Deep Linking (`smartsplit://join/:code`)
- **Local Single Source of Truth (SSOT):** `drift` (SQLite) + `sync_outbox` queue
- **Cloud Backend:** Supabase (PostgreSQL + Row-Level Security + Realtime + Storage + Deno Edge Functions)
- **AI Receipt Parsing:** Google Gemini Multimodal API (`gemini-4-hydrogen` via `@google/genai` >= 3.8.0 `client.interactions.create`) executed **exclusively** inside a Supabase Edge Function
- **UX & Localization:** Material 3 Design System (Emerald / Teal / Slate), Light & Dark Modes, Full Bilingual **English (LTR)** & **Arabic (RTL)**

---

## 2. Mandatory Reading Order

Before writing code for any task, read these files in exact order:

1. `AGENTS.md` (this file — non-negotiable guardrails & execution loop)
2. `docs/RULES.md` (exhaustive rules, DO/DON'T code patterns, BLoC/Cubit matrix, SOLID, Postgres/RLS, testing standards)
3. `docs/PLAN.md` (the 5-phase master technical plan — read the active phase in full)
4. `docs/prototype/index.html` (interactive visual specification, Material 3 color tokens, RTL/LTR behavior, and screen flows)

---

## 3. Non-Negotiable Rules (Hard Guardrails)

Violating any rule below is a blocking defect and must be fixed before completing a task:

1. **Strict Clean Architecture Layer Boundaries:**
   - Dependency direction is strictly `presentation -> domain <- data`.
   - `domain/` MUST be **100% pure Dart**: ZERO imports from `flutter`, `flutter_bloc`, `drift`, `supabase_flutter`, `dio`, or `go_router`.
   - `presentation/` MUST NEVER import `data/` implementations, Drift DAOs, or Supabase clients directly. It interacts with `domain` only via UseCases, Entities, Failures, and BLoC/Cubit abstractions.
2. **Strict BLoC vs. Cubit Selection:**
   - Use **`Bloc`** for flows with distinct user/system events, async side effects, debouncing/throttling, or concurrency transformers (`droppable()`, `restartable()`, `sequential()`).
   - Use **`Cubit`** for simple synchronous UI state, filters, tabs, theme, locale, or single-action export triggers.
   - **ZERO `BuildContext`, `Navigator`, `GoRouter`, `ScaffoldMessenger`, or `showDialog` calls inside any `Bloc` or `Cubit`.** Emit state; react in `BlocListener` / `BlocConsumer` or router `refreshListenable`.
3. **SOLID Principles Everywhere:**
   - **SRP:** Single-purpose UseCases (`CreateGroupUseCase`), single-responsibility Widgets (`const` `StatelessWidget` classes — never `_buildX()` methods returning Widgets).
   - **OCP:** Polymorphic `SplitStrategy` implementations instead of `switch`/`if-else` chains on split types.
   - **LSP:** All repository & strategy implementations must satisfy exact invariants (e.g., sum of splits == total).
   - **ISP:** Focused repository interfaces (`GroupReadRepository`, `GroupWriteRepository`, etc. or narrow domain ports) — never monolithic god-interfaces.
   - **DIP:** `domain` defines abstract contracts; `data` implements them; `get_it` binds them.
4. **Financial Precision Invariant:**
   - **NEVER use `double` or `float` for monetary amounts.**
   - ALWAYS use the `Money` value object (`int minorUnits` + ISO 4217 `CurrencyCode`, e.g., `10050` piasters = `100.50 EGP`).
   - ALWAYS use the **Largest Remainder Method** (Hamilton's method) when allocating shared items, taxes, service charges, or discounts so `sum(allocatedMinorUnits) == totalMinorUnits` with **0 remainder lost**.
   - Debt simplification MUST preserve every member's exact net balance (`sum(netBalances) == 0`).
5. **Offline-First Single Source of Truth (SSOT):**
   - The UI **only** observes reactive streams from `drift` (SQLite).
   - Every local write (create/update/soft-delete) runs inside a Drift transaction that updates the entity table AND inserts a record into `sync_outbox` atomically.
   - Never bypass Drift to write directly from UI to Supabase.
6. **Zero Secrets in Client & Current Gemini SDK Only:**
   - **NEVER** put `GEMINI_API_KEY` or `SUPABASE_SERVICE_ROLE_KEY` in Dart code, `.env` bundled assets, or `--dart-define` client flags.
   - Gemini is called **ONLY** from Supabase Edge Functions using `@google/genai` (`>= 3.8.0`) and model `gemini-4-hydrogen` via `client.interactions.create(...)`.
   - **NEVER** use deprecated models (`gemini-1.5-*`, `gemini-2.0-*`, `gemini-2.5-*`) or deprecated SDKs (`@google/generative-ai`, `google-generativeai`).
7. **Supabase PostgreSQL & RLS Security:**
   - Every table in `public` MUST have `ENABLE ROW LEVEL SECURITY`.
   - Always scope policies with `TO authenticated` and `(select auth.uid())`. **NEVER** use deprecated `auth.role()` or `user_metadata` in RLS/auth logic.
   - `UPDATE` policies MUST specify both `USING` and `WITH CHECK` and require a matching `SELECT` policy.
   - Prefer `SECURITY INVOKER` on functions and views. Storage upsert requires `INSERT` + `SELECT` + `UPDATE` policies.
   - Add explicit B-tree indexes on all Foreign Keys and RLS predicate columns.
8. **Full Bilingual Localization & RTL Support:**
   - **ZERO hardcoded user-facing strings** in presentation widgets. Put every string in `lib/l10n/app_en.arb` and `lib/l10n/app_ar.arb`.
   - Use directional layout APIs (`EdgeInsetsDirectional`, `AlignmentDirectional`, `BorderRadiusDirectional`, `TextAlign.start`) so Arabic RTL mirrors cleanly.
9. **Mandatory Verification Gate:**
   - Never mark a task complete without running and passing:
     - `flutter analyze` (must exit 0 with zero warnings/infos)
     - `dart format --output=none --set-exit-if-changed .`
     - `flutter test` (all unit, BLoC, DAO, and widget tests passing)
   - Update the relevant checkboxes `[x]` in `docs/PLAN.md` when a task or phase deliverable is verified.

---

## 4. Standard Agent Execution Protocol

Follow this exact 6-step loop for every feature or fix:

1. **Locate & Read:** Read the active phase specification in `docs/PLAN.md`, relevant rules in `docs/RULES.md`, and inspect the screen/tokens in `docs/prototype/index.html`.
2. **Test First (Red):** Write unit tests for `domain` entities, strategies, and UseCases (or `bloc_test` specs for new BLoCs/Cubits) before implementing business logic.
3. **Implement Cleanly (Green):** Implement `domain` -> `data` -> `presentation` layers strictly respecting boundaries and SOLID principles.
4. **Code Generation:** Whenever `@freezed`, `@JsonSerializable`, or `@DriftDatabase` files change, run:
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```
   And whenever `.arb` localization files change, run:
   ```bash
   flutter gen-l10n
   ```
5. **Verify:** Run `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, and `flutter test` (plus `supabase db advisors` / `get_advisors` if touching SQL/RLS).
6. **Report & Update Plan:** Mark completed items in `docs/PLAN.md` and report exact files changed, commands run, and observed test counts.
