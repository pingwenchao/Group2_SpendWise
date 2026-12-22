# SpendWise v2 开发交接说明书 — 02 UI / UX Designer

## 1. 任务基本信息与硬红线
- **负责人：** LI JINZE（Matric: `226805` · GitHub: `@dawnL1777` · Email: `226805@student.upm.edu.my`）
- **关联 Issue：** https://github.com/pingwenchao/Group2_SpendWise/issues/4
- **目标分支：** `feat/ui-design-system`
- **核心目标：** 彻底重塑 SpendWise 的视觉品质，做成**现代极简深翡翠 Fintech 风格**（参考 Wise / Revolut / Monarch 的层次与精致度），告别“满屏白底粗灰框卡片”。

### 允许新建 / 修改的文件（零跨分支冲突）
- `lib/theme/spendwise_theme.dart`
- `lib/viewmodels/theme_viewmodel.dart`
- `lib/widgets/hero_balance_card.dart`
- `lib/widgets/status_badge.dart`
- `lib/widgets/empty_state_card.dart`
- `lib/widgets/section_header.dart`
- `lib/screens/auth_screen.dart`
- `lib/screens/profile_sync_screen.dart`

### 严禁修改的冻结文件 & 独立编译规则
- 禁止修改 `lib/models/*`、`lib/data/*`、`pubspec.yaml`、`android/*`、`.github/*`、`lib/main.dart`、`lib/app.dart`。
- **极其重要：** `feat/ui-design-system` 必须在没有合并 `#3 Backend` 的情况下**独立通过 CI 编译与测试**！因此 `AuthScreen` 和 `ProfileSyncScreen` 请采用**纯回调参数设计**（不要直接 `import` `auth_viewmodel.dart` / `sync_viewmodel.dart`），由组长在 `lib/app.dart` 统一接线。

---

## 2. 视觉设计规范（Design Tokens）
- **品牌主色：**
  - 深翡翠 `deepEmerald`: `#064E3B`
  - 主青绿 `brandTeal`: `#0F766E`
  - 亮翡翠 `brightEmerald`: `#10B981`
  - 鎏金点缀（Pro 权益）`warmGold`: `#F59E0B`
- **画布与卡片：**
  - Light 画布：`#F5F7F6`｜卡片：`#FFFFFF`｜柔和投影 `Color(0x0D0F172A)` blur 16 offset `(0, 6)`｜弱描边 `0.6px` `#E7ECEB`
  - Dark 画布：`#0A1110`｜卡片：`#131D1B`｜弱描边 `0.7px` `#22312E`
  - 圆角：主 Hero 卡片 `24px`、常规卡片 `20px`、按钮/输入框 `16px`、徽章胶囊 `999px`
- **字体与金额排版：** 所有 RM 金额必须加 `FontFeature.tabularFigures()`（对齐不跳动）；主余额 `32px w800 letterSpacing -0.8`。
- **无障碍规范（Ch3）：** 所有按钮/图标触控区 `>= 48×48 dp`；关键图标按钮配 `tooltip` 和 `Semantics`；状态提示必须同时包含**图标 + 文字 + 颜色**（绝不能只用红/绿区分）。

---

## 3. 逐文件详细技术规格与统一公开 API

### 3.1 `lib/theme/spendwise_theme.dart`
在 `main` 现有基线基础上进一步打磨（**保留** `SpendWiseStatus` 枚举及其 `label`, `icon`, `color(BuildContext)` 方法，保留 `heroGradient`, `softCardShadow`, `tabular()`, `light()`, `dark()`），并补充：
- `static const LinearGradient proBannerGradient`（深翡翠 → 墨金过渡或翡翠高光）
- `static BoxDecoration elevatedCard(BuildContext context, {double radius = 20})` 统一卡片阴影装饰器
- `SnackBarThemeData`（圆角 floating SnackBar）、`ChipThemeData`、`BottomSheetThemeData`（顶部圆角 `24px`）、`DividerThemeData`（极浅分隔线）。

### 3.2 `lib/viewmodels/theme_viewmodel.dart`
`ChangeNotifier`，使用 `shared_preferences`（key: `'dark_mode'`）：
- `ThemeMode get themeMode`
- `bool get isDarkMode`
- `Future<void> load()`
- `Future<void> toggleTheme()`
- `Future<void> setDarkMode(bool enabled)`

