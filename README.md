# SpendWise — SSW3401 Group 2 Project (v2 Rebuild)

An offline-first personal finance and receipt tracker for Malaysian university students, built with **Flutter & Dart (Android)**, **SQLite (`sqflite`)**, and **Firebase (Authentication + Cloud Firestore)** for **SSW3401 Mobile Application Development** (Sem 1, 2026/2027).

**Repository:** [pingwenchao/Group2_SpendWise](https://github.com/pingwenchao/Group2_SpendWise)  
**Application ID:** `com.upm.ssw3401.group2.spendwise`  
**Firebase Project:** `group2-spendwise-app` (Spark Free Plan)  
**CI/CD:** Two-stage GitHub Actions pipeline (`Analyze & Test` → `Build Release APK`) in [`.github/workflows/ci.yml`](.github/workflows/ci.yml)

---

## Planned Features & Course Enhancements
- **Modern Fintech UI/UX (Material 3):** Emerald gradient Hero wallet card, clean subtle-elevation cards, tabular MYR typography, Light & Dark modes, adaptive `NavigationBar` (`<600 dp`) ↔ `NavigationRail` (`>=600 dp`), ≥48×48 dp touch targets, and non-color-only semantic status badges (`On Track`, `Near Limit`, `Over Budget`).
- **Complete Auth Lifecycle (Week 9 Pattern):** Email/password register, sign-in, sign-out, password reset email, online display name update, and email verification status — with graceful **Local Offline Preview** fallback if Firebase config is omitted.
- **Five Core Functions (Free Tier):**
  1. Record income & expenses (MYR CRUD, quick-amount chips, validation, haptics)
  2. Categorise transactions (7 deterministic UUID v5 defaults including `Other` + custom category CRUD with icon, color, atomic reassignment to `Other`, and budget soft delete)
  3. Set budgets (monthly overall & per-category limits)
  4. View history (keyword search, type/category/month/`With Receipt` filters, day grouping, swipe-to-delete with Undo)
  5. Display spending statistics (interactive `fl_chart` donut/pie & 6-month income/expense bar charts)
- **Mobile Hardware & Accessibility (Weeks 6 & 11 Patterns):**
  - Compressed camera receipts (`image_picker`, `permission_handler`) with private storage, pinch-to-zoom viewer, gallery/manual fallback, and strict `mounted` lifecycle checks.
  - One-tap **Text-to-Speech (TTS)** monthly summary narration (`flutter_tts`) on the Dashboard for accessibility.
- **SpendWise Pro Pack (Business Feature — RM 5.90/month or RM 49.90/year concept):**
  - Dedicated Free vs. Pro comparison screen & in-app plan toggle.
  - Login-triggered & manual **Firebase Cloud Backup & Sync** (UUID, `updatedAt` delta cursor, `isDeleted` soft-delete tombstones, strict UID isolation).
  - **Optional `<150 KB` compressed receipt thumbnail sync** (applying the Week 8 `dart:ui` resizing pattern for Firebase's free Spark plan; off by default for privacy).
  - Instant **80% / 100% in-app budget warnings**, one-tap **A4 PDF & CSV export** (`share_plus`), and **Savings Goals**.

---

## Group 2 Team & Collaboration Workflow
Full branch ownership and PR workflow instructions are documented in [`docs/TEAM_HANDOFF.md`](docs/TEAM_HANDOFF.md).

| Name | Matric | GitHub | Role | Branch |
| :--- | :---: | :---: | :--- | :--- |
| PING WENCHAO | 226969 | `@pingwenchao` | Project Leader | `main`, `chore/ci-docs` |
| SHENG JIAWEI | 226994 | `@226994-oss` | Data / Backend | `feat/backend-data-sync` |
| LI JINZE | 226805 | `@dawnL1777` | UI/UX Designer | `feat/ui-design-system` |
| CHEN SHUAIPENG | 228163 | `@228163-Leo` | Frontend Developer | `feat/frontend-core-screens` |
| PAN ZIHENG | 226922 | `@pannnnn-cyber` | Mobile Integration / Testing | `feat/camera-and-tests` |
| MA LINGXIANG | 226885 | `@226885-jpg` | Business / Quality Coord. | `feat/pro-pack-business` |

---

## Firebase Setup (`group2-spendwise-app`)
Real credentials are **never committed** (`.gitignore` excludes `android/app/google-services.json`, keystores, and `key.properties`).

1. Copy [`android/app/google-services.json.example`](android/app/google-services.json.example) to `android/app/google-services.json` and fill in your Firebase Android app config for `com.upm.ssw3401.group2.spendwise`.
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
3. For GitHub Actions Release APK builds, store the JSON contents of `google-services.json` in **Settings → Secrets and variables → Actions → `GOOGLE_SERVICES_JSON`**.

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

## Academic Integrity & Acknowledgments (SSW3401 Section 10)
All dependencies are declared in [`pubspec.yaml`](pubspec.yaml). Group 2 acknowledges official Flutter/Firebase documentation, open-source packages, SSW3401 lab examples (Weeks 6–11 patterns adapted cleanly for SpendWise), and generative AI tools used as development aids. Every member reviews, tests, and owns their assigned branch and Pull Request contributions for Week 14 Q&A.
