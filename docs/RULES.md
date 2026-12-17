# Smart Split — Engineering Rules & Best Practices (`RULES.md`)

> **Authority:** This document defines the binding coding standards, architectural boundaries, BLoC/Cubit patterns, SOLID guidelines, financial invariants, Supabase/Postgres security rules, and quality gates for **Smart Split**. Every AI agent and human contributor must follow these rules without exception.

---

## 1. Clean Architecture & Layer Boundaries

### 1.1 Dependency Flow

```text
+-------------------------------------------------------------------+
|                     PRESENTATION LAYER                            |
|  Pages, Widgets, Theme, l10n, GoRouter, BLoCs & Cubits            |
+---------------------------------+---------------------------------+
                                  | depends on
                                  v
+-------------------------------------------------------------------+
|                        DOMAIN LAYER                               |
|  Entities, Value Objects (Money), UseCases, Strategies,           |
|  Repository Interfaces, Failure & Result<T> (100% Pure Dart)      |
+---------------------------------^---------------------------------+
                                  | implements
+---------------------------------+---------------------------------+
|                         DATA LAYER                                |
|  Drift Tables/DAOs (SSOT), Sync Outbox, Supabase DataSources,     |
|  DTOs/Mappers, Repository Implementations, External Services      |
+-------------------------------------------------------------------+
```

### 1.2 Directory Structure & Allowed Imports

```text
lib/
├── core/
│   ├── config/          # Env config via String.fromEnvironment (--dart-define)
│   ├── constants/       # Route names, sync constants, currency registry
│   ├── di/              # get_it service locator setup (injection.dart)
│   ├── domain/          # Pure Dart: Money, CurrencyCode, Failure, Result<T>, UseCase
│   ├── network/         # ConnectivityMonitor, SupabaseClient wrapper
│   ├── router/          # GoRouter configuration, guards, deep link handlers
│   ├── theme/           # AppTheme, AppColorsExtension, AppTypography, AppSpacing
│   └── utils/           # BlocObserver, formatters, extensions
├── l10n/                # app_en.arb, app_ar.arb, generated localizations
└── features/
    ├── auth/
    │   ├── domain/      # Entities, Repository interfaces, UseCases
    │   ├── data/        # SupabaseAuthDataSource, DTOs, RepositoryImpl
    │   └── presentation/# AuthBloc, AuthState/Event, LoginPage, Widgets
    ├── groups/
    ├── expenses/
    ├── receipt_scanner/
    ├── settlement/
    ├── sync/
    ├── analytics/
    └── export/
```

| Layer | Allowed Imports | Forbidden Imports |
|---|---|---|
| `domain/` | `dart:*`, `equatable`, `core/domain/` | `flutter/*`, `flutter_bloc`, `drift`, `supabase_flutter`, `go_router`, `get_it`, `data/*`, `presentation/*` |
| `data/` | `dart:*`, `domain/*`, `drift`, `supabase_flutter`, `core/network/`, `core/domain/` | `flutter/material.dart` (UI widgets), `flutter_bloc`, `presentation/*` |
| `presentation/` | `flutter/*`, `flutter_bloc`, `bloc_concurrency`, `go_router`, `domain/*`, `core/theme/`, `l10n/` | `data/*` implementations, `drift` tables/DAOs, `supabase_flutter` directly |

### 1.3 Unified Error Handling (`Result<T>` & `Failure`)

Never throw raw exceptions across architectural boundaries. Map all infrastructure errors in `data/` into typed domain `Failure` subclasses.

```dart
// DO: Pure Dart sealed Failure hierarchy + Result type in core/domain/
sealed class Failure extends Equatable {
  const Failure(this.message, {this.code});
  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code});
}

final class StorageFailure extends Failure {
  const StorageFailure(super.message, {super.code});
}

final class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.code});
}

final class ReceiptParseFailure extends Failure {
  const ReceiptParseFailure(super.message, {super.code});
}

final class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.code});
}

// DON'T: Catch generic Object and pass raw Exception strings directly to UI
// catch (e) { emit(state.copyWith(error: e.toString())); } // FORBIDDEN
```

