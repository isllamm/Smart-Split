# Smart Split — Master Engineering & Implementation Plan (`PLAN.md`)

> **Audience:** AI coding agents and engineers executing Smart Split from zero to portfolio-ready release.
> **Contract:** Every phase below MUST be implemented in strict compliance with `AGENTS.md`, `docs/RULES.md`, and the visual specification in `docs/prototype/index.html`.

---

## 1. High-Level Architecture

```mermaid
flowchart LR
    subgraph Presentation["Presentation Layer (Flutter + BLoC/Cubit)"]
        UI["Pages & Const Widgets<br/>(LTR / RTL, Light / Dark)"]
        BLOC["BLoCs & Cubits<br/>(bloc_concurrency + freezed)"]
        ROUTER["GoRouter + Deep Links"]
        UI <--> BLOC
        ROUTER --> UI
    end

    subgraph Domain["Domain Layer (100% Pure Dart)"]
        UC["Single-Action UseCases"]
        STRAT["SplitStrategy &<br/>DebtSimplifier"]
        VO["Money (int minorUnits) &<br/>Result / Failure"]
        PORT["Abstract Repository Interfaces"]
        UC --> STRAT
        UC --> VO
        UC --> PORT
    end

    subgraph Data["Data Layer (Offline-First SSOT)"]
        DRIFT["Drift SQLite (SSOT)<br/>+ SyncOutbox Table"]
        SYNC["Sync Engine<br/>(Outbox Push + Delta Pull)"]
        SUPA["Supabase Client<br/>(Auth, Postgres, Realtime, Storage)"]
        EDGE["Supabase Edge Function<br/>(parse-receipt)"]
        GEMINI["Gemini 4 Hydrogen<br/>(@google/genai Interactions API)"]
    end

    BLOC --> UC
    PORT <|.. DRIFT
    PORT <|.. SYNC
    SYNC <--> DRIFT
    SYNC <--> SUPA
    DRIFT -.->|reactive streams| BLOC
    DataSource["ReceiptScannerRemoteDataSource"] --> EDGE
    EDGE --> GEMINI
```

---

## 2. Target Repository Structure

```text
smart_split/
├── AGENTS.md
├── README.md
├── analysis_options.yaml
├── l10n.yaml
├── pubspec.yaml
├── docs/
│   ├── PLAN.md
│   ├── RULES.md
│   └── prototype/
│       └── index.html
├── .github/
│   └── workflows/
│       └── ci.yml
├── supabase/
│   ├── config.toml
│   ├── migrations/
│   │   └── 20261217000000_initial_schema.sql
│   └── functions/
│       └── parse-receipt/
│           ├── deno.json
│           └── index.ts
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── l10n/
│   │   ├── app_en.arb
│   │   └── app_ar.arb
│   ├── core/
│   │   ├── config/
│   │   │   └── app_env.dart
│   │   ├── constants/
│   │   │   ├── route_names.dart
│   │   │   └── sync_constants.dart
│   │   ├── di/
│   │   │   └── injection.dart
│   │   ├── domain/
│   │   │   ├── currency_code.dart
│   │   │   ├── failure.dart
│   │   │   ├── money.dart
│   │   │   ├── result.dart
│   │   │   └── use_case.dart
│   │   ├── network/
│   │   │   └── connectivity_service.dart
│   │   ├── router/
│   │   │   └── app_router.dart
│   │   ├── theme/
│   │   │   ├── app_colors_extension.dart
│   │   │   ├── app_spacing.dart
│   │   │   ├── app_theme.dart
│   │   │   ├── app_typography.dart
│   │   │   └── theme_cubit.dart
│   │   ├── l10n/
│   │   │   └── locale_cubit.dart
│   │   └── utils/
│   │       ├── app_bloc_observer.dart
│   │       └── largest_remainder_allocator.dart
│   └── features/
│       ├── auth/
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── groups/
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── expenses/
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── receipt_scanner/
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── settlement/
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── sync/
│       │   ├── domain/
│       │   ├── data/
│       │   └── presentation/
│       ├── analytics/
│       │   ├── domain/
│       │   └── presentation/
│       └── export/
│           ├── domain/
│           ├── data/
│           └── presentation/
└── test/
    ├── core/domain/
    ├── features/
    │   ├── groups/
    │   ├── expenses/
    │   ├── receipt_scanner/
    │   ├── settlement/
    │   └── sync/
    └── helpers/
```

---

## 3. Locked Package Stack (`pubspec.yaml` Blueprint)

