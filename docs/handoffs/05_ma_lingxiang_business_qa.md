# SpendWise v2 开发交接说明书 — 05 Business / Quality Coordinator

## 1. 任务基本信息与硬红线
- **负责人：** MA LINGXIANG（Matric: `226885` · GitHub: `@226885-jpg` · Email: `226885@student.upm.edu.my`）
- **关联 Issue：** https://github.com/pingwenchao/Group2_SpendWise/issues/7
- **目标分支：** `feat/pro-pack-business`
- **核心目标：** 拿下 **Rubric D 商业机会 5 分满分** + 完成高说服力的 **Free vs Pro 升级对比页**、**即时 80%/100% 越界预警**、**A4 PDF & CSV 一键导出分享**、**Savings Goals 视觉卡片** 与 **≥5 人可用性测试 + 市场调研证据包**。

### 允许新建 / 修改的文件（零跨分支冲突）
- `lib/services/budget_alert_service.dart`
- `lib/services/report_export_service.dart`
- `lib/screens/pro_upgrade_screen.dart`
- `lib/widgets/savings_goal_card.dart`
- `docs/usability_and_market_survey.md`

### 严禁修改的冻结文件 & 独立编译规则
- 禁止修改 `lib/models/*`、`lib/data/*`、`pubspec.yaml`、`android/*`、`.github/*`、`lib/main.dart`、`lib/app.dart`。
- **必须独立编译通过 CI！** 仅依赖 `main` 已有文件（`lib/models/*`, `lib/theme/spendwise_theme.dart`）及 `pubspec.yaml` 已安装的包（`pdf`, `csv`, `share_plus`, `path_provider`, `intl`）。

---

## 2. 逐文件详细技术规格与统一公开 API

### 2.1 `lib/services/budget_alert_service.dart`
负责预算消耗率评估、非纯色状态分级与**即时越界检测**：
```dart
class BudgetEvaluation {
  final BudgetItem budget;
  final String label;
  final double spent;
  final double ratio;
  final int percentage;
  final double remaining;
  final SpendWiseStatus status; // <0.80 onTrack, 0.80-<1.00 nearLimit, >=1.00 overBudget

  double get clampedProgress => ratio.clamp(0.0, 1.0);
  bool get isAlert => status != SpendWiseStatus.onTrack;
}
```
静态方法（`BudgetAlertService`）：
- `static SpendWiseStatus classify(double spent, double limitAmount)`：防除零（`limitAmount <= 0` 返回 `onTrack`）。
- `static List<BudgetEvaluation> evaluateAll({required List<BudgetItem> budgets, required List<TransactionItem> monthTransactions, required Map<String, CategoryItem> categoryById})`：
  - 总预算（`categoryId == null`）统计当月**全部支出**，label 固定为 `'Overall Monthly Budget'`；
  - 分类预算统计该分类当月支出，label 取 `categoryById[id]?.name ?? 'Other'`；
  - 排序：总预算置顶，其余按消耗比例降序。
- `static List<BudgetEvaluation> detectNewlyCrossedAlerts({required List<BudgetEvaluation> before, required List<BudgetEvaluation> after})`：
  - 对比保存一笔交易**前后**的评估列表，找出**刚从 `onTrack` → `nearLimit`/`overBudget`** 或 **`nearLimit` → `overBudget`** 的预算条目！供记账页保存瞬间立即弹出应用内预警提示。

### 2.2 `lib/services/report_export_service.dart`
**务必使用当前 `pubspec.yaml` 对应的最新包 API（不要抄网上旧版代码）！**
- `csv: ^8.1.0` → **`csv.encode(rows)`**（**不要**用已删除的 `ListToCsvConverter`）
- `pdf: ^3.14.0` → `pw.Document()`, `pw.MultiPage(...)`, `pw.TableHelper.fromTextArray(...)`
- `share_plus: ^13.3.1` → **`SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: ..., text: ...))`**（**不要**用已弃用的 `Share.shareXFiles`）

公开方法：
- `String buildCsv({required String monthKey, required List<TransactionItem> transactions, required Map<String, CategoryItem> categoryById})`
  - 表头：`['Date', 'Type', 'Category', 'Amount (MYR)', 'Note', 'Receipt Attached']`
  - 方便纯 Dart 单元测试直接断言输出内容。