---

## 2. BLoC & Cubit Playbook

### 2.1 Mandatory Selection Matrix (When to Use `Bloc` vs. `Cubit`)

| Component | Type | Reason & Concurrency Rule |
|---|---|---|
| `AuthBloc` | `Bloc` | Handles auth lifecycle events (`AuthStarted`, `AuthSignInRequested`, `AuthSignedOut`, `AuthSessionExpired`) + stream subscription to auth state changes. |
| `GroupsListBloc` | `Bloc` | Subscribes to Drift `watchGroups()` stream (`emit.forEach`), handles create/join/archive events with `droppable()`. |
| `GroupDetailBloc` | `Bloc` | Coordinates multi-stream data (group + members + expenses + simplified debts) and reactive updates. |
| `AddExpenseBloc` | `Bloc` | Validates form inputs, resolves split strategy, executes atomic write via `droppable()` to prevent double-submit. |
| `ReceiptScannerBloc` | `Bloc` | Orchestrates pick -> compress -> Edge Function AI call -> fallback mock; uses `droppable()` so tapping Scan twice doesn't trigger duplicate API calls. |
| `SplitCanvasBloc` | `Bloc` | Event-driven drag-and-drop item assignment, toggle member share, toggle tax/service, live invariant calculation, and commit (`droppable()`). |
| `SettlementBloc` | `Bloc` | Toggle raw vs. simplified debt view + record settlement payments (`droppable()`). |
| `SyncBloc` | `Bloc` | Listens to connectivity changes + drains `sync_outbox` + subscribes to Supabase Realtime; MUST use `sequential()` so outbox mutations never race out of order. |
| `ThemeCubit` | `Cubit` | Synchronous toggle between `ThemeMode.light`, `ThemeMode.dark`, `ThemeMode.system`. |
| `LocaleCubit` | `Cubit` | Synchronous toggle between `Locale('en')` and `Locale('ar')`. |
| `GroupFilterCubit` | `Cubit` | Simple UI tab/filter state (All / Expenses / Balances / Search query). |
| `AnalyticsCubit` | `Cubit` | Loads/computes chart view state from domain summary data for a selected period. |
| `ExportSummaryCubit` | `Cubit` | Triggers PDF or image share generation (`idle -> generating -> ready / error`). |

### 2.2 Event Concurrency (`bloc_concurrency`)

Always specify explicit transformers on `on<Event>(..., transformer: ...)` whenever duplicate triggers or race conditions are possible:

```dart
// DO: Prevent duplicate receipt scans or double-recording a settlement
on<ReceiptScanRequested>(_onScanRequested, transformer: droppable());

// DO: Preserve strict chronological order in offline sync queue
on<SyncOutboxDrainRequested>(_onDrainRequested, transformer: sequential());

// DO: Cancel stale search queries as the user types
on<GroupSearchChanged>(_onSearchChanged, transformer: restartable());

// DON'T: Leave async submission handlers without a concurrency transformer
// on<RecordSettlementSubmitted>(_onSubmit); // Risk of double tap creating 2 payments!
```

### 2.3 State Modeling Rules

- Use `@freezed` for immutable states and events.
- **Data-retaining screens** (Lists, Forms, Split Canvas, Detail screens) MUST use a **single state class with a `Status` enum** (`initial`, `loading`, `success`, `failure`) so existing loaded items remain visible during refreshes or inline errors.
- **Mutually exclusive lifecycle screens** (`AuthState`, `ReceiptScannerState`) MAY use sealed Freezed union constructors (`AuthUnauthenticated`, `AuthAuthenticated`, etc.).