### Runtime Dependencies
- `flutter_localizations` (SDK) + `intl` — Full English (LTR) & Arabic (RTL) localization + currency/date formatting.
- `flutter_bloc` + `bloc_concurrency` — Predictable state management + `droppable()`, `restartable()`, `sequential()` concurrency control.
- `freezed_annotation` + `json_annotation` + `equatable` — Immutable entities, states, events, and DTO serialization.
- `get_it` — Explicit dependency injection container.
- `go_router` — Declarative routing, Auth guards, Deep Linking (`smartsplit://join/:code`).
- `drift` + `sqlite3_flutter_libs` + `path_provider` + `path` — Type-safe reactive SQLite local SSOT & sync outbox.
- `supabase_flutter` — Auth, Postgres REST, Realtime streams, Storage, and Edge Function invocation.
- `image_picker` + `flutter_image_compress` — Camera/Gallery capture + client compression before receipt upload.
- `connectivity_plus` — Network state monitoring to trigger `SyncBloc`.
- `uuid` — Client-generated UUID v4 identifiers for offline-first entity creation.
- `pdf` + `printing` + `share_plus` — Bilingual PDF & shareable image export.
- `fl_chart` — Interactive spending analytics charts (wrapped in `RepaintBoundary`).

### Dev Dependencies
- `build_runner`, `freezed`, `json_serializable`, `drift_dev` — Code generation.
- `bloc_test`, `mocktail` — Deterministic BLoC/Cubit & unit testing.
- `very_good_analysis` — Strict lint rules.

---

## 4. Phase-by-Phase Execution Plan

---

### Phase 1: Foundation, Design System & Financial Domain Core

**Status:** `[x] Completed`

#### 1.1 Goal & Portfolio Value
Establish the clean architecture skeleton, Material 3 bilingual design system (matching `docs/prototype/index.html`), strict static analysis + CI, and a 100%-tested pure Dart financial core (`Money`, Largest Remainder allocator, `SplitStrategy` hierarchy, and `DebtSimplifier`).

#### 1.2 Exact Deliverables & File List
- `pubspec.yaml`, `analysis_options.yaml`, `l10n.yaml`
- `lib/core/config/app_env.dart`
- `lib/core/domain/currency_code.dart`, `money.dart`, `failure.dart`, `result.dart`, `use_case.dart`
- `lib/core/utils/largest_remainder_allocator.dart`, `app_bloc_observer.dart`
- `lib/core/theme/app_colors_extension.dart`, `app_spacing.dart`, `app_typography.dart`, `app_theme.dart`, `theme_cubit.dart`
- `lib/core/l10n/locale_cubit.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_ar.arb`
- `lib/core/constants/route_names.dart`, `lib/core/router/app_router.dart`
- `lib/core/di/injection.dart`
- `lib/features/expenses/domain/entities/expense_split_allocation.dart`
- `lib/features/expenses/domain/strategies/split_strategy.dart` (Equal, Exact, Percentage, ItemizedReceipt)
- `lib/features/settlement/domain/entities/simplified_transfer.dart`, `member_net_balance.dart`
- `lib/features/settlement/domain/services/debt_simplifier.dart`
- `lib/app.dart`, `lib/main.dart`
- `.github/workflows/ci.yml`

#### 1.3 Technical Specifications
1. **`Money` (`lib/core/domain/money.dart`):**
   - Fields: `final int minorUnits`, `final CurrencyCode currency`.
   - `CurrencyCode` enum: `egp('EGP', 'ج.م', 2)`, `usd('USD', r'$', 2)`, `sar('SAR', 'ر.س', 2)`, `aed('AED', 'د.إ', 2)`, `eur('EUR', '€', 2)`.
   - Factory `Money.fromMajorDouble` (strictly for parsing user numeric input once, rounding via `(value * pow(10, decimals)).round()`).
   - Operators `+`, `-` (throw `CurrencyMismatchException` if `currency != other.currency`), unary `-`, `isZero`, `isPositive`, `isNegative`, `abs()`.
2. **`LargestRemainderAllocator` (`lib/core/utils/largest_remainder_allocator.dart`):**
   - `static List<int> allocate({required int totalMinorUnits, required List<int> weights})`
   - Throws `ArgumentError` if `weights.isEmpty`, `totalMinorUnits < 0`, or `sum(weights) <= 0`.
   - Guarantees `result.reduce((a, b) => a + b) == totalMinorUnits`.
3. **`SplitStrategy` (`lib/features/expenses/domain/strategies/split_strategy.dart`):**
   - `EqualSplitStrategy`: equal weights `[1, 1, ..., 1]` via `LargestRemainderAllocator`.
   - `ExactAmountSplitStrategy`: validates `sum(exactAmounts) == totalAmount.minorUnits`; returns `ValidationFailure` on mismatch.
   - `PercentageSplitStrategy`: validates basis points sum to `10000` (100.00%); allocates via `LargestRemainderAllocator`.
   - `ItemizedReceiptSplitStrategy`: takes line items `(itemTotalMinorUnits, assignedMemberIds[])`, splits each item equally among its assignees (Largest Remainder), then distributes `taxMinorUnits + serviceChargeMinorUnits - discountMinorUnits` proportionally by each member's pre-tax subtotal (Largest Remainder). Guards against negative net total (`discount > subtotal + tax + service`).