### 3.3 `lib/widgets/hero_balance_card.dart`
Dashboard 顶部深翡翠渐变主视觉钱包卡（无粗糙边框，内置两个 subtle 装饰圆环增加金融质感）：
```dart
class HeroBalanceCard extends StatelessWidget {
  final String monthLabel;
  final String netBalanceText;
  final String incomeText;
  final String expenseText;
  final double? budgetProgress; // 0.0 - 1.0, nullable if no overall budget
  final SpendWiseStatus status;
  final String statusLabel;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback? onSpeakSummary; // TTS button slot (Week 11)
  final bool isSpeaking;
}
```
- 顶行：月份切换（`< December 2026 >`）+ 右上角精致圆形 **TTS 喇叭按钮**（`isSpeaking` 时切换为 `Icons.stop_rounded` 并带高亮反馈）。
- 中部：`Net Balance` 小标签 + `32px w800` 大金额 + 半透明状态徽章（图标 + 文字）。
- 若 `budgetProgress != null`，渲染一条精致细圆角微进度条（显示本月总预算消耗进度）。
- 底部：两个玻璃拟态半透明小块（`Income` / `Expenses`，带箭头图标与等宽金额）。

### 3.4 `lib/widgets/status_badge.dart`
非纯色三元语义胶囊：
- `StatusBadge({super.key, required this.label, required this.icon, required this.color, this.onDark = false})`
- `factory StatusBadge.fromBudgetStatus(BuildContext context, SpendWiseStatus status, {String? overrideLabel, bool onDark = false})`
- 包含 `Semantics(label: label, child: ...)`。

### 3.5 `lib/widgets/empty_state_card.dart`
精致空状态组件：圆形柔色图标容器 + 加粗标题 + 两行说明 + 可选主行动按钮（≥48dp 高度）。
- `EmptyStateCard({super.key, required this.icon, required this.title, required this.subtitle, this.actionLabel, this.onAction})`

### 3.6 `lib/widgets/section_header.dart`
统一区块标题栏：左侧 `titleMedium w800`，右侧可选 `TextButton` 行动按钮。
- `SectionHeader({super.key, required this.title, this.actionLabel, this.onAction})`

### 3.7 `lib/screens/auth_screen.dart`
高颜值登录/注册网关（纯回调解耦，无跨分支依赖）：
```dart
class AuthScreen extends StatefulWidget {
  final bool isFirebaseBacked;
  final bool isLoading;
  final String? errorMessage;
  final Future<bool> Function(String email, String password) onSignIn;
  final Future<bool> Function(String name, String email, String password) onRegister;
  final Future<bool> Function()? onLocalDemoSignIn;
  final Future<bool> Function(String email)? onSendPasswordReset;
  final VoidCallback? onClearError;
  final VoidCallback? onToggleTheme;
  final bool isDarkMode;
}
```
视觉布局要求：
- 顶部深翡翠渐变弧形/圆角品牌头部（白色钱包图标容器 + `SpendWise` 大字 + 副标题 + 云端/离线状态胶囊 + 右上角深浅色切换按钮）。
- 下方漂浮微阴影白色圆角表单卡：`Sign In` / `Register` 平滑分段切换、姓名/邮箱/密码输入框（含显隐开关与实时校验）、`Forgot Password?` 弹窗、错误警示条（`errorContainer` + 图标 + 文字）、加载转圈主按钮。
- 非 Firebase 模式时展示精致的 `Continue in Local Preview` 次级按钮。
- 底部隐私承诺小字：*"Only your name, email, and records you enter are stored. No bank login required."*
- 使用 `SingleChildScrollView` + `ConstrainedBox(maxWidth: 440)` 确保手机竖屏、横屏和平板均美观不溢出。

### 3.8 `lib/screens/profile_sync_screen.dart`
个人中心、同步、导出与 Pro 入口页（纯回调解耦）：
```dart
class ProfileSyncScreen extends StatelessWidget {
  final UserProfile? user;
  final bool isFirebaseBacked;
  final bool isOnline;
  final bool isSyncing;
  final String formattedLastSynced;
  final String? syncStatusMessage;
  final String? syncErrorMessage;
  final String selectedMonthLabel;
  final int monthEntryCount;
  final bool isDarkMode;
  final bool isExportingPdf;
  final bool isExportingCsv;
  final Future<void> Function(String newName) onUpdateName;
  final Future<void> Function() onSendEmailVerification;
  final Future<void> Function() onReloadVerification;
  final ValueChanged<bool> onToggleDarkMode;
  final ValueChanged<bool> onTogglePro;
  final ValueChanged<bool> onToggleSyncThumbnails;
  final VoidCallback onOpenProUpgrade;
  final VoidCallback onManageCategories;
  final Future<void> Function() onSyncNow;
  final Future<void> Function() onExportPdf;
  final Future<void> Function() onExportCsv;
  final Future<void> Function()? onLoadDemoData;
  final Future<void> Function()? onClearDemoData;
  final VoidCallback onSignOut;
}
```
区块布局要求：
1. **用户头像卡**：首字母渐变圆形头像 + 姓名 + **编辑昵称按钮弹窗** + 邮箱 + `FREE/PRO` 胶囊 + **邮箱验证状态条**（未验证时提供 `Verify Email` / `Refresh` 按钮）+ 可复制 `UID`。
2. **SpendWise Pro 翡翠/鎏金横幅卡**：点击触发 `onOpenProUpgrade`；右侧附快速演示开关 `onTogglePro`。
3. **Cloud Backup & Sync 面板**：在线/离线 `StatusBadge`、后端类型（`Cloud Firestore` / `Local Demo Sync`）、上次同步时间、`Sync Compact Receipt Thumbnails (<150 KB)` 开关（附诚实隐私说明）、状态/错误文字、`Sync Now` 按钮。
4. **Monthly Report Export 面板**：当月笔数说明 + `Export PDF` / `Export CSV` 双按钮（带 loading 转圈，Free 用户禁用并提示）。
5. **Preferences & Tools 卡片**：`Dark Mode` 开关、`Manage Categories` 入口、以及可选的 `Demo Data Tools`（一键填充/清空学生样例数据，带确认弹窗）。
6. 底部精致红色描边 **`Sign Out`** 按钮（带确认弹窗）。

