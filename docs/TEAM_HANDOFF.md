# SpendWise v2 — Team Collaboration & Handoff Guide

**Repository:** `https://github.com/pingwenchao/Group2_SpendWise`  
**Firebase Project:** `group2-spendwise-app` (Android package: `com.upm.ssw3401.group2.spendwise`)  
**Sprint Rule:** Every feature is developed on its own branch, opens a Pull Request referencing its GitHub Issue, passes CI (`flutter analyze` + `flutter test`), and is merged into `main` after review (Rubric C — Traceable Contributions).

---

## 1. Before Your First Commit (All 6 Members)
Make sure your Git identity matches your GitHub account email so commits count under your profile:

```bash
git config user.name "Your Full Name"
git config user.email "your-github-email@example.com"
```

Clone the repo and pull the latest `main`:
```bash
git clone https://github.com/pingwenchao/Group2_SpendWise.git
cd Group2_SpendWise
flutter pub get
```

> **Note:** Ask the Project Leader (`PING WENCHAO`) privately for `android/app/google-services.json` if you want to run against live Firebase locally. **Never commit `google-services.json` or signing keys.** Without it, the app automatically runs in Local Offline Preview mode.

---

## 2. Role, Branch & File Ownership Matrix (Zero Overlap)

| Member | Matric | GitHub | Branch | Owned Paths |
| :--- | :---: | :---: | :--- | :--- |
| **PING WENCHAO** | 226969 | `@pingwenchao` | `main`, `chore/ci-docs` | `.github/*`, `README.md`, `docs/TEAM_HANDOFF.md`, `android/app/google-services.json.example`, `lib/main.dart`, `lib/app.dart` (integration wiring), PR reviews |
| **SHENG JIAWEI** | 226994 | `@226994-oss` | `feat/backend-data-sync` | `lib/data/local/*`, `lib/data/repositories/sqlite_spendwise_repository.dart`, `lib/data/remote/firebase_auth_service.dart`, `lib/data/remote/firestore_cloud_sync_backend.dart`, `lib/viewmodels/auth_viewmodel.dart`, `lib/viewmodels/sync_viewmodel.dart` |
| **LI JINZE** | 226805 | `@dawnL1777` | `feat/ui-design-system` | `lib/theme/spendwise_theme.dart`, `lib/viewmodels/theme_viewmodel.dart`, `lib/widgets/hero_balance_card.dart`, `lib/widgets/status_badge.dart`, `lib/widgets/empty_state_card.dart`, `lib/widgets/section_header.dart`, `lib/screens/auth_screen.dart`, `lib/screens/profile_sync_screen.dart` |
| **CHEN SHUAIPENG** | 228163 | `@228163-Leo` | `feat/frontend-core-screens` | `lib/utils/formatters.dart`, `lib/viewmodels/finance_viewmodel.dart`, `lib/widgets/adaptive_shell.dart`, `lib/widgets/transaction_detail_sheet.dart`, `lib/screens/dashboard_screen.dart`, `lib/screens/add_transaction_screen.dart`, `lib/screens/history_screen.dart`, `lib/screens/budgets_goals_screen.dart`, `lib/screens/manage_categories_screen.dart` |
| **PAN ZIHENG** | 226922 | `@pannnnn-cyber` | `feat/camera-and-tests` | `lib/services/receipt_camera_service.dart`, `lib/services/receipt_thumbnail_service.dart`, `lib/services/tts_summary_service.dart`, `lib/widgets/receipt_viewer_page.dart`, `test/*`, `docs/functional_test_cases.md` |
| **MA LINGXIANG** | 226885 | `@226885-jpg` | `feat/pro-pack-business` | `lib/services/budget_alert_service.dart`, `lib/services/report_export_service.dart`, `lib/screens/pro_upgrade_screen.dart`, `lib/widgets/savings_goal_card.dart`, `docs/usability_and_market_survey.md` |

> Frozen shared contracts on `main`: `lib/models/*`, `lib/data/repositories/spendwise_repository.dart`, `lib/data/repositories/fake_spendwise_repository.dart`, `lib/data/remote/auth_service.dart`, `lib/data/remote/cloud_sync_backend.dart`. Coordinate with `@pingwenchao` before changing any contract field.

---

## 3. Standard Feature Branch Workflow
```bash
git checkout main
git pull origin main
git checkout -b feat/your-branch-name

# Make your changes, then verify locally:
flutter analyze --no-fatal-infos
flutter test

# Stage & commit with a clear message:
git add .
git commit -m "feat(scope): clear summary of change"
git push -u origin feat/your-branch-name
```
Then open a Pull Request on GitHub targeting `main`, link your assigned Issue (`Closes #<id>`), confirm CI turns green, and wait for `@pingwenchao` to review and merge.