4. **`DebtSimplifier` (`lib/features/settlement/domain/services/debt_simplifier.dart`):**
   - Input: `List<MemberNetBalance>` (`memberId`, `netMinorUnits`, `currency`).
   - Validates all currencies match and `sum(netMinorUnits) == 0`; returns `ValidationFailure` otherwise.
   - Uses greedy largest-creditor / largest-debtor matching to produce `List<SimplifiedTransfer>` with count $\le M - 1$.
5. **Theme Tokens (`AppColorsExtension`):**
   - Light: `background: #F8FAFC`, `surface: #FFFFFF`, `surfaceVariant: #F1F5F9`, `primary: #059669`, `secondary: #0D9488`, `owedPositive: #059669`, `debtNegative: #E11D48`, `warning: #D97706`, `textPrimary: #0F172A`, `textSecondary: #475569`, `border: #E2E8F0`.
   - Dark: `background: #0B1120`, `surface: #111827`, `surfaceVariant: #1E293B`, `primary: #10B981`, `secondary: #14B8A6`, `owedPositive: #34D399`, `debtNegative: #FB7185`, `warning: #FBBF24`, `textPrimary: #F8FAFC`, `textSecondary: #94A3B8`, `border: #1E293B`.
6. **Router & Deep Links (`app_router.dart`):**
   - Routes: `/groups`, `/groups/:groupId`, `/groups/:groupId/scan`, `/groups/:groupId/split`, `/groups/:groupId/settle`, `/groups/:groupId/analytics`, `/auth`, `/join/:inviteCode`.

#### 1.4 Agent Execution Checklist
- [x] Initialize Flutter project (`flutter create --org org.smartsplit --project-name smart_split .`) and configure `pubspec.yaml` + `analysis_options.yaml` (`very_good_analysis`).
- [x] Configure `l10n.yaml` + `app_en.arb` + `app_ar.arb` and generate localizations.
- [x] Implement `Money`, `CurrencyCode`, `Failure`, `Result<T>`, `UseCase`, and `LargestRemainderAllocator`.
- [x] Write unit tests for `Money` & `LargestRemainderAllocator` BEFORE strategy implementation.
- [x] Implement all 4 `SplitStrategy` classes + `DebtSimplifier` and achieve 100% test pass.
- [x] Implement `AppColorsExtension`, `AppTheme`, `ThemeCubit`, `LocaleCubit`, `AppBlocObserver`, `GoRouter` skeleton, and `get_it` setup.
- [x] Add `.github/workflows/ci.yml` (`dart format`, `flutter analyze --fatal-infos`, `flutter test`).

#### 1.5 Testing & Verification Plan
- `test/core/domain/money_test.dart`: currency mismatch error, arithmetic, minor-unit conversion.
- `test/core/utils/largest_remainder_allocator_test.dart`: `10000` / 3 = `[3334, 3333, 3333]`, weighted distribution, single weight, zero total.
- `test/features/expenses/domain/split_strategy_test.dart`: all 4 strategies, discount > 0, tax + service compounding, unassigned item validation failure.
- `test/features/settlement/domain/debt_simplifier_test.dart`: chain `A->B->C` reduces to `A->C`, cyclic `A->B->C->A` reduces to 0 transfers, 5-member complex graph, sum-of-balances != 0 rejection.
- Commands: `dart format --output=none --set-exit-if-changed . && flutter analyze --fatal-infos && flutter test`.

#### 1.6 Edge Cases & Pitfalls
- **Pitfall:** Using `double` anywhere inside `ItemizedReceiptSplitStrategy` introduces 1-piaster drift. Keep everything in `int` minor units.
- **Pitfall:** Applying discount after tax vs before tax — follow explicit receipt values: `memberShare = allocate(subtotal + tax + service - discount, weights = memberSubtotals)`.

---

### Phase 2: Offline-First Local Engine (Drift SQLite + BLoC/Cubit)

**Status:** `[x] Completed`

#### 2.1 Goal & Portfolio Value
Deliver a complete, usable offline-first app backed by Drift SQLite with reactive UI streams, manual expense splitting, live group balances, and smart debt settlement (matching Prototype Screens 1, 2, and 4).