```dart
// DO: Single state with status enum preserves loaded data during reload/error
enum SplitCanvasStatus { initial, calculating, submitting, submitted, failure }

@freezed
class SplitCanvasState with _$SplitCanvasState {
  const factory SplitCanvasState({
    required ReceiptDraft draft,
    required List<GroupMember> members,
    required Map<String, Set<String>> itemAssignments, // itemId -> Set<memberId>
    required Map<String, Money> memberTotals,
    @Default(true) bool distributeTaxAndServiceProportionally,
    @Default(SplitCanvasStatus.initial) SplitCanvasStatus status,
    String? selectedMemberId,
    Failure? failure,
  }) = _SplitCanvasState;
}
```

### 2.4 Subscriptions, Navigation & Side Effects

- **Always prefer `emit.forEach` / `emit.onEach`** inside BLoC event handlers instead of storing manual `StreamSubscription`s. If a manual subscription is unavoidable, cancel it in `close()`.
- **ZERO UI dependencies in BLoC/Cubit:** Never pass `BuildContext`, `GoRouter`, `ScaffoldMessengerState`, or `TextEditingController` into a BLoC or Cubit.
- **Minimize rebuilds:** Always use `BlocSelector` or `buildWhen` / `listenWhen` on widgets so unrelated state changes do not rebuild heavy lists or charts.

```dart
// DO: React to one-off side effects in BlocListener with listenWhen
BlocConsumer<SplitCanvasBloc, SplitCanvasState>(
  listenWhen: (prev, curr) => prev.status != curr.status,
  listener: (context, state) {
    if (state.status == SplitCanvasStatus.submitted) {
      context.pop();
    } else if (state.status == SplitCanvasStatus.failure && state.failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.failure!.message)),
      );
    }
  },
  buildWhen: (prev, curr) =>
      prev.itemAssignments != curr.itemAssignments ||
      prev.memberTotals != curr.memberTotals ||
      prev.status != curr.status,
  builder: (context, state) => SplitCanvasView(state: state),
);
```

### 2.5 Dependency Injection Lifecycle (`get_it`)

- **Screen-scoped BLoCs/Cubits** (`GroupDetailBloc`, `SplitCanvasBloc`, `AddExpenseBloc`, `SettlementBloc`, `AnalyticsCubit`, `ExportSummaryCubit`): register as `registerFactory` and provide via `BlocProvider(create: (_) => sl<...>())` in the route builder so they dispose cleanly on pop.
- **App-wide singletons** (`AuthBloc`, `SyncBloc`, `ThemeCubit`, `LocaleCubit`): register as `registerLazySingleton` and provide above `MaterialApp.router`.

---

## 3. SOLID Principles in Dart & Flutter

### S — Single Responsibility Principle (SRP)
- **UseCases:** Every UseCase exposes **one** `call(...)` method representing one business action (`SimplifyGroupDebtsUseCase`, `AddExpenseUseCase`, `ParseReceiptUseCase`).
- **Widgets:** Every UI section is its own `const StatelessWidget` class (or `StatefulWidget` when owning local animation/scroll controllers). **NEVER** create private helper methods like `Widget _buildSummaryCard()` inside a `Widget` class because Flutter cannot optimize element diffing across method boundaries.

```dart
// DO: Extract a dedicated const StatelessWidget
class NetBalanceBanner extends StatelessWidget {
  const NetBalanceBanner({required this.netBalance, super.key});
  final Money netBalance;

  @override
  Widget build(BuildContext context) { /* ... */ }
}

// DON'T: Helper method returning Widget inside a page class
// Widget _buildNetBalanceBanner(Money balance) { ... } // FORBIDDEN
```

### O — Open/Closed Principle (OCP)
- Adding a new expense split mode (e.g., Shares/Weights, Equal, Exact, Percentage, Itemized Receipt) must NEVER require modifying existing split logic — implement `SplitStrategy`.

