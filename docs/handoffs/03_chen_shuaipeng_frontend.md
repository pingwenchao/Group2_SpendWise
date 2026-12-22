# SpendWise v2 开发交接说明书 — 03 Frontend Developer

## 1. 任务基本信息与硬红线
- **负责人：** CHEN SHUAIPENG（Matric: `228163` · GitHub: `@228163-Leo` · Email: `228163@student.upm.edu.my`）
- **关联 Issue：** https://github.com/pingwenchao/Group2_SpendWise/issues/5
- **目标分支：** `feat/frontend-core-screens`
- **核心目标：** 高颜值且丝滑好用的 **5 大核心功能**、**自适应导航壳**（`<600 dp` ↔ `>=600 dp`）、**可交互 `fl_chart` 图表**、**3 秒快速记账页**、**按日分组 + 左滑撤销流水页**。

### 允许新建 / 修改的文件（零跨分支冲突）
- `lib/utils/formatters.dart`
- `lib/viewmodels/finance_viewmodel.dart`
- `lib/widgets/adaptive_shell.dart`
- `lib/widgets/transaction_detail_sheet.dart`
- `lib/screens/dashboard_screen.dart`
- `lib/screens/add_transaction_screen.dart`
- `lib/screens/history_screen.dart`
- `lib/screens/budgets_goals_screen.dart`
- `lib/screens/manage_categories_screen.dart`

### 严禁修改的冻结文件 & 独立编译规则
- 禁止修改 `lib/models/*`、`lib/data/*`、`pubspec.yaml`、`android/*`、`.github/*`、`lib/main.dart`、`lib/app.dart`。
- **必须独立编译通过 CI！** 请仅依赖 `main` 已有文件（`lib/models/*`, `lib/data/repositories/spendwise_repository.dart`, `lib/theme/spendwise_theme.dart`）。需要调用其它分支能力的入口（如相机拍照回调、TTS 朗读回调、Pro 升级页跳转、预算越界预警回调）统一通过**可选回调参数**暴露，在 `lib/app.dart` 联调时接线。

---

## 2. 逐文件详细技术规格与统一公开 API

### 2.1 `lib/utils/formatters.dart`
静态工具类 `SpendWiseFormatters`（基于 `intl`）：
- `formatMyr(double amount)` → 例如 `'RM 1,245.50'`
- `formatSignedMyr(double amount, TransactionType type)` → `'+RM 50.00'` / `'-RM 12.50'`
- `formatMonthKey(DateTime date)` → `'2026-12'`
- `formatMonthLabel(String monthKey)` → `'December 2026'`
- `formatShortDate(DateTime date)` → `'22 Dec 2026'`
- `formatDayGroupHeader(DateTime date, {DateTime? now})` → `'Today'` / `'Yesterday'` / `'20 Dec 2026'`
- `formatFileSize(int bytes)` → `'138 KB'` / `'1.2 MB'`

### 2.2 `lib/viewmodels/finance_viewmodel.dart`
`ChangeNotifier`，构造参数：`FinanceViewModel({required this._repository})`。
公开 Getters：
- `bool isLoading`, `String? activeUid`, `String selectedMonth`（默认当月 `YYYY-MM`）
- `List<CategoryItem> categories`, `Map<String, CategoryItem> categoryById`
- `List<TransactionItem> transactions`, `List<TransactionItem> monthTransactions`, `List<TransactionItem> recentMonthTransactions`（前 6 条）, `List<TransactionItem> filteredHistoryTransactions`
- `List<BudgetItem> budgets`, `List<SavingsGoal> savingsGoals`
- `double totalIncome`, `double totalExpense`, `double netBalance`
- `double dailyAverageExpense`（本月支出 / 当月已过天数或整月天数，防除零）
- `int savingsRatePercent`（`(totalIncome - totalExpense) / totalIncome * 100`，收入为 0 返回 0）
- `({CategoryItem category, double amount})? topExpenseCategory`
- `Map<String, double> expenseByCategory`, `Map<String, double> incomeByCategory`
- `List<({String monthKey, String label, double income, double expense})> sixMonthTrend`
- `String searchQuery`, `TransactionType? filterType`, `String? filterCategoryId`, `bool filterSelectedMonthOnly`, `bool filterWithReceiptOnly`