#### 2.2 Exact Deliverables & File List
- `lib/core/database/app_database.dart` + `tables/*.dart` + `daos/*.dart`
- `lib/features/groups/domain/` (entities: `Group`, `GroupMember`; repo interface; UseCases: `WatchGroupsUseCase`, `CreateGroupUseCase`, `AddGroupMemberUseCase`)
- `lib/features/groups/data/` (mappers + `GroupRepositoryImpl`)
- `lib/features/groups/presentation/` (`GroupsListBloc`, `GroupDetailBloc`, `GroupFilterCubit`, `GroupsDashboardPage`, `GroupDetailPage`, `CreateGroupSheet`)
- `lib/features/expenses/domain/` (entities: `Expense`, `ExpenseItem`, `ExpenseCategory`; repo interface; UseCases: `WatchGroupExpensesUseCase`, `AddManualExpenseUseCase`, `SoftDeleteExpenseUseCase`)
- `lib/features/expenses/data/` (mappers + `ExpenseRepositoryImpl`)
- `lib/features/expenses/presentation/` (`AddExpenseBloc`, `AddExpenseBottomSheet`)
- `lib/features/settlement/domain/` (entities: `Settlement`; repo interface; UseCases: `WatchGroupSettlementSummaryUseCase`, `RecordSettlementUseCase`)
- `lib/features/settlement/data/` (`SettlementRepositoryImpl`)
- `lib/features/settlement/presentation/` (`SettlementBloc`, `SettlementPage`)

#### 2.3 Technical Specifications (Drift Tables)
All IDs are `TextColumn` (client-generated UUID v4). All monetary fields are `IntColumn` (minor units).
1. **`groups_table`**: `id` (PK), `name`, `currency_code`, `invite_code`, `created_by_user_id` (nullable while guest), `created_at`, `updated_at`, `deleted_at` (nullable), `sync_status` (text enum).
2. **`group_members_table`**: `id` (PK), `group_id` (FK), `user_id` (nullable), `display_name`, `avatar_color_hex`, `is_current_user` (bool), `created_at`, `updated_at`, `deleted_at`, `sync_status`.
3. **`expenses_table`**: `id` (PK), `group_id` (FK), `title`, `merchant_name` (nullable), `category` (text enum), `paid_by_member_id` (FK), `total_minor_units` (int), `subtotal_minor_units` (int), `tax_minor_units` (int), `service_minor_units` (int), `discount_minor_units` (int), `currency_code`, `split_type` (text enum), `receipt_image_path` (nullable), `incurred_at`, `updated_at`, `deleted_at`, `sync_status`.
4. **`expense_items_table`**: `id` (PK), `expense_id` (FK), `name`, `quantity` (int), `unit_price_minor_units` (int), `total_price_minor_units` (int), `assigned_member_ids_json` (text JSON array), `updated_at`, `deleted_at`.
5. **`expense_splits_table`**: `id` (PK), `expense_id` (FK), `member_id` (FK), `owed_minor_units` (int), `updated_at`, `deleted_at`.
6. **`settlements_table`**: `id` (PK), `group_id` (FK), `from_member_id` (FK), `to_member_id` (FK), `amount_minor_units` (int), `currency_code`, `settled_at`, `updated_at`, `deleted_at`, `sync_status`.
7. **`sync_outbox_table`**: `id` (PK), `entity_type`, `entity_id`, `operation` (`upsert` | `delete`), `payload_json`, `idempotency_key`, `retry_count` (int default 0), `last_error` (nullable), `created_at`.

**BLoC Events & Concurrency:**
- `GroupsListBloc`: `GroupsWatchStarted` (`emit.forEach` on `WatchGroupsUseCase`), `GroupCreated` (`droppable()`), `GroupSoftDeleted` (`droppable()`).
- `GroupDetailBloc`: `GroupDetailStarted(groupId)` combining group stream + expenses stream + settlement summary stream.
- `AddExpenseBloc`: `AddExpenseTitleChanged`, `AddExpenseAmountChanged`, `AddExpenseSplitTypeChanged`, `AddExpenseSubmitted` (`droppable()`).
- `SettlementBloc`: `SettlementWatchStarted(groupId)`, `SettlementViewModeToggled(showSimplified)`, `SettlementRecorded(from, to, amount)` (`droppable()`).

#### 2.4 Agent Execution Checklist
- [x] Define all 7 Drift tables and 4 DAOs (`GroupsDao`, `ExpensesDao`, `SettlementsDao`, `SyncOutboxDao`) and run `build_runner`.
- [x] Implement Domain Entities, Repository interfaces, and UseCases for Groups, Expenses, and Settlements.
- [x] Implement Data Mappers & RepositoryImpls ensuring atomic Drift transactions (`entity write + sync_outbox enqueue`).
- [x] Write in-memory Drift DAO tests (`NativeDatabase.memory()`).
- [x] Implement `GroupsListBloc`, `GroupDetailBloc`, `AddExpenseBloc`, `SettlementBloc`, and `GroupFilterCubit` + `bloc_test` suites.
- [x] Build UI Pages (`GroupsDashboardPage`, `GroupDetailPage`, `AddExpenseBottomSheet`, `SettlementPage`) matching Prototype Screens 1, 2, and 4 using `const` widgets and `EdgeInsetsDirectional`.
- [x] Write LTR & RTL Widget tests for Dashboard, Group Detail, and Settlement pages.

