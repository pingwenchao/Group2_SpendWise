// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'SpendWise';

  @override
  String get appTagline => '专为学生打造的智能记账助手';

  @override
  String get appFooterVersion => 'SpendWise v3.0.5 · 离线优先个人财务助手';

  @override
  String get navHome => '首页';

  @override
  String get navHistory => '账单';

  @override
  String get navAdd => '记账';

  @override
  String get navBudgets => '规划';

  @override
  String get navProfile => '我的';

  @override
  String get commonCancel => '取消';

  @override
  String get commonSave => '保存';

  @override
  String get commonCreate => '创建';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonDelete => '删除';

  @override
  String get commonRemove => '移除';

  @override
  String get commonClose => '关闭';

  @override
  String get commonRetry => '重试';

  @override
  String get commonReset => '重置';

  @override
  String get commonUndo => '撤销';

  @override
  String get commonGotIt => '知道了';

  @override
  String get commonView => '查看';

  @override
  String get commonSettings => '设置';

  @override
  String get commonClear => '清空';

  @override
  String get commonManage => '管理';

  @override
  String get commonSeeAll => '查看全部';

  @override
  String get commonAddPlus => '+ 添加';

  @override
  String get commonNone => '暂无';

  @override
  String get commonYes => '是';

  @override
  String get commonNo => '否';

  @override
  String get commonLoading => '请稍候';

  @override
  String get commonSaving => '保存中...';

  @override
  String get commonInProgress => '处理中';

  @override
  String get commonLightMode => '切换到浅色模式';

  @override
  String get commonDarkMode => '切换到深色模式';

  @override
  String get commonPreviousMonth => '上个月';

  @override
  String get commonNextMonth => '下个月';

  @override
  String get commonGenericError => '操作失败，请稍后重试。';

  @override
  String get commonProBadge => 'PRO';

  @override
  String get commonFreeBadge => '免费版';

  @override
  String get commonDemo => '演示';

  @override
  String get commonOnline => '在线';

  @override
  String get commonOffline => '离线';

  @override
  String get commonExpense => '支出';

  @override
  String get commonExpenses => '支出';

  @override
  String get commonIncome => '收入';

  @override
  String get commonAll => '全部';

  @override
  String get commonToday => '今天';

  @override
  String get commonYesterday => '昨天';

  @override
  String get commonOther => '其他';

  @override
  String commonEntriesCount(int count) {
    return '$count 笔记录';
  }

  @override
  String commonTransactionsCount(int count) {
    return '$count 笔账单';
  }

  @override
  String get statusOnTrack => '正常';

  @override
  String get statusNearLimit => '接近上限';

  @override
  String get statusOverBudget => '已超预算';

  @override
  String get catFood => '餐饮';

  @override
  String get catTransport => '交通';

  @override
  String get catStudy => '学习';

  @override
  String get catBills => '账单';

  @override
  String get catShopping => '购物';

  @override
  String get catAllowance => '零用钱';

  @override
  String get catOther => '其他';

  @override
  String get authCloudReady => '云端账户已就绪';

  @override
  String get authLocalPreviewBadge => '本地离线预览';

  @override
  String get authSignIn => '登录';

  @override
  String get authRegister => '注册';

  @override
  String get authCreateAccount => '创建账户';

  @override
  String get authFullName => '姓名';

  @override
  String get authEmail => '邮箱';

  @override
  String get authEmailHint => 'name@student.upm.edu.my';

  @override
  String get authPassword => '密码';

  @override
  String get authPasswordHelper => '至少 6 位字符';

  @override
  String get authShowPassword => '显示密码';

  @override
  String get authHidePassword => '隐藏密码';

  @override
  String get authForgotPassword => '忘记密码？';

  @override
  String get authContinueLocalPreview => '以本地预览模式继续';

  @override
  String get authPrivacyNote => '仅保存你的姓名、邮箱及手动录入的账单，无需绑定银行卡。';

  @override
  String get authDismissError => '关闭提示';

  @override
  String get authResetPasswordTitle => '重置密码';

  @override
  String get authResetPasswordCloudMsg => '输入你的账户邮箱，我们将发送密码重置链接。';

  @override
  String get authResetPasswordLocalMsg => '当前为本地预览模式，不会发送真实邮件。';

  @override
  String get authAccountEmailLabel => '账户邮箱';

  @override
  String get authSendLink => '发送链接';

  @override
  String authResetSentCloud(String email) {
    return '如果 $email 已注册，重置链接已发送，请留意垃圾邮件文件夹。';
  }

  @override
  String get authResetSentLocal => '本地预览模式：未发送真实邮件。';

  @override
  String get authErrNameEmpty => '请输入姓名。';

  @override
  String get authErrNameShort => '姓名至少需要 2 个字符。';

  @override
  String get authErrEmailEmpty => '请输入邮箱。';

  @override
  String get authErrEmailInvalid => '请输入有效的邮箱地址。';

  @override
  String get authErrPasswordEmpty => '请输入密码。';

  @override
  String get authErrPasswordCreate => '请设置密码。';

  @override
  String get authErrPasswordShort => '密码至少需要 6 位字符。';

  @override
  String get heroNetBalance => '本月结余';

  @override
  String get heroMonthlyBudgetUsed => '本月预算已用';

  @override
  String get heroReadSummary => '语音播报月度总结';

  @override
  String get heroStopReading => '停止播报';

  @override
  String get heroExceedsIncome => '支出已超过收入';

  @override
  String heroVoiceUnavailable(String script) {
    return '语音不可用（请检查媒体音量或系统 TTS 设置）— $script';
  }

  @override
  String get dashQuickExpense => '记一笔';

  @override
  String get dashQuickReceipt => '拍小票';

  @override
  String get dashQuickBudget => '设预算';

  @override
  String get dashQuickExport => '导出';

  @override
  String get dashBudgetExceeded => '已超过预算上限';

  @override
  String get dashBudgetApproaching => '接近预算上限';

  @override
  String dashFreeAlertReached(int count) {
    return '有 $count 项预算达到提醒阈值 — 升级 Pro 开启 80%/100% 即时提醒。';
  }

  @override
  String get dashFreeAlertPromo => '升级 SpendWise Pro 解锁 80%/100% 预算提醒与云端同步。';

  @override
  String get dashDailyAvg => '日均支出';

  @override
  String get dashSavingsRate => '结余率';

  @override
  String get dashTopCategory => '最大支出';

  @override
  String get dashAnalyticsTitle => '收支分析';

  @override
  String get dashTabCategories => '分类';

  @override
  String get dashTabSixMonth => '近6月';

  @override
  String dashNoDataInMonth(String type, String month) {
    return '$month暂无$type数据';
  }

  @override
  String dashAddDataHint(String type) {
    return '添加一笔$type记录即可查看分类占比。';
  }

  @override
  String get dashAddRecord => '去记账';

  @override
  String dashTotalType(String type) {
    return '$type合计';
  }

  @override
  String get dashBarHint => '记账后点击任意柱状图即可查看当月合计。';

  @override
  String get dashRecentTransactions => '近期账单';

  @override
  String dashNoRecordsInMonth(String month) {
    return '$month暂无记录';
  }

  @override
  String get dashNoRecordsSubtitle => '记录你的第一笔消费或生活费，图表与月度分析将自动生成。';

  @override
  String get dashAddFirstTx => '记下第一笔';

  @override
  String get dashTrySampleData => '载入演示账单数据';

  @override
  String get dashSampleLoaded => '已载入马来西亚学生演示账单。';

  @override
  String dashDeletedTx(String amount) {
    return '已删除 $amount';
  }

  @override
  String dashUndoFailed(String error) {
    return '撤销删除失败：$error';
  }

  @override
  String dashDeleteFailed(String error) {
    return '删除失败：$error';
  }

  @override
  String get historyTitle => '账单明细';

  @override
  String get historySearchHint => '搜索备注、分类或金额...';

  @override
  String get historyClearSearch => '清空搜索';

  @override
  String get historyAllMonths => '全部月份';

  @override
  String get historyWithReceipt => '含小票';

  @override
  String get historyCategory => '分类';

  @override
  String get historyFilterByCategory => '按分类筛选';

  @override
  String get historyAllCategories => '全部分类';

  @override
  String get historyEmptyTitle => '还没有任何账单';

  @override
  String get historyEmptySubtitle => '开始记录每日餐饮、交通或生活费，轻松掌握消费脉络。';

  @override
  String get historyRecordTx => '去记账';

  @override
  String get historyNoMatchTitle => '没有符合条件的记录';

  @override
  String get historyNoMatchSubtitle => '可尝试清空搜索词或切换为“全部月份”查看更多记录。';

  @override
  String get historyClearFilters => '清空筛选';

  @override
  String get historyReceiptTag => '小票';

  @override
  String get addTitle => '快速记账';

  @override
  String get addEditTitle => '编辑账单';

  @override
  String get addIncomeAmount => '收入金额';

  @override
  String get addExpenseAmount => '支出金额';

  @override
  String get addAmountHintEmpty => '请输入金额。';

  @override
  String get addAmountHintPositive => '金额必须大于 0。';

  @override
  String get addAmountHintMax => '金额过大，请检查输入。';

  @override
  String get addCategoryLabel => '分类';

  @override
  String get addLoadingCategories => '正在加载分类...';

  @override
  String get addDateLabel => '日期';

  @override
  String get addNoteLabel => '备注（选填）';

  @override
  String get addNoteHint => '例如：椰浆饭、地铁充值、打印讲义';

  @override
  String get addReceiptTitle => '小票照片（选填）';

  @override
  String get addReceiptHint => '附加压缩后的小票照片方便核对或社团报销，仅私密保存于本机。';

  @override
  String get addReceiptCamera => '拍照';

  @override
  String get addReceiptGallery => '相册';

  @override
  String get addReceiptAttached => '已附加小票';

  @override
  String addReceiptAttachedWithSize(String size) {
    return '已附加小票（$size）';
  }

  @override
  String addReceiptStoredPrivately(String size) {
    return '$size · 私密保存于本机';
  }

  @override
  String get addReceiptTapPreview => '点击预览查看大图';

  @override
  String get addReceiptPreviewTooltip => '预览小票';

  @override
  String get addReceiptRemoveTooltip => '移除小票';

  @override
  String get addSaveExpense => '保存支出';

  @override
  String get addSaveIncome => '保存收入';

  @override
  String get addUpdateTx => '更新账单';

  @override
  String addSavedMsg(String type, String amount) {
    return '已保存$type $amount。';
  }

  @override
  String get addSelectCurrency => '选择货币';

  @override
  String get addBaseCurrencyBadge => '主货币';

  @override
  String addFxRateInfo(String from, String rate, String to) {
    return '1 $from ≈ $rate $to';
  }

  @override
  String addFxConverted(String amount) {
    return '折合：$amount';
  }

  @override
  String get addFxEditRate => '改汇率';

  @override
  String get addFxRefresh => '刷新';

  @override
  String get addFxRatesUpdated => '汇率已更新。';

  @override
  String get addFxRatesFallback => '当前离线 — 使用内置参考汇率。';

  @override
  String get addFxCustomRateTitle => '自定义汇率';

  @override
  String addFxCustomRateLabel(String from, String to) {
    return '1 $from 兑换（$to）';
  }

  @override
  String get addFxCustomRateHint => '留空则使用默认汇率。';

  @override
  String get addFxRateInvalid => '请输入大于 0 的有效汇率。';

  @override
  String get addFxResetRate => '自动汇率';

  @override
  String get addFxLiveLabel => '实时汇率';

  @override
  String get addFxReferenceLabel => '参考汇率';

  @override
  String get addFxManualLabel => '手动汇率';

  @override
  String get detailNoteEmpty => '无备注';

  @override
  String get detailOriginalAmount => '原币金额';

  @override
  String get detailReceiptAttached => '已附加小票';

  @override
  String get detailCloudThumb => '云端压缩缩略图';

  @override
  String get budgetsTitle => '规划';

  @override
  String get budgetsCategoriesBtn => '分类';

  @override
  String get budgetsOverallTitle => '月度总预算';

  @override
  String budgetsSpentSoFar(String amount) {
    return '当前已花费：$amount';
  }

  @override
  String get budgetsSetOverallBtn => '设置月度总预算';

  @override
  String get budgetsSpent => '已花费';

  @override
  String get budgetsRemaining => '剩余';

  @override
  String get budgetsOverBy => '超出';

  @override
  String budgetsLimitLabel(String amount) {
    return '上限：$amount';
  }

  @override
  String budgetsLeft(String amount) {
    return '剩余 $amount';
  }

  @override
  String budgetsOverByValue(String amount) {
    return '超出 $amount';
  }

  @override
  String get budgetsCategorySection => '分类预算';

  @override
  String get budgetsNoCatTitle => '暂未设置分类预算';

  @override
  String get budgetsNoCatSubtitle => '为餐饮、购物等分类设置上限，更轻松规划每月生活费。';

  @override
  String get budgetsAddCatBtn => '添加分类预算';

  @override
  String get budgetsSetDialogTitle => '设置月度预算';

  @override
  String get budgetsEditDialogTitle => '编辑预算';

  @override
  String budgetsMonthPrefix(String month) {
    return '月份：$month';
  }

  @override
  String get budgetsScopeLabel => '预算范围';

  @override
  String budgetsExistingLimit(String amount) {
    return '当前上限：$amount — 保存后将直接覆盖更新。';
  }

  @override
  String budgetsMonthlyLimitLabel(String code) {
    return '月度上限（$code）';
  }

  @override
  String get budgetsSaveBtn => '保存预算';

  @override
  String get budgetsSavedMsg => '预算已保存。';

  @override
  String get budgetsRemoveTitle => '移除预算？';

  @override
  String budgetsRemoveBody(String label) {
    return '确定移除本月“$label”预算上限吗？';
  }

  @override
  String budgetsRemovedMsg(String label) {
    return '已移除 $label。';
  }

  @override
  String get alertDialogTitle => '预算提醒';

  @override
  String alertDialogLine(
    String status,
    int percent,
    String spent,
    String limit,
  ) {
    return '$status · 已用 $percent%\n$spent / $limit';
  }

  @override
  String get goalsSection => '储蓄目标（Pro）';

  @override
  String get goalsNewAction => '+ 新建目标';

  @override
  String get goalsNoGoalsTitle => '还没有储蓄目标';

  @override
  String get goalsNoGoalsSubtitle => '为学费、教材或新电脑制定储蓄计划，随时跟踪进度。';

  @override
  String get goalsCreateBtn => '创建储蓄目标';

  @override
  String get goalsUnlockTitle => '解锁储蓄目标';

  @override
  String get goalsUnlockSubtitle => 'SpendWise Pro 专属权益（RM 5.90/月）';

  @override
  String get goalsUnlockBody => '跟踪学费、教材或旅行目标，同时享受 80%/100% 即时预算提醒与云端备份。';

  @override
  String get goalsExplorePro => '了解 SpendWise Pro';

  @override
  String get goalsNewTitle => '新建储蓄目标';

  @override
  String get goalsEditTitle => '编辑储蓄目标';

  @override
  String get goalsTitleLabel => '目标名称';

  @override
  String get goalsTitleHint => '例如：下学期学费、新笔记本';

  @override
  String get goalsTitleEmpty => '请输入目标名称。';

  @override
  String goalsTargetLabel(String code) {
    return '目标金额（$code）';
  }

  @override
  String goalsCurrentSavedLabel(String code) {
    return '当前已存（$code）';
  }

  @override
  String goalsDeadlineLabel(String date) {
    return '截止日期：$date';
  }

  @override
  String get goalsSaveBtn => '保存目标';

  @override
  String goalsSavedMsg(String title) {
    return '储蓄目标“$title”已保存。';
  }

  @override
  String goalsTopUpTitle(String title) {
    return '存入“$title”';
  }

  @override
  String goalsAddAmountLabel(String code) {
    return '存入金额（$code）';
  }

  @override
  String get goalsAddSavingsBtn => '确认存入';

  @override
  String goalsToppedUpMsg(String amount, String title) {
    return '已向“$title”存入 $amount。';
  }

  @override
  String get goalsDeleteTitle => '删除储蓄目标？';

  @override
  String goalsDeleteBody(String title) {
    return '确定永久删除储蓄目标“$title”吗？';
  }

  @override
  String get goalsReached => '已达成';

  @override
  String goalsDueDate(String date) {
    return '截止 $date';
  }

  @override
  String get goalsSavedField => '已存';

  @override
  String get goalsTargetField => '目标';

  @override
  String get goalsRemainingField => '还差';

  @override
  String get goalsTopUpBtn => '存一笔';

  @override
  String get catsTitle => '分类管理';

  @override
  String get catsNewBtn => '新建分类';

  @override
  String get catsEditBtn => '编辑分类';

  @override
  String catsDefaultHeader(int count) {
    return '默认分类（$count 个，受保护）';
  }

  @override
  String get catsDefaultDesc => '内置分类（含“其他”）受保护，以确保多端同步稳定及删除自定义分类时安全归档。';

  @override
  String get catsDefaultBadge => '默认';

  @override
  String catsCustomHeader(int count) {
    return '自定义分类（$count 个）';
  }

  @override
  String get catsEmptyTitle => '还没有自定义分类';

  @override
  String get catsEmptySubtitle => '可以创建咖啡、打印、社团费等专属分类，并自定义图标与颜色。';

  @override
  String get catsCreateBtn => '创建分类';

  @override
  String get catsNameLabel => '分类名称';

  @override
  String get catsNameHint => '例如：咖啡、打印、社团费';

  @override
  String get catsPreviewDefault => '分类预览';

  @override
  String get catsNameEmpty => '请输入分类名称。';

  @override
  String get catsNameDuplicate => '已存在同名分类。';

  @override
  String get catsChooseIcon => '选择图标（16）';

  @override
  String get catsChooseColor => '选择颜色（12）';

  @override
  String catsCreatedMsg(String name) {
    return '已创建分类“$name”。';
  }

  @override
  String catsUpdatedMsg(String name) {
    return '已更新分类“$name”。';
  }

  @override
  String catsDeleteTitle(String name) {
    return '删除“$name”？';
  }

  @override
  String get catsDeleteBody => '关联账单将自动归入“其他”，相关分类预算将被移除。';

  @override
  String catsDeleteCountNote(int count) {
    return '当前有 $count 笔账单正在使用该分类。';
  }

  @override
  String catsDeletedMsg(String name) {
    return '已删除“$name”，关联账单已移至“其他”。';
  }

  @override
  String get profileTitle => '我的与同步';

  @override
  String get profileGuest => '访客';

  @override
  String get profileNotSignedIn => '未登录';

  @override
  String get profileEditName => '修改昵称';

  @override
  String get profileDisplayNameLabel => '昵称';

  @override
  String get profileEmailVerified => '邮箱已验证';

  @override
  String get profileEmailUnverifiedCloud => '邮箱尚未验证。请求发送链接后请查收邮件，然后点击刷新。';

  @override
  String get profileEmailUnverifiedLocal => '邮箱未验证。本地预览模式无法发送真实邮件。';

  @override
  String get profileRefresh => '刷新';

  @override
  String get profileVerifyEmail => '验证邮箱';

  @override
  String get profileCopyUid => '复制账号 UID';

  @override
  String get profileUidCopied => '已复制账号 UID。';

  @override
  String get profileProTitle => 'SpendWise Pro';

  @override
  String get profileProActive => '已激活，点击查看权益详情。';

  @override
  String get profileProPromo => '云端备份、预算提醒、报表导出与储蓄目标，低至 RM 5.90/月。';

  @override
  String get profileSyncSection => '云端备份与同步';

  @override
  String get profileBackendLabel => '云端后端';

  @override
  String get profileBackendFirestore => 'Cloud Firestore';

  @override
  String get profileBackendLocalDemo => '本地演示同步';

  @override
  String get profileLastSynced => '上次同步';

  @override
  String get profileSyncThumbsTitle => '同步压缩小票缩略图（<150 KB）';

  @override
  String get profileSyncThumbsSubtitle => '默认关闭。仅上传小尺寸预览图，高清原图永不离开本机。';

  @override
  String get profileSyncHintPro => '云端备份为 Pro 权益，你的数据安全保存在本机。';

  @override
  String get profileSyncHintOffline => '当前处于离线状态，更改已保存至本地，联网后可同步。';

  @override
  String get profileSyncNow => '立即同步';

  @override
  String get profileSyncing => '同步中...';

  @override
  String get profileExportSection => '月度报表导出';

  @override
  String profileEntriesToExport(String entries) {
    return '共 $entries待导出';
  }

  @override
  String get profileExportProOnly => 'PDF 与 CSV 导出为 Pro 权益。';

  @override
  String get profileExportPdf => '导出 PDF';

  @override
  String get profileExportCsv => '导出 CSV';

  @override
  String profileExportMonthTitle(String month) {
    return '导出 $month';
  }

  @override
  String profileExportReady(String entries) {
    return '共 $entries可导出为月度报表。';
  }

  @override
  String get profileExportPdfBtn => '导出月度 PDF';

  @override
  String get profileExportCsvBtn => '导出月度 CSV';

  @override
  String get profileExportCsvTip => '提示：如果备注包含中文，建议导出 CSV 查看完整内容。';

  @override
  String get profileExportLockedBanner =>
      '一键导出 PDF 与 CSV 月度报表包含在 SpendWise Pro（RM 5.90/月）。';

  @override
  String get profilePrefsSection => '偏好与工具';

  @override
  String get profileDarkMode => '深色模式';

  @override
  String get profileLanguage => '语言';

  @override
  String get profileLangSystem => '跟随系统';

  @override
  String get profileLangEn => 'English';

  @override
  String get profileLangZh => '简体中文';

  @override
  String get profileBaseCurrency => '主货币';

  @override
  String get profileCurrencyNote => '切换主货币仅修改显示符号与默认记账币种，不会自动改写历史账单金额。';

  @override
  String get profileFxRates => '实时汇率';

  @override
  String profileFxUpdatedAt(String time) {
    return '更新于 $time';
  }

  @override
  String get profileFxUsingFallback => '内置参考汇率';

  @override
  String get profileManageCategories => '分类管理';

  @override
  String get profileResetPassword => '重置密码';

  @override
  String get profileResetPasswordTitle => '重置密码？';

  @override
  String profileResetPasswordMsg(String email) {
    return '向 $email 发送密码重置链接？如未收到请检查垃圾邮件。';
  }

  @override
  String get profileDemoTools => '演示数据工具';

  @override
  String get profileLoadDemo => '载入演示';

  @override
  String get profileClearData => '清空数据';

  @override
  String get profileLoadDemoTitle => '载入演示数据？';

  @override
  String get profileLoadDemoMsg => '将向当前账户添加演示用学生账单、预算及储蓄目标。';

  @override
  String get profileClearTitle => '清空所有记录？';

  @override
  String get profileClearMsg => '这将删除当前账户内的全部账单、预算和目标，包括你手动添加的记录。';

  @override
  String get profileClearConfirm => '确认清空';

  @override
  String get profileSignOut => '退出登录';

  @override
  String get profileSignOutTitle => '退出登录？';

  @override
  String get profileSignOutMsg => '退出后需要重新登录才能查看你的账单记录。';

  @override
  String get profileNameUpdated => '昵称已更新。';

  @override
  String get profileVerifySentCloud => '验证邮件已发送。';

  @override
  String get profileVerifySentLocal => '本地预览：已模拟发送验证邮件。';

  @override
  String get profileVerifiedSynced => '邮箱已验证并同步到云端！';

  @override
  String profileVerifiedOffline(String error) {
    return '邮箱已在本地验证，但云端同步失败（$error），联网后将自动重试。';
  }

  @override
  String get profileStillUnverified => '尚未检测到验证，请打开收件箱或垃圾邮件中的链接后点击刷新。';

  @override
  String get profileAllCleared => '已清空该账户的全部记录。';

  @override
  String get profileAllClearedSynced => '已清空全部记录并同步到云端。';

  @override
  String profileAllClearedSyncPending(String reason) {
    return '已清空本地记录，但云端同步失败（$reason），联网后请点击立即同步。';
  }

  @override
  String get profilePdfShared => '月度 PDF 报表已调起分享。';

  @override
  String get profileCsvShared => '月度 CSV 报表已调起分享。';

  @override
  String get proTitle => 'SpendWise Pro';

  @override
  String get proPlanLabel => 'Pro 方案';

  @override
  String get proFreeLabel => '免费方案';

  @override
  String get proHeroTitle => '掌控预算，先人一步';

  @override
  String get proHeroBody => '80%/100% 即时超支提醒、多端云端备份，并可导出社团报销报表。';

  @override
  String get proDemoNotice => '课程演示模式 — 应用内一键切换（无真实扣费）';

  @override
  String get proYearly => '年付 · 省 30%';

  @override
  String get proMonthly => '月付';

  @override
  String get proYearlySub => '折合 RM 4.16/月 · 每年立省 RM 20.90';

  @override
  String get proMonthlySub => '每月 RM 5.90 · 12 个月共 RM 70.80';

  @override
  String get proCompareTitle => '方案对比';

  @override
  String get proFeatCore => '五大核心功能与离线 SQLite 存储';

  @override
  String get proFeatCamera => '相机拍小票与自动压缩';

  @override
  String get proFeatCharts => '基础月度图表与收支汇总';

  @override
  String get proFeatSync => 'Firebase 云端备份与多设备同步';

  @override
  String get proFeatThumb => '可选云端压缩小票缩略图（<150 KB）';

  @override
  String get proFeatAlerts => '80% / 100% 预算超支即时提醒';

  @override
  String get proFeatExport => '一键导出月度 PDF 与 CSV 报表';

  @override
  String get proFeatGoals => '自定义储蓄目标与存入记录';

  @override
  String get proFooterNote => '专为马来西亚学生定价 —— 每月不到一杯校园饮料，零广告，无需绑定银行账户。';

  @override
  String get proSwitchToFree => '切回免费版（演示）';

  @override
  String get proActivateDemo => '开启 Pro 体验（演示）';

  @override
  String get receiptViewerDefaultTitle => '小票';

  @override
  String get receiptViewerClose => '关闭小票预览';

  @override
  String get receiptViewerLocalOriginal => '本机原图';

  @override
  String get receiptViewerCloudThumb => '云端压缩缩略图';

  @override
  String get receiptViewerDeviceOnly => '仅本机';

  @override
  String get receiptViewerZoomHint => '双指缩放（1.0x–4.5x）· 拖动查看';

  @override
  String get receiptViewerUnavailableTitle => '小票照片仅保存在拍摄该照片的设备上。';

  @override
  String get receiptViewerUnavailableBody =>
      '高清小票原图仅私密存储于拍摄设备。如需跨设备预览缩略图，请在“我的”中开启 Pro 缩略图同步。';

  @override
  String get commonUltraBadge => 'ULTRA';

  @override
  String get planFreeName => '免费版';

  @override
  String get planProName => 'Pro';

  @override
  String get planUltraName => 'Ultra';

  @override
  String get plansTitle => 'SpendWise 方案';

  @override
  String get plansHeroBody => '选择适合你的方案 —— 五大核心记账功能永久免费。';

  @override
  String plansActiveTier(String tier) {
    return '当前：$tier';
  }

  @override
  String get plansProPriceMo => 'RM 5.90/月';

  @override
  String get plansProPriceYr => 'RM 49.90/年';

  @override
  String get plansUltraPriceMo => 'RM 9.90/月';

  @override
  String get plansUltraPriceYr => 'RM 89.90/年';

  @override
  String plansSwitchToTier(String tier) {
    return '当前：$tier';
  }

  @override
  String get plansFeatCloudSync => '云端备份与同步';

  @override
  String get plansFeatCsv => '月度 CSV 导出';

  @override
  String get plansFeatPdf => '月度 PDF 报表';

  @override
  String get plansFeatGoals => '储蓄目标';

  @override
  String get plansFeatAiChat => 'AI 财务顾问';

  @override
  String get plansFeatAiScan => 'AI 小票识别填单';

  @override
  String get plansFeatAlerts => '80% / 100% 预算提醒';

  @override
  String get plansFeatThumb => '云端小票缩略图';

  @override
  String get plansFooter3Tier =>
      '免费版满足日常记账，Pro 与 Ultra 解锁更大云端容量和 Gemini 3.5 Flash Lite AI —— 无需绑定银行卡。';

  @override
  String syncQuotaLabel(int used, int max) {
    return '免费版云同步额度：$used / $max 条';
  }

  @override
  String syncQuotaExceeded(int used, int max) {
    return '免费版最多同步 $max 条账单（当前 $used/$max），升级 Pro 即可无限同步。';
  }

  @override
  String get syncFreeHint => '免费版支持最多 50 条云端同步账单（缩略图同步为 Pro+ 权益）。';

  @override
  String get exportPdfProOnly => 'PDF 报表需升级 Pro 或 Ultra，CSV 导出已对所有用户免费开放！';

  @override
  String get exportPdfLockedShort => 'PDF 需 Pro/Ultra';

  @override
  String get goalsSectionTitle => '储蓄目标';

  @override
  String goalsQuotaCount(int used, int max) {
    return '$used/$max';
  }

  @override
  String get goalsLimitReachedTitle => '储蓄目标数量已达上限';

  @override
  String goalsLimitReachedBody(String tier, int max) {
    return '当前$tier最多可创建 $max 个储蓄目标。升级 Pro（5 个）或 Ultra（无限）可创建更多。';
  }

  @override
  String get goalsUpgradeBtn => '查看方案';

  @override
  String get aiTitle => 'SpendWise AI';

  @override
  String get aiSubtitle => '随时询问你的消费、预算或储蓄目标情况。';

  @override
  String get aiHomeCardTitle => 'AI 财务顾问';

  @override
  String get aiHomeCardSubtitle => '提问本月消费、预算剩余或省钱建议';

  @override
  String get aiProfileTileTitle => 'AI 财务顾问';

  @override
  String aiProfileTileSubtitle(String chat, String scan) {
    return '问答 $chat · 识图 $scan';
  }

  @override
  String get aiInputHint => '问问你的消费或预算...';

  @override
  String get aiPromptSpend => '这个月一共花了多少？';

  @override
  String get aiPromptTop => '最大的支出分类是什么？';

  @override
  String get aiPromptBudget => '本月预算还剩多少？';

  @override
  String get aiPromptSave => '给我一个实用的省钱建议';

  @override
  String get aiBadgeGemini => 'Gemini 3.5 Flash Lite';

  @override
  String get aiBadgeOffline => '离线智能模式';

  @override
  String get aiQuotaExhaustedTitle => '本月 AI 额度已用完';

  @override
  String get aiQuotaExhaustedChat => '当前方案的本月 AI 问答次数已用完，升级可获得更多或无限次数。';

  @override
  String get aiQuotaExhaustedScan => '当前方案的本月 AI 小票识别次数已用完，升级可获得更多或无限次数。';

  @override
  String get aiByokTooltip => 'Gemini API Key 设置';

  @override
  String get aiByokTitle => 'Gemini API Key（选填）';

  @override
  String get aiByokDesc =>
      '填入你的 Google AI Studio 免费 Key 即可启用 Gemini 3.5 Flash Lite 问答与识图，仅保存在本机。留空将使用内置 Key 或离线智能模式。';

  @override
  String get aiByokLabel => 'API Key';

  @override
  String get aiByokHint => 'AQ... / AIza...';

  @override
  String get aiByokSaved => '已保存 Gemini API Key。';

  @override
  String get aiByokCleared => '已清除自定义 API Key。';

  @override
  String get aiReadAloud => '语音朗读回复';

  @override
  String get aiThinking => '正在分析你的账本...';

  @override
  String get aiScanBtn => 'AI 识别小票并自动填入';

  @override
  String get aiScanScanning => '正在识别小票...';

  @override
  String get aiScanConfirmTitle => '确认填入识别结果？';

  @override
  String get aiScanConfirmBody => '请核对 Gemini AI 识别的字段后再填入表单。';

  @override
  String get aiScanApply => '确认填入';

  @override
  String get aiScanFieldAmount => '金额';

  @override
  String get aiScanFieldCurrency => '货币';

  @override
  String get aiScanFieldDate => '日期';

  @override
  String get aiScanFieldNote => '商家 / 备注';

  @override
  String get aiScanFieldCategory => '分类';

  @override
  String get aiScanNoKey =>
      '尚未配置 Gemini API Key，请先在 SpendWise AI 设置中填入你的免费 Key。';

  @override
  String aiScanFailed(String reason) {
    return '未能自动识别该小票（$reason），你可以手动填写金额。';
  }

  @override
  String get aiScanApplied => '已填入识别结果，保存前请再次核对。';

  @override
  String get toolsSectionTitle => '学生效率工具';

  @override
  String get plansFeatRecurring => '周期账单与订阅';

  @override
  String get plansFeatAnomalyAi => 'Ultra AI 异常诊断';

  @override
  String get splitterTitle => '聚餐 AA 分账';

  @override
  String get splitterVenueLabel => '餐厅 / 聚餐备注（选填）';

  @override
  String get splitterVenueHint => '例如：Mamak 宵夜、Kafe UPM';

  @override
  String get splitterModeEqual => '均分';

  @override
  String get splitterModeCustom => '按人自定义';

  @override
  String get splitterSc10 => '服务费 10%';

  @override
  String get splitterSst6 => 'SST 6%';

  @override
  String splitterTotalBillLabel(String code) {
    return '账单小计（$code）';
  }

  @override
  String splitterPeopleCount(int count) {
    return '人数：$count';
  }

  @override
  String get splitterAddPerson => '添加成员';

  @override
  String get splitterMeDefault => '我';

  @override
  String splitterFriendDefault(int index) {
    return '朋友 $index';
  }

  @override
  String get splitterSubtotal => '小计';

  @override
  String get splitterGrandTotal => '总计';

  @override
  String get splitterBreakdownTitle => '每人应付明细';

  @override
  String get splitterSelectMyShare => '点击选择你自己的那一份';

  @override
  String get splitterCopy => '复制';

  @override
  String get splitterShare => '分享';

  @override
  String get splitterLogMyShare => '记入我的账单';

  @override
  String get splitterCopied => '已复制 AA 分账明细。';

  @override
  String get splitterNotePrefix => 'AA分账';

  @override
  String get splitterZeroWarning => '请先输入大于 0 的账单金额。';

  @override
  String get recurringTitle => '周期账单与订阅';

  @override
  String get recurringShortTitle => '周期账单';

  @override
  String get recurringNewBtn => '添加规则';

  @override
  String get recurringEditTitle => '编辑周期账单';

  @override
  String get recurringNewTitle => '新建周期账单';

  @override
  String get recurringTitleLabel => '名称';

  @override
  String get recurringTitleHint => '例如：宿舍网费、Spotify、手机话费';

  @override
  String get recurringTitleEmpty => '请输入名称。';

  @override
  String get recurringFreqLabel => '周期';

  @override
  String get recurringWeekly => '每周';

  @override
  String get recurringMonthly => '每月';

  @override
  String recurringDueDateLabel(String date) {
    return '下次到期：$date';
  }

  @override
  String get recurringEmptyTitle => '暂无周期账单';

  @override
  String get recurringEmptySubtitle => '管理房租、话费或视频订阅，到期一键记账并顺延下期。';

  @override
  String get recurringDueToday => '今天到期';

  @override
  String recurringOverdue(int days) {
    return '逾期 $days 天';
  }

  @override
  String recurringDueIn(int days) {
    return '$days 天后到期';
  }

  @override
  String get recurringPaused => '已暂停';

  @override
  String get recurringMarkPaid => '一键记账';

  @override
  String recurringPaidMsg(String title, String amount) {
    return '已记录“$title”（$amount），并顺延至下个周期。';
  }

  @override
  String get recurringDeleteTitle => '删除周期账单？';

  @override
  String recurringDeleteBody(String title) {
    return '确定删除“$title”吗？';
  }

  @override
  String get recurringLimitTitle => '周期账单数量已达上限';

  @override
  String recurringLimitBody(int max) {
    return '免费版最多可创建 $max 条周期账单，升级 Pro 或 Ultra 可无限添加。';
  }

  @override
  String recurringBannerTitle(int count) {
    return '7 天内有 $count 笔账单待付';
  }

  @override
  String get recurringQuickPay => '去记账';

  @override
  String get healthTitle => '财务健康与预测';

  @override
  String get healthCardTitle => '健康分与月末预测';

  @override
  String healthGradeLabel(String grade) {
    return '评级 $grade';
  }

  @override
  String get healthForecastTitle => '月末支出预测';

  @override
  String get healthSpentSoFar => '当前已花';

  @override
  String get healthDailyBurn => '日均消耗';

  @override
  String get healthProjectedEnd => '预计月末';

  @override
  String healthDaysLeft(int days) {
    return '剩余 $days 天';
  }

  @override
  String get healthPaceOk => '节奏良好';

  @override
  String get healthPaceOver => '节奏偏快';

  @override
  String get healthBreakdownTitle => '四维评分拆解';

  @override
  String get healthFactorSavings => '结余能力';

  @override
  String get healthFactorBudget => '预算纪律';

  @override
  String get healthFactorPace => '支出节奏';

  @override
  String get healthFactorConsistency => '记账习惯';

  @override
  String get healthAnomaliesTitle => '消费异常信号';

  @override
  String get healthNoAnomalies => '本月暂未发现明显异常支出波动。';

  @override
  String get healthUltraTitle => 'Ultra AI 深度异常诊断';

  @override
  String get healthUltraDesc => '由 Gemini 3.5 Flash Lite 结合异常波动为你生成定制化改善建议。';

  @override
  String get healthUltraBtn => '开始 AI 诊断';

  @override
  String get healthUltraRunning => '正在诊断...';

  @override
  String get healthUltraLocked =>
      '深度 AI 异常诊断为 SpendWise Ultra 专属权益（RM 9.90/月）。';

  @override
  String get syncNever => '尚未同步';

  @override
  String get syncUpToDate => '已是最新状态。';

  @override
  String syncChangedCount(int count) {
    return '已同步 $count 项更改。';
  }

  @override
  String get syncTimeout => '同步超时。数据已安全保存在本机，请检查网络后重试。';

  @override
  String get syncOffline => '当前离线：更改已保存在本机，联网后将自动同步。';

  @override
  String get syncFailed => '云端同步失败，请稍后重试。';

  @override
  String syncFreeQuotaReached(int used, int max) {
    return '免费版云同步最多支持 $max 条有效账单（当前 $used/$max），升级 Pro 可无限同步。';
  }

  @override
  String receiptAttachedMsg(String size) {
    return '已附加小票$size';
  }

  @override
  String get receiptAttachFailed => '无法附加小票图片。';

  @override
  String get receiptCamPermDenied => '相机权限已被永久拒绝。';

  @override
  String exportFailedMsg(String kind, String error) {
    return '$kind 导出失败：$error';
  }

  @override
  String get authErrInvalidCredential => '邮箱或密码不正确，请检查后重试。';

  @override
  String get authErrUserNotFound => '未找到该邮箱对应的账户。';

  @override
  String get authErrWrongPassword => '密码不正确，请重试。';

  @override
  String get authErrEmailInUse => '该邮箱已注册，请直接登录。';

  @override
  String get authErrWeakPassword => '密码过于简单，至少需要 6 位字符。';

  @override
  String get authErrTooManyRequests => '尝试次数过多，请稍候再试。';

  @override
  String get authErrNetwork => '网络异常，请检查网络连接。';

  @override
  String get hubAiShort => 'AI 顾问';

  @override
  String get hubHealthShort => '健康评分';

  @override
  String get hubSplitShort => 'AA 分账';

  @override
  String get hubBillsShort => '周期账单';

  @override
  String get settingsTitle => '设置中心';

  @override
  String get settingsCatAccount => '账号与安全';

  @override
  String get settingsCatAppearance => '外观与地区';

  @override
  String get settingsCatSync => '账本与云同步';

  @override
  String get settingsCatAiReports => 'AI 与报表导出';

  @override
  String get settingsCatDataAbout => '数据管理与关于';

  @override
  String get settingsAutoSyncGroupTitle => '自动同步群组账单份额';

  @override
  String get settingsAutoSyncGroupSubtitle =>
      '开启后，拉取已加入家庭/群组的新分账时自动把你的份额写入个人账本';

  @override
  String get settingsAiByokTitle => '个人 Gemini API Key';

  @override
  String get settingsAiByokConfigured => '已在本机保存自定义密钥';

  @override
  String get settingsAiByokNotSet => '使用默认内置或离线智能模式';

  @override
  String get settingsAboutTitle => '关于 SpendWise';

  @override
  String get settingsAboutDesc =>
      '基于 Flutter、SQLite、Firebase Auth 与 Cloud Firestore 构建的离线优先学生财务助手（UPM SSW3401 第 2 组）。';

  @override
  String get profileToolsSection => '智能工具箱';

  @override
  String get profileSettingsSubtitle => '账号安全、外观语言、云同步与报表导出';

  @override
  String get profileFamilyPlaceholderTitle => '家庭与群组';

  @override
  String dashHealthPill(int score) {
    return '健康分 $score/100';
  }

  @override
  String get dashQuickSplit => 'AA分账';

  @override
  String get groupsTitle => '家庭与群组';

  @override
  String get groupsCreateBtn => '创建群组';

  @override
  String get groupsJoinCodeBtn => '邀请码加入';

  @override
  String get groupsEmptyTitle => '暂未加入任何群组';

  @override
  String get groupsEmptySubtitle => '创建家庭/合租群组，或输入 6 位邀请码加入，一键同步 AA 分账份额到个人账本。';

  @override
  String groupsPendingInvites(int count) {
    return '待处理邀请（$count）';
  }

  @override
  String groupsInviteFrom(String name) {
    return '来自 $name 的邀请';
  }

  @override
  String get groupsAccept => '同意加入';

  @override
  String get groupsDecline => '拒绝';

  @override
  String get groupsTypeFamily => '家庭组';

  @override
  String get groupsTypeRoommates => '合租室友';

  @override
  String get groupsTypeFriends => '饭搭子好友';

  @override
  String get groupsNameLabel => '群组名称';

  @override
  String get groupsNameHint => '例如：302 室友合租 / 我的一家人';

  @override
  String groupsMemberCount(int count) {
    return '$count 位成员';
  }

  @override
  String groupsUnsyncedBadge(int count) {
    return '$count 笔待同步';
  }

  @override
  String get groupsCodeLabel => '邀请码';

  @override
  String get groupsCodeHint => '6 位字母数字码';

  @override
  String get groupsCodeCopied => '已复制邀请码';

  @override
  String get groupsCodeRegenerated => '已生成新邀请码';

  @override
  String get groupsCodeLookup => '查询群组';

  @override
  String get groupsCodeNotFound => '未找到该邀请码对应的群组。';

  @override
  String groupsConfirmJoin(String name) {
    return '确认加入“$name”？';
  }

  @override
  String groupsOwnerLabel(String name) {
    return '群主：$name';
  }

  @override
  String get groupsJoinBtn => '确认加入';

  @override
  String get groupsInviteFriend => '邀请好友';

  @override
  String get groupsFriendEmailLabel => '好友注册邮箱';

  @override
  String get groupsFriendEmailHint => 'friend@student.upm.edu.my';

  @override
  String get groupsFriendNotFound => '未找到该邮箱对应的 SpendWise 账号。';

  @override
  String groupsFriendFound(String name) {
    return '已找到：$name';
  }

  @override
  String get groupsSendInvite => '发送邀请';

  @override
  String get groupsInviteSent => '邀请已发送，等待对方同意加入。';

  @override
  String get groupsLeave => '退出群组';

  @override
  String groupsLeaveConfirm(String name) {
    return '确定退出“$name”吗？已同步到你个人账本的记录会被安全保留。';
  }

  @override
  String groupsSyncBannerTitle(int count) {
    return '有 $count 笔账单份额待同步';
  }

  @override
  String get groupsSyncAllBtn => '一键同步';

  @override
  String groupsSyncedResult(int count) {
    return '已将 $count 笔份额同步到你的个人账本。';
  }

  @override
  String get groupsAlreadySynced => '已同步';

  @override
  String get groupsSettlementTitle => '结清建议';

  @override
  String get groupsTotalSpend => '群组总支出';

  @override
  String get groupsAllSettled => '账单已全部结清！';

  @override
  String groupsOwes(String from, String to) {
    return '$from 应付 $to';
  }

  @override
  String get groupsSharedExpensesTitle => '共享账单流水';

  @override
  String get groupsNoExpenses => '暂无共享账单，点击右下角 + 新增或从 AA 分账直接发送。';

  @override
  String groupsPaidBy(String name) {
    return '付款人：$name';
  }

  @override
  String groupsMyShare(String amount) {
    return '我的份额：$amount';
  }

  @override
  String get groupsSettled => '已结清';

  @override
  String get groupsMarkSettled => '标记结清';

  @override
  String get groupsAddExpense => '新增共享账单';

  @override
  String get groupsExpenseTitleLabel => '账单标题';

  @override
  String get groupsExpenseAmountLabel => '总金额';

  @override
  String get groupsSplitAmong => '均摊参与成员';

  @override
  String groupsLimitReached(int limit) {
    return '当前套餐最多支持 $limit 个群组，升级 Pro/Ultra 可添加更多。';
  }

  @override
  String groupsMemberLimitReached(int limit) {
    return '当前套餐每个群组最多支持 $limit 名成员。';
  }

  @override
  String get groupsAlreadyMember => '该好友已经在群组中了。';

  @override
  String get splitterLinkGroupTitle => '关联家庭 / 群组（可选）';

  @override
  String get splitterNoGroup => '独立计算';

  @override
  String get splitterSendToGroupBtn => '发布给群组同步';

  @override
  String splitterSentToGroupMsg(String name) {
    return '已发布到“$name”！成员可一键同步各自份额。';
  }

  @override
  String get groupsRegenCode => '重置';

  @override
  String get commonCopy => '复制';

  @override
  String get groupsPublishFailed => '发布到群组失败，请检查网络或 Firestore 安全规则。';

  @override
  String get groupsShareCode => '分享';

  @override
  String groupsShareInviteText(String name, String code) {
    return '来加入我的 SpendWise 群组“$name”吧！邀请码：$code';
  }

  @override
  String get groupsEditGroup => '编辑群组与预算';

  @override
  String get groupsMonthlyBudgetLabel => '群组共同月预算（可选）';

  @override
  String get groupsMonthlyBudgetHint => '例如：800';

  @override
  String get groupsMonthlyBudgetTitle => '群组本月预算';

  @override
  String get groupsMemberBreakdownTitle => '成员垫付占比';

  @override
  String get groupsRemoveMemberTitle => '移除成员？';

  @override
  String groupsRemoveMemberConfirm(String name) {
    return '确定将“$name”移出该群组吗？';
  }

  @override
  String get groupsSettleNow => '一键结清';

  @override
  String groupsSettleConfirm(String from, String to, String amount) {
    return '记录结清：$from 已向 $to 转账 $amount？';
  }

  @override
  String groupsSettlementRecord(String from, String to) {
    return '结清记录：$from → $to';
  }

  @override
  String get groupsReminderCopied => '已复制催款提醒';

  @override
  String groupsReminderText(
    String from,
    String group,
    String amount,
    String to,
  ) {
    return 'Hi $from，提醒一下 SpendWise 群组“$group”的账单：请转账 $amount 给 $to。';
  }

  @override
  String get groupsDeleteExpenseTitle => '删除共享账单？';

  @override
  String groupsDeleteExpenseConfirm(String title) {
    return '确定从群组中删除“$title”吗？';
  }

  @override
  String get groupsEditExpense => '编辑共享账单';

  @override
  String get profileEditTitle => '编辑个人资料';

  @override
  String get profileBasicInfoSection => '基础信息';

  @override
  String get profileBioLabel => '个人简介 / 标签（选填）';

  @override
  String get profileBioHint => '例如：UPM 计算机 · 省钱买新电脑';

  @override
  String get profileChangeAvatar => '更换头像';

  @override
  String get profileAvatarCamera => '拍照上传';

  @override
  String get profileAvatarGallery => '从相册选择';

  @override
  String get profileAvatarPresets => '精选预设头像';

  @override
  String get profileAvatarReset => '恢复首字母头像';

  @override
  String get profileAvatarTooLarge => '图片处理失败，请换一张照片试试。';

  @override
  String get profileSavedMsg => '个人资料已更新。';

  @override
  String get profileLedgerToolsSection => '账本工具';

  @override
  String get profileExportReports => '导出月度报表';

  @override
  String profileExportReportsSub(String month) {
    return '$month PDF / CSV 账单导出';
  }

  @override
  String get dashExpandCharts => '展开图表';

  @override
  String get dashCollapseCharts => '收起图表';

  @override
  String get historyFiltersTitle => '筛选账单';

  @override
  String get historyTimeScope => '时间范围';

  @override
  String get budgetsRemainingAvail => '本月剩余可用';

  @override
  String get commonUnlimited => '无限制';

  @override
  String plansPerMonthShort(int count) {
    return '$count次/月';
  }

  @override
  String get quotaUnlimitedCalls => '不限次';

  @override
  String quotaLeftShort(int remaining, int limit) {
    return '剩 $remaining/$limit 次';
  }

  @override
  String get aiProfileUnlimitedSub => 'AI 对话与小票识图均不限次数';

  @override
  String aiProfileRemainingSub(
    int chatLeft,
    int chatMax,
    int scanLeft,
    int scanMax,
  ) {
    return '本月剩余：对话 $chatLeft/$chatMax 次 · 识图 $scanLeft/$scanMax 次';
  }

  @override
  String settingsAiUnlimitedSub(String entries) {
    return 'AI 不限次 · 本月 $entries';
  }

  @override
  String settingsAiRemainingSub(int chatLeft, int scanLeft, String entries) {
    return 'AI 剩 $chatLeft 次对话 / $scanLeft 次识图 · 本月 $entries';
  }

  @override
  String recurringCountTotal(int count) {
    return '共 $count 条';
  }

  @override
  String recurringCountLimit(int used, int max) {
    return '$used/$max 条';
  }

  @override
  String goalsCountTotal(int count) {
    return '共 $count 个';
  }

  @override
  String goalsCountLimit(int used, int max) {
    return '$used/$max 个';
  }

  @override
  String get plansBadgeRecommended => '推荐';

  @override
  String get plansBadgeAllIn => '全能';

  @override
  String plansRecordsCount(int count) {
    return '$count 条';
  }

  @override
  String get plansUnlimitedRecords => '不限条数';

  @override
  String plansGoalsCount(int count) {
    return '$count 个';
  }

  @override
  String get plansUnlimitedGoals => '不限个';

  @override
  String plansRulesCount(int count) {
    return '$count 条';
  }

  @override
  String get plansUnlimitedRules => '不限条';

  @override
  String aiChatQuotaChip(String label) {
    return '对话：$label';
  }

  @override
  String aiScanQuotaChip(String label) {
    return '识图：$label';
  }

  @override
  String get aiOfflineTapHint => '离线模式 · 点此配置 Key';

  @override
  String get aiCopyReply => '复制回复';

  @override
  String get aiReplyCopied => '已复制 AI 回复。';

  @override
  String get authResetPasswordFailed => '无法发送重置邮件，请检查邮箱地址与网络连接后重试。';

  @override
  String goalsDeletedMsg(String title) {
    return '已删除储蓄目标“$title”。';
  }

  @override
  String get profileNameUpdateFailed => '昵称更新失败，请稍后重试。';

  @override
  String get dashAiQuickTitle => 'AI 一键速记';

  @override
  String get dashAiQuickHint => '试试：“午餐椰浆饭 12.5”';

  @override
  String get dashAiQuickBtn => '速记';

  @override
  String get dashAiSnapReceipt => 'AI 拍小票入账';

  @override
  String get dashAiAskAdvisor => '问 AI 顾问';

  @override
  String get addModeAiQuick => '✨ AI 速记';

  @override
  String get addModeManual => '手动记账';

  @override
  String get addAiInputTitle => '一句话 AI 速记';

  @override
  String get addAiInputSubtitle => '输入收支描述，自动识别金额、币种、分类与日期。';

  @override
  String get addAiInputHint => '例如：昨晚 Mamak 椰浆饭 14.5';

  @override
  String get addAiParseBtn => '解析';

  @override
  String get addAiSample1 => '午餐椰浆饭 12.5';

  @override
  String get addAiSample2 => 'Grab 去学院 18';

  @override
  String get addAiSample3 => '收到生活费 1000';

  @override
  String get addAiEmptyPrompt => '请先输入一句话收支描述。';

  @override
  String get addAiNoAmountFound => '未能识别到有效金额，请加上数字（如 12.50）。';

  @override
  String get addAiReceiptTitle => 'AI 拍小票自动识图';

  @override
  String get addAiReceiptSubtitle => '拍照或选图后立即自动识别，生成确认卡一键入账。';

  @override
  String get addAiSnapAutoLog => '拍照识图';

  @override
  String get addAiTweakBtn => '微调';

  @override
  String get addAiConfirmSaveBtn => '确认入账';

  @override
  String get aiScanning => 'AI 正在识别小票...';

  @override
  String get addReceiptProcessing => '正在处理小票图片...';

  @override
  String aiChatQuickLogBtn(String amount) {
    return '一键入账 · $amount';
  }

  @override
  String get aiChatLoggedDone => '已记入账本';

  @override
  String planHealthForecast(String amount) {
    return '预计月末总支出：$amount';
  }

  @override
  String planRecurringActiveSub(int count) {
    return '共 $count 条周期规则';
  }

  @override
  String planRecurringDueSub(int active, int due) {
    return '$active 条启用 · $due 笔待付';
  }

  @override
  String groupPendingBadge(int count) {
    return '$count 条待处理邀请或账单';
  }

  @override
  String groupJoinedCount(int count) {
    return '已加入 $count 个组';
  }

  @override
  String get groupEmptyShort => '与朋友或家人共享同步账单';
}