```dart
// DO: Strategy interface open for extension, closed for modification
abstract interface class SplitStrategy {
  Result<List<ExpenseSplitAllocation>> calculate({
    required Money totalAmount,
    required List<SplitParticipantInput> participants,
  });
}

final class EqualSplitStrategy implements SplitStrategy { /* ... */ }
final class ExactAmountSplitStrategy implements SplitStrategy { /* ... */ }
final class PercentageSplitStrategy implements SplitStrategy { /* ... */ }
final class ItemizedReceiptSplitStrategy implements SplitStrategy { /* ... */ }
```

### L — Liskov Substitution Principle (LSP)
- Every `SplitStrategy` implementation MUST guarantee:
  1. Returned allocations are non-negative (`minorUnits >= 0`).
  2. `sum(allocations.amount.minorUnits) == totalAmount.minorUnits`.
  3. All returned amounts share `totalAmount.currency`.
- Every `GroupRepository` (local Drift or test fake) MUST honor soft-delete filtering (`deletedAt == null`) consistently.

### I — Interface Segregation Principle (ISP)
- Split large domain contracts by cohesive capability rather than creating a 20-method `DatabaseRepository`:
  - `GroupRepository` (CRUD + watch groups & members)
  - `ExpenseRepository` (CRUD + watch expenses & items)
  - `SettlementRepository` (watch balances + record settlements)
  - `ReceiptScannerRepository` (parse receipt image)
  - `SyncRepository` (outbox push + delta pull + realtime stream)

### D — Dependency Inversion Principle (DIP)
- `domain` UseCases depend ONLY on abstract repository interfaces defined inside `domain/repositories/`.
- `data` repository implementations depend on concrete DAOs/clients and are wired in `core/di/injection.dart`.

---

## 4. Clean Code & Dart Style Standards

- **Strict Static Analysis:** Use `very_good_analysis` in `analysis_options.yaml` with `language: strict-casts: true, strict-inference: true, strict-raw-types: true`.
- **Immutability:** Mark all fields `final`; prefer `const` constructors everywhere possible.
- **No `dynamic` or untyped `Map<String, dynamic>` outside `data/dtos/`:** Convert JSON payloads at the Data boundary immediately.
- **Function Size & Shallow Nesting:** Keep functions under ~35 lines; prefer early returns (`if (...) return Left(...)`) over deep `if/else` pyramids.
- **Naming Conventions:**
  - Files: `snake_case.dart` (`debt_simplifier.dart`, `split_canvas_page.dart`)
  - Classes/Enums/Extensions: `PascalCase`
  - BLoC Events: past-tense or explicit intent (`GroupCreated`, `ReceiptScanRequested`, `ItemAssignedToMember`)
  - BLoC States: noun/adjective (`SplitCanvasState`, `ReceiptScannerSuccess`)
  - Private members: only when genuinely internal; prefer `part` files for Freezed/Drift generated code.

---

## 5. Financial Domain & Algorithm Invariants

### 5.1 `Money` Value Object (`core/domain/money.dart`)

- Stores `final int minorUnits` (e.g., piasters for EGP, cents for USD/EUR, fils/halalas for AED/SAR) and `final CurrencyCode currency`.
- Arithmetic operators (`+`, `-`) MUST assert `currency == other.currency` and throw a domain exception / return `ValidationFailure` on mismatch — **never** silently add USD and EGP!
- Division/percentage/proportional splitting MUST NEVER return `double`; use integer division + **Largest Remainder Method**.

### 5.2 Largest Remainder Method (Tax, Service, Discount & Equal Splits)

When splitting `totalMinorUnits` across `N` weights `[w_0, w_1, ..., w_{N-1}]`:
1. Compute exact floor share for each participant `i`: `floor_i = (totalMinorUnits * w_i) ~/ sumWeights`.
2. Compute remainder `R = totalMinorUnits - sum(floor_i)` (guaranteed `0 <= R < N`).
3. Compute fractional remainder `(totalMinorUnits * w_i) % sumWeights` for each participant `i`.
4. Sort indices descending by fractional remainder (deterministic tie-breaker: stable participant order or lexicographical `memberId`).
5. Add `+1` minor unit to the first `R` participants.
6. **Invariant verified by unit tests:** `sum(finalShares) == totalMinorUnits` ALWAYS.

