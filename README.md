# SpendWise — SSW3401 Group 2 Project

An offline-first personal finance and receipt tracker for Malaysian university students, built with **Flutter & Dart (Android)**, **SQLite (`sqflite`)**, and **Firebase (Authentication + Cloud Firestore)** for **SSW3401 Mobile Application Development** (Sem 1, 2026/2027).

**Repository:** [pingwenchao/Group2_SpendWise](https://github.com/pingwenchao/Group2_SpendWise)  
**Application ID:** `com.upm.ssw3401.group2.spendwise`  
**Firebase Project:** `group2-spendwise-app` (Spark Free Plan)  
**CI/CD Pipeline:** Two-stage GitHub Actions (`Analyze & Test` → `Build & Distribute Release APK`, GitHub Actions Artifact + Firebase App Distribution) in [`.github/workflows/ci.yml`](.github/workflows/ci.yml)

---

## Implemented Features (100% Complete & Integrated)

- **Modern Fintech UI/UX (Material 3):** Deep emerald gradient `HeroBalanceCard`, subtle-shadow cards, tabular MYR typography, Light & Dark modes, adaptive `NavigationBar` (`<600 dp`) ↔ `NavigationRail` (`>=600 dp`), ≥48×48 dp touch targets, `Semantics` labels, and non-color-only `StatusBadge` (`On Track`, `Near Limit`, `Over Budget`).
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
  - **Text-to-Speech (TTS) Summary:** One-tap accessible monthly financial summary narration (`flutter_tts`) on the Dashboard Hero card with headless/emulator safety.
- **SpendWise Pro Pack (Business Feature — RM 5.90/month or RM 49.90/year concept):**
  - Dedicated Free vs. Pro comparison screen (`ProUpgradeScreen`) with billing toggle & honest Academic Demo notice.
  - Login-triggered & manual **Firebase Cloud Backup & Sync** (`users/{uid}/...`, `updatedAt` delta cursor via `maxUpdatedAt`, `isDeleted` tombstones, chunked `WriteBatch`, strict UID isolation).
  - Instant **80% / 100% in-app budget alerts** (`BudgetAlertService.showNewlyCrossedAlerts`), one-tap **A4 PDF & CSV export** (`csv 8.1`, `pdf 3.14`, `share_plus 13.3`, with CSV formula-injection protection), and **Savings Goals** (`SavingsGoalCard`) with top-ups.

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
   - Create **Cloud Firestore** (`asia-southeast1`) and publish these user-scoped v2 rules:
     ```javascript
     rules_version = '2';
     service cloud.firestore {
       match /databases/{database}/documents {
         match /users/{userId} {
           allow read, write: if request.auth != null && request.auth.uid == userId;
           match /{document=**} {
             allow read, write: if request.auth != null && request.auth.uid == userId;
           }
         }
       }
     }
     ```
3. For GitHub Actions Release APK builds and Firebase App Distribution, configure these secrets under **Settings → Secrets and variables → Actions**:
   - `GOOGLE_SERVICES_JSON`: contents of `android/app/google-services.json` (used for cloud-enabled Release APK builds).
   - `FIREBASE_APP_ID`: Firebase Android App ID (`1:390499161672:android:...`).
   - `CREDENTIAL_FILE_CONTENT`: Google Cloud Service Account JSON with the `Firebase App Distribution Admin` role (enables automatic upload to the Firebase App Distribution `testers` group on pushes to `main`).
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

The automated suite runs deterministically without live Firebase or hardware (27 tests across 4 files):
- [`test/contract_test.dart`](test/contract_test.dart) — Frozen model contracts, UUID v5 defaults, atomic category delete, nullable overall budget, thumbnail serialization, and AuthScreen boot check.
- [`test/mobile_services_test.dart`](test/mobile_services_test.dart) — Camera permissions/compression/path safety, Spark thumbnail decoding, TTS headless safety, and `ReceiptViewerPage`.
- [`test/sync_and_isolation_test.dart`](test/sync_and_isolation_test.dart) — Two-device sync, soft-delete tombstones, thumbnail toggle, and strict multi-account isolation.
- [`test/integration_app_test.dart`](test/integration_app_test.dart) — End-to-end Local Preview sign-in, responsive `NavigationBar`/`NavigationRail` shell, combined Pro 80%/100% alert dialog, Pro sync integration, Dark Mode toggle, and sign-out routing.

QA & research packs:
- [`docs/functional_test_cases.md`](docs/functional_test_cases.md) — 15 manual functional test cases (`TC-01`–`TC-15`) & defect log.
- [`docs/usability_and_market_survey.md`](docs/usability_and_market_survey.md) — ≥5 external user usability study protocol & 5-question Rubric D market survey.

---

## Academic Integrity & Acknowledgments (SSW3401 Section 10)

All third-party dependencies are declared in [`pubspec.yaml`](pubspec.yaml). Group 2 acknowledges official Flutter/Firebase documentation, open-source pub.dev packages, SSW3401 lab examples (Weeks 6–11 patterns adapted for SpendWise), and generative AI tools used as development and review aids. Every member reviewed, tested, and owns their assigned PR contributions and is ready to explain them during the Week 14 Q&A.