- `Future<Uint8List> buildPdfBytes({required String monthKey, required UserProfile user, required List<TransactionItem> transactions, required Map<String, CategoryItem> categoryById, required List<BudgetEvaluation> budgetEvaluations, required double totalIncome, required double totalExpense})`
  - 生成专业简洁的 A4 月度报表（标题 SpendWise Monthly Summary、用户姓名/邮箱、月度汇总三格卡、预算执行表、交易明细表）。
  - **注意：** `pdf` 默认内置 Helvetica 字体只支持 ASCII，请避免写入中文或特殊 Emoji（货币统一用 `RM `），防止控制台报错和乱码方块。
- `Future<File> exportAndShareCsv(...)` & `Future<File> exportAndSharePdf(...)`：写入临时目录（`getTemporaryDirectory()`）后拉起系统分享面板。

### 2.3 `lib/screens/pro_upgrade_screen.dart`
高说服力的 **SpendWise Pro 商业升级对比页**（答辩展示 Rubric D 的王牌页面）：
```dart
class ProUpgradeScreen extends StatefulWidget {
  final bool isPro;
  final ValueChanged<PlanTier> onChangeTier;
}
```
视觉布局要求：
1. 顶部深翡翠渐变横幅 + 金色皇冠徽章 + **`Academic Demo Mode — In-App Switch (No Real Payment)`** 诚实标注。
2. **计费周期切换胶囊**：`Monthly (RM 5.90/mo)` ↔ `Yearly (RM 49.90/yr · Save 30%)`。
3. **Free vs. Pro 权益对比表**（用打勾/锁图标清晰列出）：
   - 5 Core Functions & Offline SQLite — Free ✓ / Pro ✓
   - Camera Receipt Capture & Compression — Free ✓ / Pro ✓
   - Basic Monthly Charts & Summaries — Free ✓ / Pro ✓
   - Firebase Cloud Backup & Multi-Device Sync — Free — / Pro ✓
   - Optional Compact Cloud Receipt Thumbnails (`<150 KB`) — Free — / Pro ✓
   - Instant 80% / 100% Budget-Limit Alerts — Free — / Pro ✓
   - One-Tap Monthly PDF & CSV Report Export — Free — / Pro ✓
   - Custom Savings Goals & Top-Ups — Free — / Pro ✓
4. 底部固定操作区：当前已是 Free → 醒目按钮 `Activate Pro (Demo)`；当前已是 Pro → `Switch Back to Free (Demo)`。
5. 底部附一句学生市场定位说明：*"Priced for Malaysian students — less than one campus drink per month, zero ads, no bank login required."*

### 2.4 `lib/widgets/savings_goal_card.dart`
精致可复用的 Pro 储蓄目标视觉卡片：
```dart
class SavingsGoalCard extends StatelessWidget {
  final SavingsGoal goal;
  final VoidCallback onTopUp;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
}
```
- 显示目标标题、截止日期（`intl` 格式化）、状态徽章（`Reached` / `XX%`）、圆角进度条、已存/目标/剩余金额（`tabularFigures`）。
- 底部按钮：`+ Top Up`（≥48dp）以及 `Edit` / `Delete` 图标按钮。

### 2.5 `docs/usability_and_market_survey.md`
完整的 **Rubric B & D 实证资料包**（可直接拿去让同学填写并粘进 Final Report）：
- **知情同意与隐私声明**（不收集真实银行卡或敏感财务数据，匿名编号 `P1`–`P5+`）。
- **Part A — 5 项结构化可用性测试脚本**（注册设预算、记账拍收据、History 搜索编辑删除、切 Pro 导 PDF/CSV、深色模式与横屏切换）+ ≥5 名组外参与者记录矩阵（完成情况、耗时、易用度 1–5 分）+ **发现问题 → 改进措施表**。
- **Part B — 5 道 1 分钟学生市场调研问卷**（支付渠道、记账痛点、银行登录隐私担忧、最看重哪个 Pro 功能、`RM 5.90/month` 付费意愿 1–5 分）+ 汇总表（用于 Final Report Rubric D *"supported by evidence"* 拿满 5 分）。

---

