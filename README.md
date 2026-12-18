# Smart Split — Offline-First AI Receipt Splitting & Debt Simplification

[![CI](https://github.com/isllamm/Smart-Split/actions/workflows/ci.yml/badge.svg)](https://github.com/isllamm/Smart-Split/actions/workflows/ci.yml)
[![Live Prototype](https://img.shields.io/badge/Live%20Prototype-GitHub%20Pages-0D9488?logo=githubpages)](https://isllamm.github.io/Smart-Split/)
[![Android APK](https://img.shields.io/github/v/release/isllamm/Smart-Split?color=059669&label=Android%20APK)](https://github.com/isllamm/Smart-Split/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-64748B.svg)](./LICENSE)

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)
![Architecture](https://img.shields.io/badge/Architecture-Clean%20%2B%20SOLID-059669)
![State Management](https://img.shields.io/badge/State-BLoC%20%26%20Cubit-0D9488)
![Backend](https://img.shields.io/badge/Backend-Supabase%20%2B%20Drift-3ECF8E)
![AI](https://img.shields.io/badge/AI-Gemini%204%20Hydrogen-4285F4)

**Smart Split** is a production-grade Flutter portfolio project built to solve real-world group expense & itemized receipt splitting with **zero floating-point drift**, **offline-first SQLite synchronization**, **multimodal AI receipt scanning**, and **graph-based debt simplification** — in both **Arabic (RTL)** and **English (LTR)**.

---

> ### 🤖 Start Here for AI Coding Agents
> Before writing or modifying any code in this repository, read these files in strict order:
> 1. **[AGENTS.md](./AGENTS.md)** — Mandatory guardrails, layer boundaries, financial invariants, security rules, and verification gate.
> 2. **[docs/RULES.md](./docs/RULES.md)** — Explicit DO/DON'T standards for Clean Architecture, BLoC vs. Cubit, SOLID, Drift Outbox, Supabase RLS, and testing.
> 3. **[docs/PLAN.md](./docs/PLAN.md)** — Detailed 5-phase implementation blueprint with checklists, schemas, BLoC specs, and test plans.
> 4. **[docs/prototype/index.html](./docs/prototype/index.html)** — Interactive UI/UX & Material 3 design token specification (Light/Dark, EN/AR RTL).

---

## Key Engineering Highlights

- **Clean Architecture + SOLID Principles:** Strict `presentation → domain ← data` dependency inversion. The `domain/` layer is 100% pure Dart with zero Flutter, Drift, or Supabase dependencies, using polymorphic `SplitStrategy` implementations and focused repository contracts.
- **Disciplined BLoC & Cubit Usage:** `Bloc` + `bloc_concurrency` (`droppable()`, `restartable()`, `sequential()`) for event-driven, concurrency-safe workflows (`ReceiptScannerBloc`, `SplitCanvasBloc`, `SyncBloc`, `SettlementBloc`); `Cubit` for synchronous UI/preference state (`ThemeCubit`, `LocaleCubit`, `GroupFilterCubit`, `AnalyticsCubit`, `ExportSummaryCubit`).
- **Financial Precision (`Money` + Largest Remainder Method):** Monetary values are never stored as `double`. All calculations run on integer minor units (piasters/cents) using the **Largest Remainder Method** for proportional tax, service charge, and discount allocation — guaranteeing `sum(shares) == total` with `0.00` rounding loss.
- **Minimum Cash Flow Debt Simplification:** Greedy graph matching reduces complex multi-member debt webs (e.g., 6 transfers) into the minimal settlement set ($\le M - 1$ transfers) while preserving every member's exact net balance.
- **Offline-First Single Source of Truth (Drift + Sync Outbox):** UI reacts exclusively to Drift SQLite streams. Every mutation atomically writes locally and appends an idempotent entry to `sync_outbox`, syncing with Supabase Postgres + Realtime when online.
- **Zero-Secret AI Receipt Scanning:** Camera/gallery receipt photos are compressed on-device and parsed by **`gemini-4-hydrogen`** (`@google/genai` Interactions API with strict JSON schema) inside a JWT-authenticated **Supabase Edge Function** (`parse-receipt`), with an offline bilingual demo fixture mode.
- **Bilingual RTL/LTR & Light/Dark Material 3 UI:** Full Arabic (`ar`) and English (`en`) localization using directional layouts (`EdgeInsetsDirectional`) and semantic `ThemeExtension` tokens.

---

## Architecture Overview

```mermaid
flowchart TB
    P["Presentation Layer<br/>Material 3 Widgets · GoRouter · BLoC / Cubit"]
    D["Domain Layer (Pure Dart)<br/>Money · LargestRemainderAllocator · SplitStrategy · DebtSimplifier · UseCases"]
    L["Local Data (Drift SQLite SSOT)<br/>Reactive DAOs · Atomic SyncOutbox"]
    R["Cloud Backend (Supabase)<br/>Auth · Postgres + RLS · Realtime · Storage · Edge Function (Gemini 4 Hydrogen)"]

    P --> D
    L -.->|implements| D
    L <-->|SyncBloc sequential queue| R
```

---

## Tech Stack

| Category | Choice | Purpose |
|---|---|---|
| **Framework** | Flutter (Material 3) | Cross-platform UI, Drag & Drop Split Canvas, RTL/LTR |
| **State Management** | `flutter_bloc`, `bloc_concurrency`, `equatable` | Deterministic events/states & concurrency safety |
| **DI & Routing** | `get_it`, `go_router` | Service locator composition root & Deep Links (`smartsplit://join/:code`) |
| **Local Database** | `drift`, `sqlite3_flutter_libs` | Offline-first reactive SSOT & transactional `sync_outbox` |
| **Backend & Auth** | `supabase_flutter` | Auth, PostgreSQL with strict RLS, Realtime, Storage |
| **AI Parsing** | `@google/genai` (`gemini-4-hydrogen`) | Multimodal structured JSON extraction in Deno Edge Function |
| **Export & Charts** | `pdf`, `printing`, `share_plus`, `fl_chart` | Bilingual RTL/LTR PDF reports, WhatsApp share cards, analytics |
| **Quality & CI** | `very_good_analysis`, `bloc_test`, `mocktail` | Strict static linting, unit/DAO/BLoC/widget tests, GitHub Actions |

---

## Interactive Design Prototype

A self-contained interactive prototype covering all 5 core screens—including live **Arabic RTL / English LTR**, **Light / Dark Mode**, **Offline queue simulation**, and a **live Drag-and-Drop / Tap Split Canvas with real integer Largest Remainder math**—is available at:

- **Live Interactive Demo (GitHub Pages):** [https://isllamm.github.io/Smart-Split/](https://isllamm.github.io/Smart-Split/)
- **Source HTML:** [`docs/prototype/index.html`](./docs/prototype/index.html) (open directly in any browser)
- **Try It on Android:** Download the latest release APK (`smart-split-v1.0.0-android.apk` + `SHA256SUMS.txt`) from [GitHub Releases](https://github.com/isllamm/Smart-Split/releases/latest) — works 100% offline out-of-the-box.

---

## Implementation Roadmap

| Phase | Scope | Status |
|---|---|---|
| **Phase 1** | Project setup, Material 3 Design System, EN/AR l10n, `Money`, `SplitStrategy`, `DebtSimplifier`, CI | `[x] Completed` |
| **Phase 2** | Drift SQLite SSOT, `SyncOutbox`, Groups/Expenses/Settlements BLoCs & core UI screens | `[x] Completed` |
| **Phase 3** | Gemini Edge Function (`parse-receipt`), `ReceiptScannerBloc`, Drag & Drop `SplitCanvasBloc` | `[x] Completed` |
| **Phase 4** | Supabase Auth, Postgres DDL + RLS + Indexes, Bidirectional `SyncBloc`, Realtime, Deep Linking | `[x] Completed` |
| **Phase 5** | Spending Analytics (`AnalyticsCubit`), Bilingual PDF/Image Export, Polish & Portfolio Showcase | `[x] Completed` |

---

## App Screenshots (Real iOS Simulator)

Captured natively on **iPhone 16 Pro (iOS Simulator)** via [`integration_test/screenshot_showcase_test.dart`](./integration_test/screenshot_showcase_test.dart) running the real production `AppDatabase.open()` Drift SQLite stack.

### English (LTR · Light Mode)

| Groups Dashboard | Group Detail & Expenses | AI Split Canvas |
| :---: | :---: | :---: |
| <img src="./docs/screenshots/01_dashboard_en_light.png" width="240" alt="Groups Dashboard (EN Light)" /> | <img src="./docs/screenshots/02_group_detail_en_light.png" width="240" alt="Group Detail (EN Light)" /> | <img src="./docs/screenshots/03_split_canvas_en_light.png" width="240" alt="AI Split Canvas (EN Light)" /> |

| Debt Simplifier & Settlements | Spending Analytics | WhatsApp / PDF Share Card |
| :---: | :---: | :---: |
| <img src="./docs/screenshots/04_settlements_en_light.png" width="240" alt="Debt Simplifier (EN Light)" /> | <img src="./docs/screenshots/05_analytics_en_light.png" width="240" alt="Spending Analytics (EN Light)" /> | <img src="./docs/screenshots/06_share_card_en_light.png" width="240" alt="Share Card (EN Light)" /> |

### Arabic (RTL · Dark Mode)

| Groups Dashboard | Bilingual AI Split Canvas | Spending Analytics |
| :---: | :---: | :---: |
| <img src="./docs/screenshots/07_dashboard_ar_dark.png" width="240" alt="Groups Dashboard (AR Dark)" /> | <img src="./docs/screenshots/08_split_canvas_ar_dark.png" width="240" alt="AI Split Canvas (AR Dark)" /> | <img src="./docs/screenshots/09_analytics_ar_dark.png" width="240" alt="Spending Analytics (AR Dark)" /> |

---

## Portfolio Showcase & Verified Engineering Metrics

All 5 core screens are implemented and verified in both **English (LTR)** and **Arabic (RTL)** across **Light & Dark** Material 3 themes:

1. **Groups Dashboard** — Hero net balance card, active/settled filters, pending sync outbox badge, sample Dahab trip seeder, and guest/account entry.
2. **Group Detail & Expenses** — Collapsible `SliverAppBar` with `Hero` transition, chronological expense ledger, member management, and manual/AI expense triggers.
3. **AI Receipt Scanner & Split Canvas** — JWT-authenticated `parse-receipt` Edge Function (`gemini-4-hydrogen`), offline bilingual demo fixture, Drag & Drop + Tap-to-Assign item splits, and Hamilton Largest Remainder tax/service allocation.
4. **Debt Simplifier & Settlements** — Raw vs. Simplified transfer toggle ($\le M - 1$ transfers), haptic Mark Settled flow, and WhatsApp/PDF export preview trigger.
5. **Spending Analytics & Bilingual Export** — Category donut chart, member paid vs. fair-share bars (`fl_chart`), bundled static **Amiri** TTF fonts for crisp Arabic RTL / English LTR PDF generation, and 3x `RepaintBoundary` PNG share cards via `share_plus`.

| Metric | Verified Result |
|---|---|
| **Automated Tests** | **97 / 97 passing** (unit, `bloc_test`, Drift DAO, PDF generation, EN/AR LTR/RTL widget tests) |
| **Domain Layer Coverage** | **90.1%** (`877 / 973` lines) |
| **BLoC & Cubit Coverage** | **86.3%** (`866 / 1004` lines) |
| **Combined Domain + BLoC/Cubit** | **88.2%** (`1743 / 1977` lines; overall `55.3%`) |
| **Static Analysis (`very_good_analysis`)** | **0 issues** (`flutter analyze --fatal-infos`, 204 files formatted) |
| **Architecture Purity** | **0** Flutter/Drift/Supabase/GoRouter imports inside `domain/` |
| **AI & Backend Security** | `gemini-4-hydrogen` via `@google/genai` inside Edge Function (zero client secrets); hardened Supabase Postgres RLS (`TO authenticated`, `(SELECT auth.uid())`) & FK indexes |

---

## Local Development Setup

### Prerequisites
1. **Flutter SDK** (stable 3.x) installed and available on your `PATH` (`flutter doctor`).
2. **Supabase CLI** (for local Postgres migrations, advisors, and Edge Function serving).
3. **Gemini API Key** configured exclusively as a Supabase Edge Function secret (`GEMINI_API_KEY`) — never placed in Flutter client code.

### Commands

```bash
# 1. Install dependencies & generate l10n / Freezed / Drift code
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs

# 2. Run static checks & full test suite
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage

# 3. Run app with Supabase public config (never pass secret keys here!)
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your-publishable-key
```

---

## Project Structure

See [`docs/PLAN.md`](./docs/PLAN.md#2-target-repository-structure) for the complete Feature-First Clean Architecture directory layout.
