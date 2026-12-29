# SpendWise — SSW3401 Group 2 Project

An offline-first personal finance and receipt tracker for Malaysian university students, built with **Flutter & Dart (Android)**, **SQLite (`sqflite`)**, and **Firebase (Authentication + Cloud Firestore)** for **SSW3401 Mobile Application Development** (Sem 1, 2026/2027).

**Repository:** [pingwenchao/Group2_SpendWise](https://github.com/pingwenchao/Group2_SpendWise)  
**Application ID:** `com.upm.ssw3401.group2.spendwise`  
**Firebase Project:** `group2-spendwise-app` (Spark Free Plan)  
**CI/CD Pipeline:** Two-stage GitHub Actions (`Analyze & Test` → `Build & Distribute Release APK`, GitHub Actions Artifact + GitHub Releases `SpendWise-v<version>.apk` + Firebase App Distribution) in [`.github/workflows/ci.yml`](.github/workflows/ci.yml)

---

## Implemented Features (100% Complete & Integrated)

- **Modern Fintech UI/UX (Fresh Mint 2.0 · `v4.0.1`):** Bright, airy **Fresh Mint 2.0 (轻透薄荷 2.0)** design system (`#10B981` light / `#34D399` dark, `#059669` deep emerald, top-only `#E5F9F0 → #F3FCF8 → #F6F8FA` morning mist fading at 34%), borderless pure-white cards with whisper-light corner halos, unified **Option A** velvet-emerald layered wallet brand icon (`VectorDrawable` + legacy mipmaps + `CustomPainter` `SpendWiseBrandMark`), integrated Apple-style AI prompt bars, consistent `AppleSegmentedControl` / `AppleHeaderIconButton` / `20dp` gutters across screens, Light & Dark modes, adaptive `NavigationBar` (`<600 dp`) ↔ `NavigationRail` (`>=600 dp`, landscape-scrollable), ≥48×48 dp touch targets, `Semantics` labels, and non-color-only `StatusBadge` (`On Track`, `Near Limit`, `Over Budget`).
- **Complete Auth Lifecycle (Week 9 Pattern):** Email/password register (with `updateDisplayName` + `reload`), sign-in, sign-out, password reset email, online display name editing, and email verification status — backed by `userChanges()` and friendly error mapping, with automatic **Local Offline Preview** fallback if Firebase config is omitted.
- **Five Core Functions (Free Tier):**
  1. **Record Income & Expenses:** Centered large MYR entry, `+RM 5/+10/+20/+50` quick chips, inline validation, haptic confirmation, and SQLite primary persistence.
  2. **Categorise Transactions:** 7 deterministic UUID v5 defaults (`Food`, `Transport`, `Study`, `Bills`, `Shopping`, `Allowance`, `Other`) + custom category CRUD with 16 icons, 12 colors, linked entry count, atomic reassignment to `Other`, and budget soft delete.
  3. **Set Budgets:** Monthly overall (`categoryId = null`) and per-category limits with integer-sen accuracy and accessible progress indicators.
  4. **View History:** Keyword search, type/category/month/`With Receipt` filters, filtered summary strip, day grouping (`Today`/`Yesterday`/date subtotals), swipe-to-delete with `Undo`, and detail modal sheet.
  5. **Display Spending Statistics:** Interactive `fl_chart` donut chart (Expense/Income toggle + tap highlight) and 6-month income/expense bar chart with tooltips, plus monthly insights (daily average, savings rate, top category).
- **Mobile Hardware & Accessibility (Weeks 6, 8 & 11 Patterns):**
  - **Camera Receipts:** On-demand `CAMERA` permission (`permission_handler`), `1280×1280` / quality `75` compression (`image_picker`), private `receipts/` storage with path-traversal protection, gallery/manual/settings fallback, and full-screen `InteractiveViewer` (`1.0x–4.5x`) zoom.
  - **Optional Compact Cloud Thumbnails:** Week 8 `dart:ui` `instantiateImageCodec` progressive resizer (`400 → 320 → 240 → 180`) producing `<150 KB` Base64 thumbnails safe for Firebase's free Spark plan (off by default for privacy).
  - **Text-to-Speech (TTS) Summary:** One-tap accessible monthly financial summary narration (`flutter_tts`) on the Dashboard Hero card with automatic stop on bottom-tab switch, route push/pop, and app backgrounding plus headless/emulator safety.
- **SpendWise Plans — 3-Tier Membership & Real Quota Engine (RM 0 / RM 5.90 / RM 9.90 concept):**
  - Dedicated bilingual `Free / Pro / Ultra` comparison screen (`ProUpgradeScreen`) with billing toggle & honest Academic Demo 3-way switcher.
  - **Free:** Unlimited local SQLite, up to **50** cloud-synced records (`X/50` progress bar), **CSV export**, **1** savings goal, **2** recurring bills, **3** AI chats/mo, **2** AI receipt scans/mo, and Makan Bill Splitter.
  - **Pro (`RM 5.90/mo` or `RM 49.90/yr`):** Unlimited cloud sync & optional `<150 KB` thumbnails, **5** savings goals, unlimited recurring bills, PDF + CSV export, instant **80% / 100% budget alerts**, **30** AI chats/mo, and **15** AI receipt scans/mo.
  - **Ultra (`RM 9.90/mo` or `RM 89.90/yr`):** Everything in Pro + unlimited AI chats, unlimited AI receipt scans, unlimited savings goals, and deep **Ultra AI Anomaly Diagnosis**.
- **Phase 1 — Bilingual i18n (EN/ZH) & Full Multi-Currency (`v1.1.0`):**
  - Complete English & Simplified Chinese localization (`flutter_localizations` + ARB) across screens, dialogs, sync/auth messages, built-in category search, and TTS summaries.
  - **8 Currencies** (`MYR`, `CNY`, `USD`, `SGD`, `GBP`, `EUR`, `JPY`, `AUD`) with live/offline FX (`ExchangeRateService`), base currency switching, per-transaction foreign currency conversion (`originalAmount`/`originalCurrency`), UTF-8 BOM CSV export, and ASCII-safe PDF export.
- **Phase 2 — Gemini 3.5 Flash Lite AI Financial Advisor & Receipt Auto-Fill (`v1.2.0`, migrated `v3.0.4`):**
  - Exact sen-computed, PII-free ledger context (`LedgerContextBuilder`) with multi-turn Q&A (`AiAssistantScreen`), quick prompts, TTS read-aloud, and automatic **Offline Smart Mode** fallback (never burns cloud quota on offline fallback or errors).
  - 1-tap **AI Scan & Auto-Fill** on receipt photos inside `AddTransactionScreen` with PNG/WebP/JPEG MIME detection and confirmation dialog.
  - Supports build-time `GEMINI_API_KEY` GitHub Secret (`--dart-define`) and per-UID in-app BYOK key storage.
- **Phase 3 — Student Efficiency Tools & SQLite v4 (`v1.3.0`–`v1.3.1`):**
  - **Makan Bill Splitter** (100% Free): Exact integer-sen Equal/Custom splitting with optional **10% Service Charge** and **6% SST**, Copy/Share, and 1-tap Log My Share.
  - **Recurring Bills & Subscriptions**: SQLite v4 (`recurring_rules`) + incremental Firestore `users/{uid}/recurring_rules` sync, weekly/monthly cadence, pause toggle, 1-tap Mark Paid, and Dashboard 7-day due banner.
  - **Financial Health Score (0–100) & Month-End Burn Forecast**: 4-factor breakdown, linear month-end projection, outlier & category spike signals, and Ultra AI Anomaly Diagnosis.
  - Compact **2×2 Student Hub** on Dashboard and incremental `updatedAt > sinceMs` Firestore pull queries.
- **Phase 4 — Decluttered UI, Hierarchical Settings Hub & Family Groups (`v1.4.0`–`v1.5.1`):**
  - **Streamlined Dashboard & Profile**: Consolidated 8+ stacked cards into 5 clean Dashboard blocks and a compact Profile hub.
  - **2-Level Hierarchical Settings Hub (`SettingsScreen`)**: 5 categorized sub-screens (Account & Security, Appearance & Region, Ledger & Cloud Sync, AI & Reports, Data & About) with live reactivity.
  - **Family Groups & AA Friend Sync (SQLite v5)**: Create Family/Roommates/Friends circles, invite friends by registered email (`user_directory`) with explicit Accept/Decline consent or join via 6-character code (`group_codes`), minimal sen-level settlement plan, Bill Splitter group publishing (Equal & Custom), and idempotent 1-tap / auto sync (`split_<expenseId>_<uid>`) with automatic FX conversion.
- **Phase 5 — Demo Showcase Pack (`v1.6.0`):**
  - **Real-Time Group Streams**: Cloud Firestore `snapshots()` for live invites, group updates, and shared expenses with instant badge alerts and auto-sync hook.
  - **Full Group Management & Shared Monthly Budget**: Owner editing of group name/currency/monthly budget, member removal, and payer/owner edit & soft-delete of shared expenses.
  - **Member Spend Breakdown & 1-Tap Settle**: Proportional member paid bar with legend, native invite-code Share sheet, Copy Reminder message, and 1-tap Settlement record (zeroes out debt without duplicating personal expenses).
  - **Animated `HeroBalanceCard` & Updated QA Matrix**: Smooth numeric `TweenAnimationBuilder` transition on month/balance updates and `TC-16`–`TC-22` in [`docs/functional_test_cases.md`](docs/functional_test_cases.md).
- **Phase 6 — Mint Aura Redesign, Profile Editing, Icon Unification & Final Polish (`v2.0.0`–`v3.0.5`):**
  - **Mint Aura Design System & 2-Button Dashboard Header (`v2.0`–`v3.0.0`)**: Replaced heavy dark hero blocks with bright pure-white aurora cards, simplified the Dashboard AppBar to **AI Assistant** + **Family Groups**, and moved **Settings** to the bottom of Profile.
  - **Edit Profile & Avatar (`SQLite v6`)**: Added `bio`, `avatarPreset`, and `avatarBase64` columns with automatic `v5 → v6` migration and `EditProfileScreen` (camera/gallery upload, 8 preset avatars, or initials reset) synced to Firestore.
  - **Option A Brand Icon, Clear Remaining Quotas & TTS Lifecycle (`v3.0.1`–`v3.0.2`)**: Unified desktop and in-app brand icons via `SpendWiseBrandMark`, switched AI quota displays to intuitive remaining counts (`3/3 left` / `剩 3/3 次`) and warm amber `Unlimited` / `不限次` badges, added `Popular`/`推荐` and `All-in`/`全能` table badges, refreshed AI Assistant & Financial Health hero cards to Mint Aura with tappable offline BYOK prompt and AI reply Copy button, and auto-stopped TTS on navigation/backgrounding.
  - **Final Polish (`v3.0.3`–`v3.0.5`)**: Unified `BillSplitterScreen` (`AppleSegmentedControl`), `GroupDetailScreen`, `ManageCategoriesScreen`, `RecurringBillsScreen` (removed duplicate FAB + dialog `AppleSegmentedControl`), and `FamilyGroupsScreen` (`AppleHeaderIconButton`, `20dp` gutters); guarded `GroupDetailScreen` cloud writes and `ManageCategoriesScreen` deletion with `try/catch`; localized every remaining English fallback/dialog string; upgraded CI actions to Node 24 (`@v7`); migrated Gemini endpoint to **`gemini-3.5-flash-lite`** for active Free Tier text & multimodal receipt OCR; and synced docs/QA matrix.
- **Phase 7 — AI-First IA Refactoring & Fresh Mint 2.0 Polish (`v4.0.0`–`v4.0.1`):**
  - **Fresh Mint 2.0 (轻透薄荷 2.0) Theme (`v4.0.1`)**: Refined to bright translucent emerald `#10B981` (dark `#34D399`, deep `#059669`) matched 1:1 with `SpendWiseBrandMark`, shortened top mist wash (`stops: [0.0, 0.16, 0.34]`), whisper-light corner-only hero halo, pure-white borderless cards, fixed `MintGradientButton` horizontal padding & `minWidth: 64`, integrated borderless Apple-style AI prompt bars, Emoji-free segmented controls, tonal metadata pills, balanced Plan/History/Profile hierarchy.
  - **AI Quick-Log Engine & 1-Tap Auto-Scan Receipt Flow**: Added `QuickExpenseParseResult` and `AiAdvisorService.parseQuickExpenseText` (Gemini 3.5 Flash Lite structured JSON + deterministic bilingual EN/ZH offline fallback), dual-mode `AddTransactionScreen` (`✨ AI 速记` | `手动记账`) with clickable sample chips, automatic receipt scan right after photo capture/pick, unified confirmation card (`微调` / `确认入账`), and inline Chat-to-Log inside `AiAssistantScreen`.
  - **5-Tab IA Consolidation**: Home C-position **AI Quick Log** card (keeping top-right **AI Advisor** + **Family Groups** buttons) + non-duplicate 2-pill tool row (**Split Bill** + **Recurring Bills**); History top-right **Export** button; **Plan** tab (renamed from `Budgets`/`预算`) consolidating live Financial Health Score card, Budgets, Savings Goals, and upgraded Recurring Bills summary card; slimmed **Profile** tab focused on People & System.

---

## Group 2 Team Contributions (All 6 Members Merged)

| Name | Matric | GitHub | Role | Issue / PR | Branch |
| :--- | :---: | :---: | :--- | :---: | :--- |
| **PING WENCHAO** | 226969 | `@pingwenchao` | Project Leader | [#2](https://github.com/pingwenchao/Group2_SpendWise/issues/2) | `main` (foundation, CI/CD, PR reviews, full integration) |
| **SHENG JIAWEI** | 226994 | `@226994-oss` | Data / Backend | [#3](https://github.com/pingwenchao/Group2_SpendWise/issues/3) · [PR #10](https://github.com/pingwenchao/Group2_SpendWise/pull/10) | `feat/backend-data-sync` (merged) |
| **LI JINZE** | 226805 | `@dawnL1777` | UI/UX Designer | [#4](https://github.com/pingwenchao/Group2_SpendWise/issues/4) · [PR #8](https://github.com/pingwenchao/Group2_SpendWise/pull/8) | `feat/ui-design-system` (merged) |
| **CHEN SHUAIPENG** | 228163 | `@228163-Leo` | Frontend Developer | [#5](https://github.com/pingwenchao/Group2_SpendWise/issues/5) · [PR #12](https://github.com/pingwenchao/Group2_SpendWise/pull/12) | `feat/frontend-core-screens` (merged) |
| **PAN ZIHENG** | 226922 | `@pannnnn-cyber` | Mobile Integration / Testing | [#6](https://github.com/pingwenchao/Group2_SpendWise/issues/6) · [PR #9](https://github.com/pingwenchao/Group2_SpendWise/pull/9) | `feat/camera-and-tests` (merged) |
| **MA LINGXIANG** | 226885 | `@226885-jpg` | Business / Quality Coord. | [#7](https://github.com/pingwenchao/Group2_SpendWise/issues/7) · [PR #11](https://github.com/pingwenchao/Group2_SpendWise/pull/11) | `feat/pro-pack-business` (merged) |

Detailed engineering specs and collaboration guide: [`docs/TEAM_HANDOFF.md`](docs/TEAM_HANDOFF.md).

---

## Firebase Setup (`group2-spendwise-app`)

Real credentials are **never committed** (`.gitignore` excludes `android/app/google-services.json`, keystores, and `key.properties`).

1. Copy [`android/app/google-services.json.example`](android/app/google-services.json.example) to `android/app/google-services.json` and fill in your Firebase Android config for `com.upm.ssw3401.group2.spendwise`.
2. In Firebase Console:
   - Enable **Authentication → Sign-in method → Email/Password**.
   - Create **Cloud Firestore** (`asia-southeast1`) and publish the complete security rules from [`docs/firestore.rules`](docs/firestore.rules) (covers private `/users/{userId}/**`, exact-match `user_directory`, `groups` + `shared_expenses`, `group_invites`, and `group_codes`).
3. For GitHub Actions Release APK builds and Firebase App Distribution, configure these secrets under **Settings → Secrets and variables → Actions**:
   - `GOOGLE_SERVICES_JSON`: contents of `android/app/google-services.json` (used for cloud-enabled Release APK builds).
   - `FIREBASE_APP_ID`: Firebase Android App ID (`1:390499161672:android:...`).
   - `CREDENTIAL_FILE_CONTENT`: Google Cloud Service Account JSON with the `Firebase App Distribution Admin` role (enables automatic upload to the Firebase App Distribution `testers` group on pushes to `main`).
   - `GEMINI_API_KEY`: optional Google AI Studio Gemini 3.5 Flash Lite API key (`AQ...` / `AIza...`) injected at build time via `--dart-define` (when omitted, users can supply a per-UID BYOK key inside **SpendWise AI** settings or use **Offline Smart Mode**).
   - `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`: optional fixed Release Keystore secrets so every CI APK shares the same signing certificate for seamless in-place upgrades (falls back to debug signing when omitted).

---

## Reproducible Local Setup & Build Commands

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## Automated Tests & QA Documentation

The automated suite runs deterministically without live Firebase or hardware (**10 test suites / 118 tests**):
- [`test/contract_test.dart`](test/contract_test.dart) — Frozen model contracts, UUID v5 defaults, atomic category delete, nullable overall budget, thumbnail serialization, and AuthScreen boot check.
- [`test/sqlite_repository_test.dart`](test/sqlite_repository_test.dart) — Real `sqflite_common_ffi` schema migrations (`v1 → v2/v3/v4/v5/v6`), dirty tracking, custom category dedup, and LWW merge.
- [`test/mobile_services_test.dart`](test/mobile_services_test.dart) — Camera permissions/compression/path safety, Spark thumbnail decoding, FX conversion, multilingual TTS headless safety, and `ReceiptViewerPage`.
- [`test/sync_and_isolation_test.dart`](test/sync_and_isolation_test.dart) — Two-device sync, soft-delete tombstones, thumbnail toggle, and strict multi-account isolation.
- [`test/integration_app_test.dart`](test/integration_app_test.dart) — End-to-end Local Preview sign-in, responsive `NavigationBar`/`NavigationRail` (incl. landscape), EN/ZH multi-currency Quick Add, auto-sync deletes, combined Pro 80%/100% alert dialog, and Clear Data cloud tombstones.
- [`test/phase2_tiers_ai_test.dart`](test/phase2_tiers_ai_test.dart) — 3-tier `PlanTier` & `QuotaService` limits/rollover, Free 50-record sync cap, `LedgerContextBuilder`, mocked Gemini 3.5 Flash Lite chat & receipt JSON parser, and EN/ZH narrow-screen overflow tests.
- [`test/phase3_student_tools_test.dart`](test/phase3_student_tools_test.dart) — `BillSplitterService`, `RecurringRule` quick-pay/sync/quotas, `FinancialHealthService` scoring & anomaly detection, and EN/ZH narrow-screen overflow tests.
- [`test/audit_polish_test.dart`](test/audit_polish_test.dart) — Regression suite covering Chinese category search, `recurring_rules` dedup migration, per-UID BYOK key isolation, PNG/JPEG MIME detection, offline AI no-quota-burn, `bypassFreeQuota`, cross-account locale reset, and Dashboard layout.
- [`test/settings_hub_test.dart`](test/settings_hub_test.dart) — 2-level Settings Hub navigation, EN/ZH overflow checks on all 5 sub-screens, and live reactivity for Dark Mode, Language, `autoSyncGroupShares`, and BYOK key.
- [`test/family_groups_test.dart`](test/family_groups_test.dart) — SQLite v5 migration & cache, settlement calculator, email invite accept/decline, 6-char code join & regeneration, idempotent FX-converted 1-tap & auto sync, Free tier group cap, and EN/ZH overflow checks.

QA & research packs:
- [`docs/functional_test_cases.md`](docs/functional_test_cases.md) — 22 manual functional test cases (`TC-01`–`TC-22`) & defect log.
- [`docs/usability_and_market_survey.md`](docs/usability_and_market_survey.md) — ≥5 external user usability study protocol & 5-question Rubric D market survey.

---

## Academic Integrity & Acknowledgments (SSW3401 Section 10)

All third-party dependencies are declared in [`pubspec.yaml`](pubspec.yaml). Group 2 acknowledges official Flutter/Firebase documentation, open-source pub.dev packages, SSW3401 lab examples (Weeks 6–11 patterns adapted for SpendWise), and generative AI tools used as development and review aids. Every member reviewed, tested, and owns their assigned PR contributions and is ready to explain them during the Week 14 Q&A.