### 5.3 Minimum Cash Flow Debt Simplification (`DebtSimplifier`)

Given group expenses and completed settlements:
1. Compute each member's net balance in minor units: `net[m] = totalPaidBy[m] - totalOwedBy[m] + settlementsPaid[m] - settlementsReceived[m]`.
2. **Precondition invariant:** `sum(net.values) == 0`.
3. Partition into `creditors` (`net > 0`) and `debtors` (`net < 0`, stored as positive magnitude `owed`).
4. Greedily match the largest debtor with the largest creditor (`transfer = min(debtorAmount, creditorAmount)`), decrement both, emit `SimplifiedTransfer(from: debtor, to: creditor, amount: Money(transfer, currency))`, and repeat until all balances reach `0`.
5. **Complexity:** $O(M \log M)$ where $M$ is group members; guarantees $\le M - 1$ transfers and preserves exact net balance of every member.

---

## 6. Offline-First Drift & Sync Outbox Rules

1. **Client-Generated UUIDs:** Generate UUID v4 (`uuid` package) on the client before writing to Drift so offline entities can be referenced immediately (e.g., adding an expense to an offline-created group).
2. **Atomic Outbox Enqueue:** Every mutation DAO method wraps the entity write AND the `sync_outbox` insert inside `db.transaction(() async { ... })`.
3. **Sync Metadata Columns:** Every synced entity table includes `updatedAt` (UTC `DateTime`), `deletedAt` (nullable UTC `DateTime` for soft deletes), and `syncStatus` (`pending`, `synced`, `failed`).
4. **Never Hard-Delete Synced Rows:** Set `deletedAt = DateTime.now().toUtc()` and enqueue a `DELETE` / `UPSERT` outbox item so other devices learn about the deletion via delta sync.
5. **Idempotency:** Outbox rows carry an `idempotencyKey` (UUID) and `retryCount`. Pushing an already-applied UUID to Supabase uses `UPSERT` (`onConflict: 'id'`), making retries safe.

---

## 7. Supabase PostgreSQL, RLS & Edge Function Rules

### 7.1 PostgreSQL Schema & Performance
- Store monetary amounts in `BIGINT` (`minor_units`), never `FLOAT` or `REAL`.
- Add explicit B-tree `CREATE INDEX` on **every** foreign key column (`group_id`, `expense_id`, `paid_by_member_id`, `user_id`) and on `updated_at` for delta sync queries.
- Use `TIMESTAMPTZ` with `DEFAULT now()` for all timestamps.

### 7.2 Row-Level Security (RLS) Checklist
- Enable RLS on **every** table in `public`: `ALTER TABLE public.<name> ENABLE ROW LEVEL SECURITY;`.
- Always specify `TO authenticated` on policies; **NEVER** use deprecated `auth.role()`.
- Always wrap `auth.uid()` in a scalar subplan: `(select auth.uid())` so Postgres evaluates it once per query instead of per row.
- **NEVER** read `raw_user_meta_data` / `user_metadata` for authorization decisions (users can modify their own `user_metadata`).
- Every `UPDATE` policy MUST have both `USING (...)` and `WITH CHECK (...)`, AND the table MUST have a `SELECT` policy (otherwise Postgres RLS silently returns 0 updated rows).
- Prefer `SECURITY INVOKER` on views (`WITH (security_invoker = true)`) and helper functions. If a membership lookup helper requires `SECURITY DEFINER`, put it in a private non-exposed schema, set `SET search_path = ''`, and validate `(select auth.uid())`.
- For Supabase Storage bucket `receipts`: upsert requires `INSERT`, `SELECT`, and `UPDATE` policies.
- Before finalizing any migration, run `supabase db advisors` (or Supabase MCP `get_advisors`) and fix every security/performance warning.