---

## 4. 避坑清单
1. **不要直接导入 `auth_viewmodel.dart`、`sync_viewmodel.dart`、`finance_viewmodel.dart`**，否则你的分支在 CI 里单独跑测试会报 `uri_does_not_exist`。
2. Flutter 新版用 `.withValues(alpha: 0.14)` 代替已弃用的 `.withOpacity(0.14)`。
3. `Row` 内长文本（用户名、邮箱、状态提示、UID）必须包 `Expanded` + `maxLines: 1, overflow: TextOverflow.ellipsis`。
4. 不要在卡片上再加粗边框 `Border.all(width: 1.5)`，保持微阴影 + 极浅描边（`0.6–0.7px`）。

---

## 5. 验收标准（DoD）
- [ ] 上述 8 个文件完成，视觉达到现代 Fintech 水准且 Light/Dark 双主题和谐。
- [ ] `flutter analyze --no-fatal-infos` 与 `flutter test` 全部通过。
- [ ] 在 PR 中附上 Light Mode 与 Dark Mode 的 UI 预览截图。
- [ ] 分支推送 `feat/ui-design-system`，PR 正文写 `Closes #4`。

---

## 6. 完整 Git 操作命令
```bash
git clone https://github.com/pingwenchao/Group2_SpendWise.git
cd Group2_SpendWise
git config user.name "LI JINZE"
git config user.email "你的GitHub绑定邮箱"
git checkout -b feat/ui-design-system
flutter pub get
flutter analyze --no-fatal-infos
flutter test
git add .
git commit -m "feat(ui): build Fintech Material 3 design system, AuthScreen, and ProfileSyncScreen"
git push -u origin feat/ui-design-system
```

---

## 7. Week 14 答辩 Q&A 预测题
1. **你们的界面是如何体现 Material 3 无障碍（Accessibility）规范的？**（答：全站 ≥48×48 dp 触控区、非纯色 `StatusBadge` 图标+文字+色彩三元提示、`Semantics` 标签、Light/Dark 高对比度及等宽数字排版。）
2. **为什么要专门封装 `HeroBalanceCard` 和 `StatusBadge` 这些组件？**（答：统一设计语言、避免复制粘贴代码、支持跨页面复用与独立 Widget 测试。）
3. **为什么要给 `AuthScreen` 和 `ProfileSyncScreen` 设计纯回调参数？**（答：实现 UI 与业务 ViewModel 解耦，支持设计分支与后端分支零冲突并行开发和确定性测试。）

---

## 8. 可直接复制的完整 AI 辅助开发 Prompt
```text
You are implementing Issue #4 (feat/ui-design-system) for the SSW3401 Group 2 Flutter Android project `Group2_SpendWise`.
Strictly follow `docs/handoffs/02_li_jinze_ui_ux.md`.
ONLY create/edit these 8 files:
- lib/theme/spendwise_theme.dart
- lib/viewmodels/theme_viewmodel.dart
- lib/widgets/hero_balance_card.dart
- lib/widgets/status_badge.dart
- lib/widgets/empty_state_card.dart
- lib/widgets/section_header.dart
- lib/screens/auth_screen.dart
- lib/screens/profile_sync_screen.dart
IMPORTANT: The branch must compile standalone against `main`! Do NOT import files from other unmerged branches (no auth_viewmodel/sync_viewmodel/finance_viewmodel). Use the exact callback-based constructor signatures specified in `02_li_jinze_ui_ux.md`.
Design goal: Modern minimalist Emerald Fintech aesthetic (Wise/Revolut style) — soft `#F5F7F6` light canvas / `#0A1110` dark canvas, subtle shadows, 20-24px rounded corners, deep emerald gradient Hero card (`#064E3B` -> `#0F766E` -> `#0D9488`), tabular MYR figures, >=48x48dp touch targets, Semantics labels, non-color-only StatusBadge, `.withValues(alpha: ...)`.
Keep `SpendWiseStatus` enum and `SpendWiseTheme.light()/dark()/heroGradient/softCardShadow/tabular` compatible with `main`.
Verify with `flutter analyze --no-fatal-infos` and `flutter test`.
```