#### 2.5 Testing & Verification Plan
- `test/features/groups/data/groups_dao_test.dart`: reactive `watchGroups()` emits on insert/soft-delete; `sync_outbox` row created atomically inside same transaction.
- `test/features/settlement/presentation/settlement_bloc_test.dart`: `blocTest` verifying `droppable()` prevents duplicate payment recording + switches raw vs simplified transfers.
- `test/features/groups/presentation/groups_dashboard_page_test.dart`: renders in English (LTR) and Arabic (RTL) without overflow in Light & Dark theme.

#### 2.6 Edge Cases & Pitfalls
- **Pitfall:** Deleting a group member who already has expenses or settlements breaks foreign-key math. Either prevent removing members with non-zero ledger history (return `ValidationFailure`) or soft-archive them while keeping historical ledger rows intact.
- **Pitfall:** Remember `sqlite3_flutter_libs` and `PRAGMA foreign_keys = ON;` in Drift `beforeOpen`.

---

### Phase 3: AI Receipt Scanner (Gemini via Supabase Edge Function) & Interactive Split Canvas

**Status:** `[x] Completed`

#### 3.1 Goal & Portfolio Value
Implement the signature portfolio showcase feature: secure Multimodal Gemini AI receipt parsing via Supabase Edge Function + interactive Drag-and-Drop & Tap-to-Assign Split Canvas with live Largest Remainder tax/service allocation (matching Prototype Screen 3).

> **Mandatory Pre-Code Check:** Before writing Edge Function TypeScript code in this phase, call Gemini Docs MCP (`gemini_get_doc`) to verify current `interactions.create` structured JSON `response_format` syntax.

#### 3.2 Exact Deliverables & File List
- `supabase/functions/parse-receipt/deno.json`
- `supabase/functions/parse-receipt/index.ts`
- `lib/features/receipt_scanner/domain/entities/parsed_receipt.dart`, `parsed_receipt_item.dart`
- `lib/features/receipt_scanner/domain/repositories/receipt_scanner_repository.dart`
- `lib/features/receipt_scanner/domain/usecases/parse_receipt_use_case.dart`, `commit_split_receipt_use_case.dart`
- `lib/features/receipt_scanner/data/datasources/receipt_image_compressor.dart`, `receipt_scanner_remote_datasource.dart`, `receipt_scanner_demo_fixture_datasource.dart`
- `lib/features/receipt_scanner/data/dtos/parsed_receipt_dto.dart`
- `lib/features/receipt_scanner/data/repositories/receipt_scanner_repository_impl.dart`
- `lib/features/receipt_scanner/presentation/bloc/receipt_scanner_bloc.dart`
- `lib/features/receipt_scanner/presentation/bloc/split_canvas_bloc.dart`
- `lib/features/receipt_scanner/presentation/pages/receipt_scanner_page.dart`, `split_canvas_page.dart`
- `lib/features/receipt_scanner/presentation/widgets/` (member `DragTarget` pills, `Draggable` receipt item cards, live invariant footer, tax/service toggles)

#### 3.3 Technical Specifications
1. **Edge Function (`supabase/functions/parse-receipt/index.ts`):**
   - Import `{ GoogleGenAI } from "npm:@google/genai@^3.8.0"`.
   - Model: `"gemini-4-hydrogen"` via `client.interactions.create(...)`.
   - Auth check: validate `Authorization` Bearer JWT via Supabase `auth.getUser()`; return `401` if unauthorized.
   - Input payload: `{ imageBase64: string, mimeType: "image/jpeg" | "image/png" | "image/webp", defaultCurrency: string }`. Reject decoded size `> 5MB` (`413`).
   - Structured Output JSON Schema:
     ```json
     {
       "merchantName": "string",
       "receiptDate": "YYYY-MM-DD | null",
       "currencyCode": "EGP | USD | SAR | AED | EUR",
       "items": [
         {
           "name": "string",
           "quantity": 1,
           "unitPriceMinorUnits": 12500,
           "totalPriceMinorUnits": 12500
         }
       ],
       "subtotalMinorUnits": 65000,
       "taxMinorUnits": 9100,
       "serviceChargeMinorUnits": 7800,
       "discountMinorUnits": 0,
       "grandTotalMinorUnits": 81900,
       "confidenceScore": 0.96,
       "warnings": []
     }
     ```
   - System prompt instructs Gemini to support both **Arabic and English** printed/thermal receipts, return integer minor units (`x100`), and flag unreadable totals in `warnings[]`.