### 7.3 Gemini AI Edge Function Rules (`supabase/functions/parse-receipt/index.ts`)
- **NEVER** expose `GEMINI_API_KEY` to Flutter. Read via `Deno.env.get("GEMINI_API_KEY")` inside the Edge Function.
- Verify the caller's Supabase JWT (`Authorization: Bearer <jwt>`) via `supabase.auth.getUser()` and return `401` if invalid.
- Validate image MIME type (`image/jpeg`, `image/png`, `image/webp`) and max decoded byte size (`<= 5 MB`) before calling Gemini.
- Use **`@google/genai` (>= 3.8.0)** with model **`gemini-4-hydrogen`** and the **Interactions API** (`client.interactions.create(...)`) with structured JSON output schema.
- **NEVER** use deprecated models (`gemini-1.5-*`, `gemini-2.0-*`, `gemini-2.5-*`) or the deprecated `@google/generative-ai` SDK.
- Always support an explicit **Demo/Fixture Fallback** in Flutter's data layer when running offline or without a live Supabase environment so portfolio reviewers can test the Split Canvas immediately.

---

## 8. UI/UX, Accessibility, RTL & Performance Rules

- **Design Tokens:** Never hardcode hex colors or raw `TextStyle`s inside feature widgets. Read semantic colors via `context.appColors` (`AppColorsExtension`) and typography via `Theme.of(context).textTheme`.
- **Material 3 + Palette:**
  - Primary: Emerald (`#059669` Light / `#10B981` Dark)
  - Secondary: Teal (`#0D9488` Light / `#14B8A6` Dark)
  - Semantic Debt (You Owe): Rose (`#E11D48` Light / `#FB7185` Dark)
  - Semantic Owed (Owed to You): Emerald (`#059669` Light / `#34D399` Dark)
- **Full RTL Support:** Use `EdgeInsetsDirectional`, `Padding`, `AlignmentDirectional`, and `BorderRadiusDirectional`. Test every screen under both `Locale('en')` and `Locale('ar')`.
- **Accessibility:** Minimum `48x48` dp touch targets on interactive icons/buttons; explicit `Semantics` labels on drag targets, chart slices, and balance badges; minimum 4.5:1 text contrast.
- **60/120fps Performance:**
  - Use `CustomScrollView` + `SliverList` / `ListView.builder` for variable-length lists.
  - Wrap complex `CustomPainter` charts and shareable receipt cards in `RepaintBoundary`.
  - Compress camera/gallery receipt images (max width 1600px, JPEG quality 82) before base64/upload.

---

## 9. Testing Pyramid & CI Quality Gates

| Layer | Tooling | Coverage Requirement |
|---|---|---|
| **Domain Core** | `flutter_test` | **100%** of `Money`, `DebtSimplifier`, and all `SplitStrategy` implementations (including Arabic items, 0-remainder invariants, large groups, edge cases). |
| **BLoC / Cubit** | `bloc_test` + `mocktail` | Every BLoC & Cubit has happy-path, validation error, concurrency (`droppable`/`sequential`), and failure-state tests. |
| **Data / Drift** | `NativeDatabase.memory()` | All Drift DAOs tested in-memory, verifying reactive streams, foreign key cascades, soft-deletes, and atomic outbox writes. |
| **Presentation** | `flutter_test` (`pumpWidget`) | Key screens verified under both `Locale('en')` (LTR) and `Locale('ar')` (RTL), Light & Dark themes. |

**CI Pipeline Gate (`.github/workflows/ci.yml`):** Every PR / push must pass:
1. `dart format --output=none --set-exit-if-changed .`
2. `flutter analyze --fatal-infos`
3. `flutter test --coverage`