公开方法：
- `Future<void> bindUser(String? uid)`（切账号立即清空状态并 `seedDefaultCategories` + `refreshAll`）
- `Future<void> refreshAll()`
- `void previousMonth()`, `void nextMonth()`
- `void setSearchQuery(String q)`, `setFilterType(TransactionType?)`, `setFilterCategoryId(String?)`, `setFilterSelectedMonthOnly(bool)`, `setFilterWithReceiptOnly(bool)`, `clearHistoryFilters()`
- `Future<TransactionItem> saveTransaction({String? id, required TransactionType type, required double amount, required String categoryId, required DateTime date, required String note, String? receiptFile, String? receiptThumbBase64})`
- `Future<void> deleteTransaction(String id)`
- `Future<void> restoreTransaction(TransactionItem tx)`（供左滑删除后 Undo 恢复！）
- `Future<void> saveCategory({String? id, required String name, required int iconCode, required int colorValue})`
- `Future<void> deleteCustomCategory(String id)`
- `int transactionCountForCategory(String categoryId)`
- `Future<void> saveBudget({String? id, String? categoryId, required double limitAmount})`
- `Future<void> deleteBudget(String id)`
- `Future<void> saveSavingsGoal({String? id, required String title, required double targetAmount, required DateTime deadline})`
- `Future<void> topUpSavingsGoal(String id, double addAmount)`
- `Future<void> deleteSavingsGoal(String id)`
- `Future<void> seedDemoStudentData()`（一键生成约 16 条贴合马来西亚学生日常的 MYR 样例数据，如 `Nasi lemak`, `Touch 'n Go MRT`, `PTPTN Allowance`, `Printing`, `Cafe Latte`，覆盖过去 3 个月 + 2 条预算 + 1 条储蓄目标，方便 Week 14 现场 Demo！）
- `Future<void> clearAllUserData()`（清空当前账号活跃记录，保留 7 个默认分类）

### 2.3 `lib/widgets/adaptive_shell.dart`
按课程第 3 章 Slide 27 要求实现响应式导航壳：
- 使用 `MediaQuery.sizeOf(context).width >= 600` 自动切换：
  - `< 600 dp`：底部 `NavigationBar`（5 项：`Dashboard`, `History`, `Add`, `Budgets`, `Profile`）
  - `>= 600 dp`：左侧 `NavigationRail` + 细竖分隔线 + 主内容区（`IndexedStack` 保持页面状态）
- 构造参数：`AdaptiveShell({super.key, required this.selectedIndex, required this.onDestinationSelected, required this.pages})`

### 2.4 `lib/screens/dashboard_screen.dart`
核心视觉层次（从上到下，告别普通平铺白框）：
1. **顶部深绿渐变 Hero 钱包卡**（内嵌月份切换、净结余大号等宽金额、收入/支出双栏、总预算细进度条、状态胶囊及右上角 TTS 语音朗读按钮回调 `onSpeakSummary`）。
2. **4 个圆形快捷动作按钮行**：`Expense`、`Receipt`、`Budget`、`Export`（≥48dp 触控区）。
3. **Pro 80%/100% 预算预警横幅**：有超标/接近上限预算时高亮展示（Free 用户展示柔和引导卡片）。
4. **3 格月度洞察卡**：`Daily Avg`、`Savings Rate`、`Top Category`（紧凑等宽排版，窄屏防溢出）。
5. **可交互 `fl_chart` 统计卡片**：
   - 切换 `Categories`（**圆环 Donut PieChart**：支持 `Expense / Income` 切换、点击扇区放大高亮并在圆心显示选中分类金额与占比！）与 `6-Month`（**BarChart**：带触摸 `BarTouchTooltipData` 浮窗显示具体 RM 数值）。
   - 空月份显示精致空状态提示，绝不除零崩溃。