2. **Flutter Remote + Demo Fallback (`ReceiptScannerRepositoryImpl`):**
   - Calls `supabase.functions.invoke('parse-receipt', body: ...)` with a 25s timeout.
   - If `AppEnv.useDemoFixtures` is true OR user chooses "Try Sample Receipt" (bilingual Zooba restaurant demo), loads deterministic local fixture so reviewers can test without an active Gemini billing key.
3. **`SplitCanvasBloc` Events & Invariants:**
   - `SplitCanvasInitialized(parsedReceipt, members)`
   - `SplitMemberSelected(memberId)`
   - `ItemMemberToggled(itemId, memberId)` (supports both tap-to-toggle & Drag-and-Drop drop handler!)
   - `ItemSplitAllToggled(itemId)`
   - `ItemEdited(itemId, name, totalMinorUnits)` (allows manual correction if OCR misread a line)
   - `TaxServiceDistributionToggled(proportional)`
   - `SplitCanvasConfirmed(paidByMemberId)` (`droppable()`) -> delegates math to `ItemizedReceiptSplitStrategy`, verifies `sum(memberTotals) == receiptGrandTotal`, saves Expense + Items + Splits atomically to Drift + `sync_outbox`.

#### 3.4 Agent Execution Checklist
- [x] Verify Interactions API structured output syntax via Gemini Docs MCP.
- [x] Implement `supabase/functions/parse-receipt/index.ts` with JWT auth, size/MIME guard, `@google/genai`, and `gemini-4-hydrogen`.
- [x] Implement `ReceiptImageCompressor` and `ParsedReceiptDto` (freezed + json_serializable).
- [x] Implement `ReceiptScannerBloc` (`droppable()`) and `SplitCanvasBloc` (`droppable()` on confirm).
- [x] Implement `ReceiptScannerPage` and `SplitCanvasPage` with `Draggable<String>` / `DragTarget<String>`, tap-to-assign, haptic feedback, and live invariant badge (`0.00 diff`).
- [x] Add "Try Sample Bilingual Receipt" action for instant offline portfolio demonstration.

#### 3.5 Testing & Verification Plan
- `test/features/receipt_scanner/data/parsed_receipt_dto_test.dart`: deserialization of Arabic/English receipt JSON + validation of missing/negative fields.
- `test/features/receipt_scanner/presentation/split_canvas_bloc_test.dart`: drag/drop assignment, multi-member item splitting, editing price recalculates totals, unassigned items block confirmation with `ValidationFailure`.
- `test/features/receipt_scanner/presentation/split_canvas_page_test.dart`: widget test simulating item tap & drag-drop in LTR and RTL.

#### 3.6 Edge Cases & Pitfalls
- **Pitfall:** Gemini OCR subtotal != sum of extracted line items (e.g. truncated line or service fee included in item). Show an explicit warning banner in `SplitCanvasPage` and recompute live subtotal from editable items so math always reconciles cleanly.
- **Pitfall:** Large camera photos (> 8MB) timing out Edge Function. Always compress to max 1600px width before encoding base64.

---

### Phase 4: Supabase Auth, Cloud Postgres Schema, RLS, Realtime & Offline Sync Engine

**Status:** `[x] Completed`

#### 4.1 Goal & Portfolio Value
Connect the offline-first local Drift database to a multi-user Supabase cloud backend with enterprise-grade PostgreSQL indexing, zero-trust Row-Level Security, bidirectional incremental sync (`SyncOutbox` + `updated_at` cursor), Realtime updates, and Deep Linking (`smartsplit://join/:inviteCode`).

#### 4.2 Exact Deliverables & File List
- `supabase/migrations/20261217000000_initial_schema.sql` (tables, FK indexes, RLS policies, Storage `receipts` bucket policies, Realtime publication)
- `lib/features/auth/` (`AuthBloc`, `AuthRepositoryImpl`, `LoginPage`, guest-to-authenticated account linking)
- `lib/features/sync/domain/repositories/sync_repository.dart`, `usecases/sync_outbox_use_case.dart`, `usecases/pull_deltas_use_case.dart`
- `lib/features/sync/data/` (`SupabaseSyncDataSource`, `SyncRepositoryImpl`)
- `lib/features/sync/presentation/bloc/sync_bloc.dart` (`sequential()` concurrency)
- `lib/features/groups/domain/usecases/join_group_by_invite_code_use_case.dart`
- Deep link routing in `lib/core/router/app_router.dart`

