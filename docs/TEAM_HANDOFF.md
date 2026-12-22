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

## 2. Role, Branch, Issue & Detailed Spec Matrix (Zero Overlap)

| Member | Matric | GitHub | Issue | Branch | Detailed Engineering Spec |
| :--- | :---: | :---: | :---: | :--- | :--- |
| **PING WENCHAO** | 226969 | `@pingwenchao` | [#2](https://github.com/pingwenchao/Group2_SpendWise/issues/2) | `main`, `chore/ci-docs` | Leader integration, `.github/*`, `README.md`, `lib/main.dart`, `lib/app.dart` |
| **SHENG JIAWEI** | 226994 | `@226994-oss` | [#3](https://github.com/pingwenchao/Group2_SpendWise/issues/3) | `feat/backend-data-sync` | [`handoffs/01_sheng_jiawei_backend.md`](handoffs/01_sheng_jiawei_backend.md) |
| **LI JINZE** | 226805 | `@dawnL1777` | [#4](https://github.com/pingwenchao/Group2_SpendWise/issues/4) | `feat/ui-design-system` | [`handoffs/02_li_jinze_ui_ux.md`](handoffs/02_li_jinze_ui_ux.md) |
| **CHEN SHUAIPENG** | 228163 | `@228163-Leo` | [#5](https://github.com/pingwenchao/Group2_SpendWise/issues/5) | `feat/frontend-core-screens` | [`handoffs/03_chen_shuaipeng_frontend.md`](handoffs/03_chen_shuaipeng_frontend.md) |
| **PAN ZIHENG** | 226922 | `@pannnnn-cyber` | [#6](https://github.com/pingwenchao/Group2_SpendWise/issues/6) | `feat/camera-and-tests` | [`handoffs/04_pan_ziheng_mobile_qa.md`](handoffs/04_pan_ziheng_mobile_qa.md) |
| **MA LINGXIANG** | 226885 | `@226885-jpg` | [#7](https://github.com/pingwenchao/Group2_SpendWise/issues/7) | `feat/pro-pack-business` | [`handoffs/05_ma_lingxiang_business_qa.md`](handoffs/05_ma_lingxiang_business_qa.md) |

> **Frozen shared contracts on `main`:** `lib/models/*`, `lib/data/repositories/spendwise_repository.dart`, `lib/data/repositories/fake_spendwise_repository.dart`, `lib/data/remote/auth_service.dart`, `lib/data/remote/cloud_sync_backend.dart`. Coordinate with `@pingwenchao` before changing any contract field.

> **Standalone CI Compilation Rule:** Each feature branch must compile and pass `flutter analyze --no-fatal-infos` and `flutter test` against `main` **without** importing files from other unmerged feature branches.

---

## 3. Recommended PR Merge Order
1. Parallel development begins immediately across `#3`, `#4`, `#5`, `#6`, and `#7`.
2. Review and merge into `main` in this low-risk order:
   - First wave: `#3` Backend, `#4` UI/UX, `#6` Mobile/QA, `#7` Business/QA
   - Second wave: `#5` Frontend Core Screens
3. Final Leader integration (`#2`): Wire all merged ViewModels, screens, callbacks, and services inside `lib/main.dart` & `lib/app.dart`, add end-to-end widget tests, and verify the Firebase-linked Release APK build in GitHub Actions.

---

## 4. Standard Feature Branch Workflow
```bash
git checkout main
git pull origin main
git checkout -b feat/your-branch-name

# Implement your assigned spec, then verify locally:
flutter analyze --no-fatal-infos
flutter test

# Stage & commit with a clear message:
git add .
git commit -m "feat(scope): clear summary of change"
git push -u origin feat/your-branch-name
```
Open a Pull Request on GitHub targeting `main`, include `Closes #<issue_id>`, confirm CI turns green, and wait for `@pingwenchao` to review and merge.