6. **Recent Transactions**（最多 6 条，彩色圆底分类图标 + 收据小角标 + 点击打开详情弹窗）。

可选回调参数：`onOpenAdd`, `onOpenAddWithReceipt`, `onOpenBudgets`, `onOpenExport`, `onToggleTheme`, `isDarkMode`, `isPro`, `onSpeakSummary`, `isSpeaking`。

### 2.5 `lib/screens/add_transaction_screen.dart`
3 秒极速记账体验：
1. 顶部 `Expense / Income` 胶囊分段切换。
2. **超大居中金额输入区**：`RM` 前缀 + `36px w800` 等宽输入框 + **快捷金额胶囊行**（`+5` `+10` `+20` `+50` 点一下累加）。
3. **4 列彩色圆底分类图标网格**（使用 `CategoryItem.color` 和 `CategoryItem.icon`；选中态高亮底色与边框；右上角 `Manage` 跳分类管理）。
4. 紧凑圆角卡片：日期选择器 + 可选备注框。
5. **收据拍照插槽卡**：接受可选回调 `onCaptureReceipt`（拍照）与 `onPickGallery`（相册）、`onPreviewReceipt`（缩放查看），默认内置友好提示以便独立编译运行。
6. 保存后触发 `HapticFeedback.mediumImpact()`；如果传入 `onAfterSaveBudgetCheck` 回调，立即检查是否跨过 80%/100% 并弹出预警弹窗！

### 2.6 `lib/screens/history_screen.dart` & `lib/widgets/transaction_detail_sheet.dart`
- 顶部圆角胶囊搜索栏（匹配备注与分类名）。
- 横向筛选胶囊条：`All / Expenses / Income`、`当前月 / All Months`、`With Receipt`（仅看带收据账单）、以及分类筛选。
- **当前筛选汇总条**：左侧 `X entries`，右侧净额 `+/-RM xxx.xx`。
- **按天分组列表**：使用 `formatDayGroupHeader` 显示 `Today`、`Yesterday`、`20 Dec 2026` 及当天收支小计。
- **左滑删除 + SnackBar `Undo` 撤销**（`Dismissible` 配合 `restoreTransaction`）。
- 点击条目弹出底部圆角 `TransactionDetailSheet`：大号金额、分类徽章、日期、备注、收据缩略图预览入口、`Edit` / `Delete` 按钮。

### 2.7 `lib/screens/budgets_goals_screen.dart`
- 顶部月度切换器 + **`Overall Monthly Budget` 视觉大卡**（大进度条 + 已花/剩余金额 + 三元无障碍状态标签）。
- 分类预算列表（每个带对应分类彩色图标 + 进度条 + 编辑/删除）。
- 下方 **`Savings Goals (Pro)`** 区块（Free 显示升级引导卡，Pro 支持新建/编辑/Top Up/删除目标；支持可选 `goalCardBuilder` 嵌入 MA LINGXIANG 的 `SavingsGoalCard`）。
- AppBar 右上角提供 **`Categories`** 管理入口。

### 2.8 `lib/screens/manage_categories_screen.dart`
- 明确分区展示 **Default Categories (7, incl. `Other`, protected)** 与 **Custom Categories**。
- 每行显示彩色圆底图标、名称、**关联账单数**（调用 `transactionCountForCategory`）。
- 新增/编辑弹窗支持：**名称输入 + 16 个图标选择器 + 12 色调色板选择器**。
- 删除自定义分类时明确弹窗告知：*"Linked transactions will move to Other and linked budgets will be removed."*

---