#### 4.3 Technical Specifications (PostgreSQL Schema & RLS)
1. **Tables:** `profiles`, `groups`, `group_members`, `expenses`, `expense_items`, `expense_splits`, `settlements`.
2. **Required Indexes:**
   ```sql
   CREATE INDEX idx_group_members_group_id ON public.group_members (group_id);
   CREATE INDEX idx_group_members_user_id ON public.group_members (user_id);
   CREATE INDEX idx_expenses_group_updated ON public.expenses (group_id, updated_at);
   CREATE INDEX idx_expense_items_expense_id ON public.expense_items (expense_id);
   CREATE INDEX idx_expense_splits_expense_id ON public.expense_splits (expense_id);
   CREATE INDEX idx_settlements_group_updated ON public.settlements (group_id, updated_at);
   ```
3. **RLS Pattern (applied to every table):**
   - Enable RLS: `ALTER TABLE public.expenses ENABLE ROW LEVEL SECURITY;`
   - Membership predicate using `(select auth.uid())` and `TO authenticated` (NEVER `auth.role()` or `user_metadata`):
     ```sql
     CREATE POLICY "Group members can select expenses"
     ON public.expenses FOR SELECT
     TO authenticated
     USING (
       EXISTS (
         SELECT 1 FROM public.group_members gm
         WHERE gm.group_id = expenses.group_id
           AND gm.user_id = (select auth.uid())
           AND gm.deleted_at IS NULL
       )
     );

     CREATE POLICY "Group members can update expenses"
     ON public.expenses FOR UPDATE
     TO authenticated
     USING (
       EXISTS (
         SELECT 1 FROM public.group_members gm
         WHERE gm.group_id = expenses.group_id
           AND gm.user_id = (select auth.uid())
           AND gm.deleted_at IS NULL
       )
     )
     WITH CHECK (
       EXISTS (
         SELECT 1 FROM public.group_members gm
         WHERE gm.group_id = expenses.group_id
           AND gm.user_id = (select auth.uid())
           AND gm.deleted_at IS NULL
       )
     );
     ```
   - Storage `receipts` bucket policies: separate `SELECT`, `INSERT`, and `UPDATE` policies scoped to authenticated group members (`storage.foldername(name)[1]` = `group_id`).
   - Run `supabase db advisors` / MCP `get_advisors` before finalizing!
4. **Sync Engine (`SyncBloc`):**
   - Uses `sequential()` transformer on all sync events (`SyncTriggered`, `SyncConnectivityRestored`, `SyncRealtimeEventReceived`).
   - **Push:** Reads pending `sync_outbox` rows ordered by `created_at ASC`; upserts to Supabase with `onConflict: 'id'`; marks Drift row `syncStatus = synced` and deletes outbox row on success; increments `retryCount` with exponential backoff on transient network error.
   - **Pull:** Queries rows where `updated_at > lastSyncedAt` per joined `group_id`, applies LWW (`remote.updatedAt >= local.updatedAt`) inside a Drift transaction (skipping rows that currently have unsent local `pending` outbox entries!).
   - **Realtime:** Subscribes to `postgres_changes` on `expenses` and `settlements` filtered by active group IDs and triggers delta pull.

#### 4.4 Agent Execution Checklist
- [x] Write SQL schema + FK indexes + RLS policies + Storage bucket policies in `supabase/migrations/`.
- [x] Audit SQL migration statically against Supabase RLS/security rules (no `auth.role()`, no `user_metadata`, scalar `(SELECT auth.uid())`, all FKs indexed, `SECURITY INVOKER` public RPC, ready for `supabase db advisors` once a Smart Split cloud project is linked).
- [x] Implement `AuthBloc` + `LoginPage` + Guest mode migration (attaches local offline groups to `user_id` upon sign-in).
- [x] Implement `SyncRepositoryImpl` (Push outbox + Pull delta + Realtime) and `SyncBloc` (`sequential()`).
- [x] Configure `GoRouter` deep link redirect + `/join/:inviteCode` handler + iOS/Android URL scheme metadata.
- [x] Write unit tests for Sync conflict resolution (local pending protection + LWW) and `AuthBloc` (`bloc_test`).

#### 4.5 Testing & Verification Plan
- `test/features/sync/data/sync_repository_impl_test.dart`: verifies outbox FIFO ordering, retry count increment on `NetworkFailure`, and that remote delta does NOT overwrite a row with an unsynced local `pending` outbox entry.
- `test/features/auth/presentation/auth_bloc_test.dart`: sign in, sign out, session expiration, guest mode transition.
- Database check: `supabase db advisors` passes clean.