## 3. 避坑清单
1. **`csv 8.1.0`**：使用顶层函数 `csv.encode(rows)`，**不要**写 `const ListToCsvConverter().convert(rows)`。
2. **`share_plus 13.3.1`**：使用 `SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: ..., text: ...))`，**不要**写已弃用的 `Share.shareXFiles(...)`。
3. **`pdf 3.14.0`**：纯 ASCII 输出，避免 Emoji/中文导致缺字报错。
4. 注意 Proposal 口径一致：Free = 本地 SQLite 离线存储 + 五大核心功能 + 相机收据 + 基础图表；Pro = 云备份与同步 + 可选 `<150 KB` 缩略图同步 + 80%/100% 预算预警 + PDF/CSV 导出 + 储蓄目标。**绝不要自相矛盾**。

---

## 4. 验收标准（DoD）
- [ ] 上述 4 个 Dart 文件 + `docs/usability_and_market_survey.md` 全部完成。
- [ ] `flutter analyze --no-fatal-infos` 与 `flutter test` 全部通过。
- [ ] 分支推送 `feat/pro-pack-business`，PR 正文写 `Closes #7`（并附上 Pro 对比页截图）。

---

## 5. 完整 Git 操作命令
```bash
git clone https://github.com/pingwenchao/Group2_SpendWise.git
cd Group2_SpendWise
git config user.name "MA LINGXIANG"
git config user.email "你的GitHub绑定邮箱"
git checkout -b feat/pro-pack-business
flutter pub get
flutter analyze --no-fatal-infos
flutter test
git add .
git commit -m "feat(business): add Pro upgrade comparison UI, instant budget alerts, PDF/CSV export, and survey pack"
git push -u origin feat/pro-pack-business
```

---

## 6. Week 14 答辩 Q&A 预测题
1. **和 Money Lover、Wallet (BudgetBakers)、Monefy 相比，SpendWise 的市场缺口是什么？**（答：免银行登录保障隐私、无广告、本地收据留证、马来西亚本地化 MYR 低价 Freemium 定价。）
2. **如果项目运行在真实用户规模下，初期成本为什么能接近 RM 0？**（答：核心数据走本地 SQLite，认证与结构化同步使用 Firebase Spark 免费层，原图存本机，缩略图 `<150 KB` 按需开启。）
3. **你们的 Freemium 分界线和定价合理性有什么证据支撑？**（答：Free 版完整满足日常记账痛点，Pro 版聚焦跨设备备份/社团报销导出/预算预警；结合 `docs/usability_and_market_survey.md` 中对学生群体的问卷调研证据。）

---

## 7. 可直接复制的完整 AI 辅助开发 Prompt
```text
You are implementing Issue #7 (feat/pro-pack-business) for the SSW3401 Group 2 Flutter Android project `Group2_SpendWise`.
Strictly follow `docs/handoffs/05_ma_lingxiang_business_qa.md` and depend ONLY on files on `main`.
ONLY create/edit these 5 files:
- lib/services/budget_alert_service.dart
- lib/services/report_export_service.dart
- lib/screens/pro_upgrade_screen.dart
- lib/widgets/savings_goal_card.dart
- docs/usability_and_market_survey.md
Do NOT modify frozen models, pubspec.yaml, android/*, .github/*, lib/main.dart, or lib/app.dart.
CRITICAL package API rules:
- csv 8.1.0: use `csv.encode(rows)` (NOT `ListToCsvConverter`).
- share_plus 13.3.1: use `SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: ..., text: ...))` (NOT `Share.shareXFiles`).
- pdf 3.14.0: use `pw.Document()`, `pw.MultiPage(...)`, `pw.TableHelper.fromTextArray(...)` with ASCII-only text (`RM `).
Include:
1. `BudgetAlertService` with `evaluateAll` and `detectNewlyCrossedAlerts` (detecting 80% Near Limit and 100% Over Budget transitions).
2. `ReportExportService` exposing testable `buildCsv` and `buildPdfBytes` plus `exportAndShareCsv` / `exportAndSharePdf`.
3. Polished Fintech `ProUpgradeScreen` comparing Free (RM 0) vs Pro (RM 5.90/mo or RM 49.90/yr · Save 30%), billing toggle, honest Academic Demo badge, and `onChangeTier(PlanTier)` callback.
4. Reusable `SavingsGoalCard` with deadline, progress bar, tabular MYR figures, Top Up, Edit, and Delete controls.
5. Complete usability & market survey pack (>=5 external users, 5 tasks, 5-question Rubric D survey) in `docs/usability_and_market_survey.md`.
Run `flutter analyze --no-fatal-infos` and `flutter test` until green.
```