## 3. 避坑清单
1. `fl_chart 1.3.2`：注意 `PieTouchData(touchCallback: ...)` 检查 `event.isInterestedForInteractions` 与 `pieTouchResponse?.touchedSection` 防空指针。
2. 窄屏测试（`400×800`）重点防止 `Row` 溢出：所有可变长标题/金额用 `Expanded` + `maxLines: 1, overflow: TextOverflow.ellipsis`。
3. Flutter 3.x+ 使用 `RadioGroup` / `DropdownButtonFormField(initialValue: ...)`（不要用已弃用的 `value:`）。
4. `withValues(alpha: ...)` 替代 `withOpacity(...)`。
5. 不直接导入其它未合并分支文件，保证本分支 CI 独立全绿。

---

## 4. 验收标准（DoD）
- [ ] 9 个文件全部完成并符合公开 API 与 Fintech 视觉规范。
- [ ] 400px 窄屏与 >=600px 平板/横屏无任何 `RenderFlex overflow`。
- [ ] `flutter analyze --no-fatal-infos` 与 `flutter test` 全绿。
- [ ] 分支推送 `feat/frontend-core-screens`，PR 正文写 `Closes #5`。

---

## 5. 完整 Git 操作命令
```bash
git clone https://github.com/pingwenchao/Group2_SpendWise.git
cd Group2_SpendWise
git config user.name "CHEN SHUAIPENG"
git config user.email "你的GitHub绑定邮箱"
git checkout -b feat/frontend-core-screens
flutter pub get
flutter analyze --no-fatal-infos
flutter test
git add .
git commit -m "feat(frontend): implement adaptive shell, interactive charts, quick add, grouped history, and budgets"
git push -u origin feat/frontend-core-screens
```

---

## 6. Week 14 答辩 Q&A 预测题
1. **如何让 App 同时适配手机竖屏与平板/横屏？**（答：`AdaptiveShell` 依据 `MediaQuery.sizeOf(context).width >= 600` 自动切换 `NavigationBar` 与 `NavigationRail`，配合 `IndexedStack` 保持页面状态。）
2. **`fl_chart` 在当月没有任何消费记录时会不会报错？**（答：不会；渲染前校验 `expenseByCategory.isEmpty || totalExpense <= 0`，自动切换为引导记账的空状态卡。）
3. **误删了一条账单怎么恢复？**（答：左滑删除采用 SQLite 软删除并弹出带 `Undo` 的 SnackBar，点击立即调用 `restoreTransaction` 还原。）

---

## 7. 可直接复制的完整 AI 辅助开发 Prompt
```text
You are implementing Issue #5 (feat/frontend-core-screens) for the SSW3401 Group 2 Flutter Android project `Group2_SpendWise`.
Strictly follow `docs/handoffs/03_chen_shuaipeng_frontend.md` and depend ONLY on files on `main` (`lib/models/*`, `lib/data/repositories/spendwise_repository.dart`, `lib/theme/spendwise_theme.dart`).
ONLY create/edit these 9 files:
- lib/utils/formatters.dart
- lib/viewmodels/finance_viewmodel.dart
- lib/widgets/adaptive_shell.dart
- lib/widgets/transaction_detail_sheet.dart
- lib/screens/dashboard_screen.dart
- lib/screens/add_transaction_screen.dart
- lib/screens/history_screen.dart
- lib/screens/budgets_goals_screen.dart
- lib/screens/manage_categories_screen.dart
Expose optional callbacks for unmerged peer features (camera capture, TTS summary, Pro upgrade navigation, instant budget alert check, custom goal card builder) so this branch compiles cleanly standalone.
Key UX upgrades: Emerald Fintech gradient Dashboard hero card, 4 quick actions, 3 monthly insights (Daily Avg, Savings Rate, Top Category), interactive fl_chart 1.3.2 donut chart (tap slice highlight + Expense/Income toggle) & 6-month bar chart with tooltips, centered large MYR Add screen with +5/+10/+20/+50 chips & 4-column colored icon grid, day-grouped History with With Receipt filter + summary strip + swipe-to-delete Undo, and custom categories with icon + color picker + transaction count.
Verify narrow 400px screens have zero RenderFlex overflows, and run `flutter analyze --no-fatal-infos` and `flutter test`.
```