#### 4.6 Edge Cases & Pitfalls
- **Pitfall:** Realtime echo loop (pushing an expense triggers a Postgres Realtime event back to the same device). Guard by checking `updated_at` / local outbox state and keeping Drift upserts idempotent.
- **Pitfall:** Joining a group by `invite_code` via RLS when the user isn't a member yet! Expose a narrow `SECURITY INVOKER` or audited RPC `join_group_by_invite_code(p_invite_code text)` (with explicit `(select auth.uid()) IS NOT NULL` check, or private-schema `SECURITY DEFINER` returning only the joined `group_id`) rather than opening `SELECT` on `groups` to all authenticated users.

---

### Phase 5: Analytics, PDF/Image Export, Animations & Portfolio Showcase

**Status:** `[x] Completed`

#### 5.1 Goal & Portfolio Value
Elevate the app from "working" to "memorable in a 30-second recruiter demo": smooth Material 3 animations, bilingual Spending Analytics (Prototype Screen 5), WhatsApp-ready shareable Receipt Card & PDF Export, full test coverage, and polished GitHub presentation.

#### 5.2 Exact Deliverables & File List
- `lib/features/analytics/domain/entities/group_analytics_summary.dart`
- `lib/features/analytics/domain/usecases/compute_group_analytics_use_case.dart`
- `lib/features/analytics/presentation/cubit/analytics_cubit.dart`
- `lib/features/analytics/presentation/pages/analytics_page.dart` + `widgets/` (Donut chart, Top Spender card, Member Contribution bars wrapped in `RepaintBoundary`)
- `lib/features/export/domain/usecases/generate_settlement_pdf_use_case.dart`
- `lib/features/export/presentation/cubit/export_summary_cubit.dart`
- `lib/features/export/presentation/widgets/shareable_summary_card.dart`
- Integration tests + updated `README.md` with real screenshots/GIFs & architecture diagrams.

#### 5.3 Technical Specifications
1. **`AnalyticsCubit`:** Computes category totals, per-member paid vs. fair-share breakdown, and daily spend timeline purely from `Money` integers (percentages calculated for display only at presentation boundary).
2. **`ExportSummaryCubit`:**
   - States: `ExportInitial`, `ExportGenerating`, `ExportSuccess(filePath)`, `ExportFailure(failure)`.
   - **PDF Export (`pdf` package):** Bundles an Arabic-capable TTF font (e.g. Noto Sans Arabic / Cairo asset) so Arabic merchant names and RTL labels render cleanly without tofu boxes (`□□□`).
   - **Image Card Export:** Renders `ShareableSummaryCard` off-screen or inside a `RepaintBoundary` (`pixelRatio: 3.0`) to PNG bytes and shares via `share_plus`.
3. **UX & Motion Polish:**
   - `Hero` transitions on group cards -> group detail header.
   - `SliverAppBar` collapsing summary header on Group Detail.
   - `HapticFeedback.selectionClick()` on Drag & Drop hover/drop and `HapticFeedback.mediumImpact()` on Mark Settled.
   - Accessibility pass: `Semantics` labels verified on every custom painter and drag target.

#### 5.4 Agent Execution Checklist
- [x] Implement `ComputeGroupAnalyticsUseCase` + `AnalyticsCubit` + `AnalyticsPage` (matching Prototype Screen 5).
- [x] Implement `ExportSummaryCubit` + bilingual Arabic/English PDF generator + `RepaintBoundary` share card.
- [x] Add Hero transitions, Slivers, haptic feedback, and `Semantics` labels across all 5 screens.
- [x] Run full test suite (`unit` + `bloc_test` + `Drift DAO` + `LTR/RTL Widget` tests) and verify >= 85% coverage on `domain/` and `BLoCs` (`90.1%` domain, `86.3%` BLoC/Cubit, `88.2%` combined).
- [x] Capture real iPhone 16 Pro iOS Simulator screenshots across all 5 screens + Share Card (EN LTR Light & AR RTL Dark) via `integration_test/screenshot_showcase_test.dart` and embed them in `README.md`.

#### 5.5 Testing & Verification Plan
- `test/features/analytics/domain/compute_group_analytics_use_case_test.dart`: category sums equal total group spend, handles empty group gracefully.
- `test/features/export/domain/generate_settlement_pdf_use_case_test.dart`: outputs non-empty valid PDF bytes (`%PDF-`) for both English and Arabic inputs.
- Final CI gate: `dart format --output=none --set-exit-if-changed . && flutter analyze --fatal-infos && flutter test --coverage`.

#### 5.6 Edge Cases & Pitfalls
- **Pitfall:** Standard `pdf` Helvetica font crashes or renders boxes on Arabic characters! Always load an embedded Arabic TTF font (`pw.Font.ttf(...)`) and set `pw.TextDirection.rtl` when rendering Arabic text in PDFs.
- **Pitfall:** `RepaintBoundary.toImage()` fails if the widget has not completed layout (`SchedulerBinding.instance.endOfFrame`). Always await frame completion or capture a mounted boundary.
