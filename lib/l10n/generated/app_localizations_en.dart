// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'SpendWise';

  @override
  String get appTagline => 'Smart money habits for students';

  @override
  String get appFooterVersion =>
      'SpendWise v3.0.5 · Offline-First Personal Finance';

  @override
  String get navHome => 'Home';

  @override
  String get navHistory => 'History';

  @override
  String get navAdd => 'Add';

  @override
  String get navBudgets => 'Plan';

  @override
  String get navProfile => 'Profile';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonClose => 'Close';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonGotIt => 'Got it';

  @override
  String get commonView => 'View';

  @override
  String get commonSettings => 'Settings';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonManage => 'Manage';

  @override
  String get commonSeeAll => 'See All';

  @override
  String get commonAddPlus => '+ Add';

  @override
  String get commonNone => 'None';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonLoading => 'Please wait';

  @override
  String get commonSaving => 'Saving...';

  @override
  String get commonInProgress => 'In progress';

  @override
  String get commonLightMode => 'Switch to light mode';

  @override
  String get commonDarkMode => 'Switch to dark mode';

  @override
  String get commonPreviousMonth => 'Previous month';

  @override
  String get commonNextMonth => 'Next month';

  @override
  String get commonGenericError => 'Something went wrong. Please try again.';

  @override
  String get commonProBadge => 'PRO';

  @override
  String get commonFreeBadge => 'FREE';

  @override
  String get commonDemo => 'Demo';

  @override
  String get commonOnline => 'Online';

  @override
  String get commonOffline => 'Offline';

  @override
  String get commonExpense => 'Expense';

  @override
  String get commonExpenses => 'Expenses';

  @override
  String get commonIncome => 'Income';

  @override
  String get commonAll => 'All';

  @override
  String get commonToday => 'Today';

  @override
  String get commonYesterday => 'Yesterday';

  @override
  String get commonOther => 'Other';

  @override
  String commonEntriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String commonTransactionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return '$_temp0';
  }

  @override
  String get statusOnTrack => 'On Track';

  @override
  String get statusNearLimit => 'Near Limit';

  @override
  String get statusOverBudget => 'Over Budget';

  @override
  String get catFood => 'Food';

  @override
  String get catTransport => 'Transport';

  @override
  String get catStudy => 'Study';

  @override
  String get catBills => 'Bills';

  @override
  String get catShopping => 'Shopping';

  @override
  String get catAllowance => 'Allowance';

  @override
  String get catOther => 'Other';

  @override
  String get authCloudReady => 'Cloud account ready';

  @override
  String get authLocalPreviewBadge => 'Local Offline Preview';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authRegister => 'Register';

  @override
  String get authCreateAccount => 'Create Account';

  @override
  String get authFullName => 'Full name';

  @override
  String get authEmail => 'Email';

  @override
  String get authEmailHint => 'name@student.upm.edu.my';

  @override
  String get authPassword => 'Password';

  @override
  String get authPasswordHelper => 'At least 6 characters';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authForgotPassword => 'Forgot Password?';

  @override
  String get authContinueLocalPreview => 'Continue in Local Preview';

  @override
  String get authPrivacyNote =>
      'Only your name, email, and records you enter are stored. No bank login required.';

  @override
  String get authDismissError => 'Dismiss error';

  @override
  String get authResetPasswordTitle => 'Reset password';

  @override
  String get authResetPasswordCloudMsg =>
      'Enter your account email and we will send you a reset link.';

  @override
  String get authResetPasswordLocalMsg =>
      'You are in Local Preview, so no real email will be sent.';

  @override
  String get authAccountEmailLabel => 'Account email';

  @override
  String get authSendLink => 'Send Link';

  @override
  String authResetSentCloud(String email) {
    return 'If $email is registered, a reset link is on its way. Check your Spam/Junk folder if it does not arrive.';
  }

  @override
  String get authResetSentLocal => 'Local Preview: no real email was sent.';

  @override
  String get authErrNameEmpty => 'Please enter your name.';

  @override
  String get authErrNameShort => 'Name must have at least 2 characters.';

  @override
  String get authErrEmailEmpty => 'Please enter your email.';

  @override
  String get authErrEmailInvalid => 'Please enter a valid email address.';

  @override
  String get authErrPasswordEmpty => 'Please enter your password.';

  @override
  String get authErrPasswordCreate => 'Please create a password.';

  @override
  String get authErrPasswordShort => 'Use at least 6 characters.';

  @override
  String get heroNetBalance => 'Net Balance';

  @override
  String get heroMonthlyBudgetUsed => 'Monthly budget used';

  @override
  String get heroReadSummary => 'Read summary aloud';

  @override
  String get heroStopReading => 'Stop reading';

  @override
  String get heroExceedsIncome => 'Spending exceeds income';

  @override
  String heroVoiceUnavailable(String script) {
    return 'Voice unavailable (check media volume or Android TTS settings) — $script';
  }

  @override
  String get dashQuickExpense => 'Expense';

  @override
  String get dashQuickReceipt => 'Receipt';

  @override
  String get dashQuickBudget => 'Budget';

  @override
  String get dashQuickExport => 'Export';

  @override
  String get dashBudgetExceeded => 'Budget limit exceeded';

  @override
  String get dashBudgetApproaching => 'Approaching budget limit';

  @override
  String dashFreeAlertReached(int count) {
    return '$count budget threshold reached — upgrade to Pro for instant 80%/100% alerts.';
  }

  @override
  String get dashFreeAlertPromo =>
      'Enable SpendWise Pro for instant 80%/100% budget alerts & cloud sync.';

  @override
  String get dashDailyAvg => 'Daily Avg';

  @override
  String get dashSavingsRate => 'Savings Rate';

  @override
  String get dashTopCategory => 'Top Category';

  @override
  String get dashAnalyticsTitle => 'Spending Analytics';

  @override
  String get dashTabCategories => 'Categories';

  @override
  String get dashTabSixMonth => '6-Month';

  @override
  String dashNoDataInMonth(String type, String month) {
    return 'No $type data in $month';
  }

  @override
  String dashAddDataHint(String type) {
    return 'Add a $type record to view your category breakdown.';
  }

  @override
  String get dashAddRecord => 'Add Record';

  @override
  String dashTotalType(String type) {
    return 'Total $type';
  }

  @override
  String get dashBarHint =>
      'Tap any bar once transactions are logged to inspect monthly totals.';

  @override
  String get dashRecentTransactions => 'Recent Transactions';

  @override
  String dashNoRecordsInMonth(String month) {
    return 'No records in $month';
  }

  @override
  String get dashNoRecordsSubtitle =>
      'Log your first expense or allowance to see charts and monthly insights come alive.';

  @override
  String get dashAddFirstTx => 'Add First Transaction';

  @override
  String get dashTrySampleData => 'Try Sample Student Data';

  @override
  String get dashSampleLoaded => 'Loaded sample Malaysian student records.';

  @override
  String dashDeletedTx(String amount) {
    return 'Deleted $amount';
  }

  @override
  String dashUndoFailed(String error) {
    return 'Could not undo delete: $error';
  }

  @override
  String dashDeleteFailed(String error) {
    return 'Could not delete record: $error';
  }

  @override
  String get historyTitle => 'History';

  @override
  String get historySearchHint => 'Search notes, categories, or amounts...';

  @override
  String get historyClearSearch => 'Clear search';

  @override
  String get historyAllMonths => 'All Months';

  @override
  String get historyWithReceipt => 'With Receipt';

  @override
  String get historyCategory => 'Category';

  @override
  String get historyFilterByCategory => 'Filter by Category';

  @override
  String get historyAllCategories => 'All Categories';

  @override
  String get historyEmptyTitle => 'No transactions yet';

  @override
  String get historyEmptySubtitle =>
      'Start logging your daily campus meals, transport, or allowance to build your history.';

  @override
  String get historyRecordTx => 'Record Transaction';

  @override
  String get historyNoMatchTitle => 'No matching entries';

  @override
  String get historyNoMatchSubtitle =>
      'Try clearing search text or switching to All Months to see more records.';

  @override
  String get historyClearFilters => 'Clear Filters';

  @override
  String get historyReceiptTag => 'Receipt';

  @override
  String get addTitle => 'Quick Add';

  @override
  String get addEditTitle => 'Edit Transaction';

  @override
  String get addIncomeAmount => 'Income Amount';

  @override
  String get addExpenseAmount => 'Expense Amount';

  @override
  String get addAmountHintEmpty => 'Enter an amount.';

  @override
  String get addAmountHintPositive => 'Amount must be greater than 0.';

  @override
  String get addAmountHintMax => 'Amount is unrealistically large.';

  @override
  String get addCategoryLabel => 'Category';

  @override
  String get addLoadingCategories => 'Loading categories...';

  @override
  String get addDateLabel => 'Date';

  @override
  String get addNoteLabel => 'Note (optional)';

  @override
  String get addNoteHint => 'e.g. Nasi lemak, MRT reload, lab printing';

  @override
  String get addReceiptTitle => 'Receipt Photo (Optional)';

  @override
  String get addReceiptHint =>
      'Attach a compressed receipt photo for self-checks or club claims. Stored privately on your device.';

  @override
  String get addReceiptCamera => 'Camera';

  @override
  String get addReceiptGallery => 'Gallery';

  @override
  String get addReceiptAttached => 'Receipt attached';

  @override
  String addReceiptAttachedWithSize(String size) {
    return 'Receipt attached ($size)';
  }

  @override
  String addReceiptStoredPrivately(String size) {
    return '$size · Stored privately';
  }

  @override
  String get addReceiptTapPreview => 'Tap preview to inspect full receipt';

  @override
  String get addReceiptPreviewTooltip => 'Preview receipt';

  @override
  String get addReceiptRemoveTooltip => 'Remove receipt';

  @override
  String get addSaveExpense => 'Save Expense';

  @override
  String get addSaveIncome => 'Save Income';

  @override
  String get addUpdateTx => 'Update Transaction';

  @override
  String addSavedMsg(String type, String amount) {
    return '$type $amount saved.';
  }

  @override
  String get addSelectCurrency => 'Select Currency';

  @override
  String get addBaseCurrencyBadge => 'Base';

  @override
  String addFxRateInfo(String from, String rate, String to) {
    return '1 $from ≈ $rate $to';
  }

  @override
  String addFxConverted(String amount) {
    return 'Converted: $amount';
  }

  @override
  String get addFxEditRate => 'Edit Rate';

  @override
  String get addFxRefresh => 'Refresh';

  @override
  String get addFxRatesUpdated => 'Exchange rates updated.';

  @override
  String get addFxRatesFallback => 'Offline — using built-in reference rates.';

  @override
  String get addFxCustomRateTitle => 'Custom Exchange Rate';

  @override
  String addFxCustomRateLabel(String from, String to) {
    return '1 $from equals ($to)';
  }

  @override
  String get addFxCustomRateHint => 'Leave blank to use default rate.';

  @override
  String get addFxRateInvalid => 'Enter a valid positive rate.';

  @override
  String get addFxResetRate => 'Use Auto';

  @override
  String get addFxLiveLabel => 'Live rate';

  @override
  String get addFxReferenceLabel => 'Reference rate';

  @override
  String get addFxManualLabel => 'Manual rate';

  @override
  String get detailNoteEmpty => 'No note added';

  @override
  String get detailOriginalAmount => 'Original Amount';

  @override
  String get detailReceiptAttached => 'Receipt Attached';

  @override
  String get detailCloudThumb => 'Compact cloud thumbnail';

  @override
  String get budgetsTitle => 'Plan';

  @override
  String get budgetsCategoriesBtn => 'Categories';

  @override
  String get budgetsOverallTitle => 'Overall Monthly Budget';

  @override
  String budgetsSpentSoFar(String amount) {
    return 'Spent so far: $amount';
  }

  @override
  String get budgetsSetOverallBtn => 'Set Overall Monthly Budget';

  @override
  String get budgetsSpent => 'Spent';

  @override
  String get budgetsRemaining => 'Remaining';

  @override
  String get budgetsOverBy => 'Over by';

  @override
  String budgetsLimitLabel(String amount) {
    return 'Limit: $amount';
  }

  @override
  String budgetsLeft(String amount) {
    return '$amount left';
  }

  @override
  String budgetsOverByValue(String amount) {
    return 'Over by $amount';
  }

  @override
  String get budgetsCategorySection => 'Category Budgets';

  @override
  String get budgetsNoCatTitle => 'No category limits yet';

  @override
  String get budgetsNoCatSubtitle =>
      'Set limits on categories like Food or Shopping to track your allowance comfortably.';

  @override
  String get budgetsAddCatBtn => 'Add Category Budget';

  @override
  String get budgetsSetDialogTitle => 'Set Monthly Budget';

  @override
  String get budgetsEditDialogTitle => 'Edit Budget';

  @override
  String budgetsMonthPrefix(String month) {
    return 'Month: $month';
  }

  @override
  String get budgetsScopeLabel => 'Budget Scope';

  @override
  String budgetsExistingLimit(String amount) {
    return 'Existing limit: $amount — saving will update it.';
  }

  @override
  String budgetsMonthlyLimitLabel(String code) {
    return 'Monthly Limit ($code)';
  }

  @override
  String get budgetsSaveBtn => 'Save Budget';

  @override
  String get budgetsSavedMsg => 'Budget saved.';

  @override
  String get budgetsRemoveTitle => 'Remove budget?';

  @override
  String budgetsRemoveBody(String label) {
    return 'Remove the $label limit for this month?';
  }

  @override
  String budgetsRemovedMsg(String label) {
    return '$label removed.';
  }

  @override
  String get alertDialogTitle => 'Budget alert';

  @override
  String alertDialogLine(
    String status,
    int percent,
    String spent,
    String limit,
  ) {
    return '$status · $percent% used\n$spent of $limit';
  }

  @override
  String get goalsSection => 'Savings Goals (Pro)';

  @override
  String get goalsNewAction => '+ New Goal';

  @override
  String get goalsNoGoalsTitle => 'No savings goals yet';

  @override
  String get goalsNoGoalsSubtitle =>
      'Plan ahead for semester fees, textbooks, or a new laptop with progress milestones.';

  @override
  String get goalsCreateBtn => 'Create Savings Goal';

  @override
  String get goalsUnlockTitle => 'Unlock Savings Goals';

  @override
  String get goalsUnlockSubtitle => 'Part of SpendWise Pro Pack (RM 5.90/mo)';

  @override
  String get goalsUnlockBody =>
      'Track semester fees, textbooks, or trip milestones alongside instant 80%/100% budget alerts and cloud backup.';

  @override
  String get goalsExplorePro => 'Explore SpendWise Pro';

  @override
  String get goalsNewTitle => 'New Savings Goal';

  @override
  String get goalsEditTitle => 'Edit Savings Goal';

  @override
  String get goalsTitleLabel => 'Goal title';

  @override
  String get goalsTitleHint => 'e.g. Semester Fees, New Laptop';

  @override
  String get goalsTitleEmpty => 'Please enter a goal title.';

  @override
  String goalsTargetLabel(String code) {
    return 'Target Amount ($code)';
  }

  @override
  String goalsCurrentSavedLabel(String code) {
    return 'Current Saved ($code)';
  }

  @override
  String goalsDeadlineLabel(String date) {
    return 'Deadline: $date';
  }

  @override
  String get goalsSaveBtn => 'Save Goal';

  @override
  String goalsSavedMsg(String title) {
    return 'Savings goal \"$title\" saved.';
  }

  @override
  String goalsTopUpTitle(String title) {
    return 'Top Up \"$title\"';
  }

  @override
  String goalsAddAmountLabel(String code) {
    return 'Add Amount ($code)';
  }

  @override
  String get goalsAddSavingsBtn => 'Add Savings';

  @override
  String goalsToppedUpMsg(String amount, String title) {
    return 'Added $amount to $title.';
  }

  @override
  String get goalsDeleteTitle => 'Delete savings goal?';

  @override
  String goalsDeleteBody(String title) {
    return 'Delete \"$title\" permanently from your goals?';
  }

  @override
  String get goalsReached => 'Reached';

  @override
  String goalsDueDate(String date) {
    return 'Due $date';
  }

  @override
  String get goalsSavedField => 'Saved';

  @override
  String get goalsTargetField => 'Target';

  @override
  String get goalsRemainingField => 'Remaining';

  @override
  String get goalsTopUpBtn => 'Top Up';

  @override
  String get catsTitle => 'Manage Categories';

  @override
  String get catsNewBtn => 'New Category';

  @override
  String get catsEditBtn => 'Edit Category';

  @override
  String catsDefaultHeader(int count) {
    return 'Default Categories ($count, protected)';
  }

  @override
  String get catsDefaultDesc =>
      'Built-in categories including Other stay protected for reliable cross-device sync and safe transaction reassignment.';

  @override
  String get catsDefaultBadge => 'Default';

  @override
  String catsCustomHeader(int count) {
    return 'Custom Categories ($count)';
  }

  @override
  String get catsEmptyTitle => 'No custom categories yet';

  @override
  String get catsEmptySubtitle =>
      'Create categories like Coffee, Printing, or Club Dues with your own icon and color.';

  @override
  String get catsCreateBtn => 'Create Category';

  @override
  String get catsNameLabel => 'Category name';

  @override
  String get catsNameHint => 'e.g. Coffee, Printing, Club Dues';

  @override
  String get catsPreviewDefault => 'Category Preview';

  @override
  String get catsNameEmpty => 'Please enter a category name.';

  @override
  String get catsNameDuplicate => 'A category with this name already exists.';

  @override
  String get catsChooseIcon => 'Choose Icon (16)';

  @override
  String get catsChooseColor => 'Choose Color (12)';

  @override
  String catsCreatedMsg(String name) {
    return 'Category \"$name\" created.';
  }

  @override
  String catsUpdatedMsg(String name) {
    return 'Category \"$name\" updated.';
  }

  @override
  String catsDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get catsDeleteBody =>
      'Linked transactions will move to Other and linked budgets will be removed.';

  @override
  String catsDeleteCountNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions are currently using this category.',
      one: '1 transaction is currently using this category.',
    );
    return '$_temp0';
  }

  @override
  String catsDeletedMsg(String name) {
    return 'Deleted \"$name\". Linked entries moved to Other.';
  }

  @override
  String get profileTitle => 'Profile & Sync';

  @override
  String get profileGuest => 'Guest';

  @override
  String get profileNotSignedIn => 'Not signed in';

  @override
  String get profileEditName => 'Edit display name';

  @override
  String get profileDisplayNameLabel => 'Display name';

  @override
  String get profileEmailVerified => 'Email verified';

  @override
  String get profileEmailUnverifiedCloud =>
      'Email not verified. Check your inbox after you request a link, then tap Refresh.';

  @override
  String get profileEmailUnverifiedLocal =>
      'Email not verified. Local Preview cannot send real emails.';

  @override
  String get profileRefresh => 'Refresh';

  @override
  String get profileVerifyEmail => 'Verify Email';

  @override
  String get profileCopyUid => 'Copy Account UID';

  @override
  String get profileUidCopied => 'UID copied to clipboard.';

  @override
  String get profileProTitle => 'SpendWise Pro';

  @override
  String get profileProActive => 'Active. Tap to view your benefits.';

  @override
  String get profileProPromo =>
      'Cloud backup, budget alerts, exports, and goals from RM 5.90/month.';

  @override
  String get profileSyncSection => 'Cloud Backup & Sync';

  @override
  String get profileBackendLabel => 'Backend';

  @override
  String get profileBackendFirestore => 'Cloud Firestore';

  @override
  String get profileBackendLocalDemo => 'Local Demo Sync';

  @override
  String get profileLastSynced => 'Last synced';

  @override
  String get profileSyncThumbsTitle =>
      'Sync Compact Receipt Thumbnails (<150 KB)';

  @override
  String get profileSyncThumbsSubtitle =>
      'Off by default. Uploads only small previews; full receipt photos never leave this device.';

  @override
  String get profileSyncHintPro =>
      'Cloud backup is a Pro feature. Your records stay on this device.';

  @override
  String get profileSyncHintOffline =>
      'You are offline. Changes are saved here and can sync later.';

  @override
  String get profileSyncNow => 'Sync Now';

  @override
  String get profileSyncing => 'Syncing...';

  @override
  String get profileExportSection => 'Monthly Report Export';

  @override
  String profileEntriesToExport(String entries) {
    return '$entries to export';
  }

  @override
  String get profileExportProOnly => 'PDF and CSV export is a Pro feature.';

  @override
  String get profileExportPdf => 'Export PDF';

  @override
  String get profileExportCsv => 'Export CSV';

  @override
  String profileExportMonthTitle(String month) {
    return 'Export $month';
  }

  @override
  String profileExportReady(String entries) {
    return '$entries ready for monthly summary export.';
  }

  @override
  String get profileExportPdfBtn => 'Export Monthly PDF';

  @override
  String get profileExportCsvBtn => 'Export Monthly CSV';

  @override
  String get profileExportCsvTip =>
      'Tip: Export CSV if your notes contain non-English characters.';

  @override
  String get profileExportLockedBanner =>
      'One-tap PDF & CSV report export is included in SpendWise Pro (RM 5.90/mo).';

  @override
  String get profilePrefsSection => 'Preferences & Tools';

  @override
  String get profileDarkMode => 'Dark Mode';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileLangSystem => 'Follow System';

  @override
  String get profileLangEn => 'English';

  @override
  String get profileLangZh => '简体中文';

  @override
  String get profileBaseCurrency => 'Base Currency';

  @override
  String get profileCurrencyNote =>
      'Switching changes display symbols and default entry currency. Existing record amounts are not converted automatically.';

  @override
  String get profileFxRates => 'Exchange Rates';

  @override
  String profileFxUpdatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String get profileFxUsingFallback => 'Built-in reference rates';

  @override
  String get profileManageCategories => 'Manage Categories';

  @override
  String get profileResetPassword => 'Reset Password';

  @override
  String get profileResetPasswordTitle => 'Reset password?';

  @override
  String profileResetPasswordMsg(String email) {
    return 'Send a password reset link to $email? Check your Spam/Junk folder if it does not arrive.';
  }

  @override
  String get profileDemoTools => 'Demo Data Tools';

  @override
  String get profileLoadDemo => 'Load Demo';

  @override
  String get profileClearData => 'Clear Data';

  @override
  String get profileLoadDemoTitle => 'Load demo data?';

  @override
  String get profileLoadDemoMsg =>
      'Sample student transactions, budgets, and a savings goal will be added to this account.';

  @override
  String get profileClearTitle => 'Clear all records?';

  @override
  String get profileClearMsg =>
      'This removes every transaction, budget, and goal in this account, including ones you added yourself.';

  @override
  String get profileClearConfirm => 'Clear Records';

  @override
  String get profileSignOut => 'Sign Out';

  @override
  String get profileSignOutTitle => 'Sign out?';

  @override
  String get profileSignOutMsg =>
      'You will need to sign in again to see your records.';

  @override
  String get profileNameUpdated => 'Display name updated.';

  @override
  String get profileVerifySentCloud => 'Verification email sent.';

  @override
  String get profileVerifySentLocal =>
      'Local Preview: email verification simulated.';

  @override
  String get profileVerifiedSynced => 'Email verified and synced to cloud!';

  @override
  String profileVerifiedOffline(String error) {
    return 'Email verified locally, but cloud sync failed ($error). Will retry when online.';
  }

  @override
  String get profileStillUnverified =>
      'Still unverified. Check your inbox or Spam folder, click the link, then tap Refresh.';

  @override
  String get profileAllCleared => 'All account records cleared.';

  @override
  String get profileAllClearedSynced =>
      'All account records cleared and synced to cloud.';

  @override
  String profileAllClearedSyncPending(String reason) {
    return 'Cleared locally, but cloud sync failed ($reason). Tap Sync Now when online.';
  }

  @override
  String get profilePdfShared => 'Monthly PDF report shared.';

  @override
  String get profileCsvShared => 'Monthly CSV report shared.';

  @override
  String get proTitle => 'SpendWise Pro';

  @override
  String get proPlanLabel => 'Pro plan';

  @override
  String get proFreeLabel => 'Free plan';

  @override
  String get proHeroTitle => 'Stay ahead of your budget';

  @override
  String get proHeroBody =>
      'Get an alert at 80% and 100%, back up your records and share reports for club claims.';

  @override
  String get proDemoNotice =>
      'Academic Demo Mode — In-App Switch (No Real Payment)';

  @override
  String get proYearly => 'Yearly · Save 30%';

  @override
  String get proMonthly => 'Monthly';

  @override
  String get proYearlySub => 'RM 4.16/mo equivalent · Save RM 20.90 a year';

  @override
  String get proMonthlySub => 'RM 5.90 each month · RM 70.80 over 12 months';

  @override
  String get proCompareTitle => 'Compare plans';

  @override
  String get proFeatCore => '5 Core Functions & Offline SQLite';

  @override
  String get proFeatCamera => 'Camera Receipt Capture & Compression';

  @override
  String get proFeatCharts => 'Basic Monthly Charts & Summaries';

  @override
  String get proFeatSync => 'Firebase Cloud Backup & Multi-Device Sync';

  @override
  String get proFeatThumb =>
      'Optional Compact Cloud Receipt Thumbnails (<150 KB)';

  @override
  String get proFeatAlerts => 'Instant 80% / 100% Budget-Limit Alerts';

  @override
  String get proFeatExport => 'One-Tap Monthly PDF & CSV Report Export';

  @override
  String get proFeatGoals => 'Custom Savings Goals & Top-Ups';

  @override
  String get proFooterNote =>
      'Priced for Malaysian students — less than one campus drink per month, zero ads, no bank login required.';

  @override
  String get proSwitchToFree => 'Switch Back to Free (Demo)';

  @override
  String get proActivateDemo => 'Activate Pro (Demo)';

  @override
  String get receiptViewerDefaultTitle => 'Receipt';

  @override
  String get receiptViewerClose => 'Close receipt viewer';

  @override
  String get receiptViewerLocalOriginal => 'Local Original';

  @override
  String get receiptViewerCloudThumb => 'Compact Cloud Thumbnail';

  @override
  String get receiptViewerDeviceOnly => 'Device Only';

  @override
  String get receiptViewerZoomHint => 'Pinch to zoom (1.0x–4.5x) · Drag to pan';

  @override
  String get receiptViewerUnavailableTitle =>
      'Receipt image is stored on the original device only.';

  @override
  String get receiptViewerUnavailableBody =>
      'Full receipt photos remain private on the device where they were captured. Enable Pro thumbnail sync in Profile to preview compact receipts across devices.';

  @override
  String get commonUltraBadge => 'ULTRA';

  @override
  String get planFreeName => 'Free';

  @override
  String get planProName => 'Pro';

  @override
  String get planUltraName => 'Ultra';

  @override
  String get plansTitle => 'SpendWise Plans';

  @override
  String get plansHeroBody =>
      'Pick the plan that fits your campus life — core budgeting stays free forever.';

  @override
  String plansActiveTier(String tier) {
    return 'Active: $tier';
  }

  @override
  String get plansProPriceMo => 'RM 5.90/mo';

  @override
  String get plansProPriceYr => 'RM 49.90/yr';

  @override
  String get plansUltraPriceMo => 'RM 9.90/mo';

  @override
  String get plansUltraPriceYr => 'RM 89.90/yr';

  @override
  String plansSwitchToTier(String tier) {
    return 'Active: $tier';
  }

  @override
  String get plansFeatCloudSync => 'Cloud Backup & Sync';

  @override
  String get plansFeatCsv => 'Monthly CSV Export';

  @override
  String get plansFeatPdf => 'Monthly PDF Report';

  @override
  String get plansFeatGoals => 'Savings Goals';

  @override
  String get plansFeatAiChat => 'AI Financial Advisor';

  @override
  String get plansFeatAiScan => 'AI Receipt Auto-Fill';

  @override
  String get plansFeatAlerts => '80% / 100% Budget Alerts';

  @override
  String get plansFeatThumb => 'Cloud Receipt Thumbnails';

  @override
  String get plansFooter3Tier =>
      'Free stays practical for daily campus tracking. Pro & Ultra unlock cloud scale and Gemini 3.5 Flash Lite AI — no bank login required.';

  @override
  String syncQuotaLabel(int used, int max) {
    return 'Free cloud sync quota: $used / $max records';
  }

  @override
  String syncQuotaExceeded(int used, int max) {
    return 'Free sync supports up to $max records ($used/$max). Upgrade to Pro for unlimited cloud sync.';
  }

  @override
  String get syncFreeHint =>
      'Free plan includes up to 50 cloud-synced records (thumbnails are Pro+).';

  @override
  String get exportPdfProOnly =>
      'PDF export requires Pro or Ultra. CSV export is free for all plans!';

  @override
  String get exportPdfLockedShort => 'PDF requires Pro/Ultra';

  @override
  String get goalsSectionTitle => 'Savings Goals';

  @override
  String goalsQuotaCount(int used, int max) {
    return '$used/$max';
  }

  @override
  String get goalsLimitReachedTitle => 'Goal limit reached';

  @override
  String goalsLimitReachedBody(String tier, int max) {
    return 'Your $tier plan allows up to $max savings goal(s). Upgrade to Pro (5) or Ultra (unlimited) to add more.';
  }

  @override
  String get goalsUpgradeBtn => 'View Plans';

  @override
  String get aiTitle => 'SpendWise AI';

  @override
  String get aiSubtitle =>
      'Ask anything about your budget, spending, or savings goals.';

  @override
  String get aiHomeCardTitle => 'AI Financial Advisor';

  @override
  String get aiHomeCardSubtitle =>
      'Ask about your spending, budgets, or saving tips';

  @override
  String get aiProfileTileTitle => 'AI Financial Advisor';

  @override
  String aiProfileTileSubtitle(String chat, String scan) {
    return 'Chat $chat · Scan $scan';
  }

  @override
  String get aiInputHint => 'Ask about your spending or budget...';

  @override
  String get aiPromptSpend => 'How much did I spend this month?';

  @override
  String get aiPromptTop => 'What is my top spending category?';

  @override
  String get aiPromptBudget => 'How much budget is left?';

  @override
  String get aiPromptSave => 'Give me a practical saving tip';

  @override
  String get aiBadgeGemini => 'Gemini 3.5 Flash Lite';

  @override
  String get aiBadgeOffline => 'Offline Smart Mode';

  @override
  String get aiQuotaExhaustedTitle => 'Monthly AI quota reached';

  @override
  String get aiQuotaExhaustedChat =>
      'You used all monthly AI chat queries on your current plan. Upgrade for more or unlimited queries.';

  @override
  String get aiQuotaExhaustedScan =>
      'You used all monthly AI receipt scans on your current plan. Upgrade for more or unlimited scans.';

  @override
  String get aiByokTooltip => 'Gemini API Key settings';

  @override
  String get aiByokTitle => 'Gemini API Key (Optional)';

  @override
  String get aiByokDesc =>
      'Use your own Google AI Studio key for Gemini 3.5 Flash Lite chat and receipt scanning. Stored privately on this device. Leave blank to use the built-in key or Offline Smart Mode.';

  @override
  String get aiByokLabel => 'API Key';

  @override
  String get aiByokHint => 'AQ... / AIza...';

  @override
  String get aiByokSaved => 'Gemini API key saved.';

  @override
  String get aiByokCleared => 'Custom API key cleared.';

  @override
  String get aiReadAloud => 'Read reply aloud';

  @override
  String get aiThinking => 'Analyzing your ledger...';

  @override
  String get aiScanBtn => 'AI Scan & Auto-Fill';

  @override
  String get aiScanScanning => 'Scanning receipt...';

  @override
  String get aiScanConfirmTitle => 'Apply scanned receipt?';

  @override
  String get aiScanConfirmBody =>
      'Review the details extracted by Gemini AI before filling the form.';

  @override
  String get aiScanApply => 'Apply';

  @override
  String get aiScanFieldAmount => 'Amount';

  @override
  String get aiScanFieldCurrency => 'Currency';

  @override
  String get aiScanFieldDate => 'Date';

  @override
  String get aiScanFieldNote => 'Merchant / Note';

  @override
  String get aiScanFieldCategory => 'Category';

  @override
  String get aiScanNoKey =>
      'No Gemini API key configured. Add your free key in SpendWise AI settings to scan receipts.';

  @override
  String aiScanFailed(String reason) {
    return 'Could not read this receipt automatically ($reason). You can enter the amount manually.';
  }

  @override
  String get aiScanApplied =>
      'Receipt details applied. Please verify before saving.';

  @override
  String get toolsSectionTitle => 'Student Tools';

  @override
  String get plansFeatRecurring => 'Recurring Bills & Subs';

  @override
  String get plansFeatAnomalyAi => 'Ultra AI Anomaly Diagnosis';

  @override
  String get splitterTitle => 'Makan Bill Splitter';

  @override
  String get splitterVenueLabel => 'Meal / Restaurant (optional)';

  @override
  String get splitterVenueHint => 'e.g. Mamak Supper, Kafe UPM';

  @override
  String get splitterModeEqual => 'Equal';

  @override
  String get splitterModeCustom => 'Custom';

  @override
  String get splitterSc10 => 'Service Charge 10%';

  @override
  String get splitterSst6 => 'SST 6%';

  @override
  String splitterTotalBillLabel(String code) {
    return 'Bill Subtotal ($code)';
  }

  @override
  String splitterPeopleCount(int count) {
    return 'Diners: $count';
  }

  @override
  String get splitterAddPerson => 'Add Person';

  @override
  String get splitterMeDefault => 'Me';

  @override
  String splitterFriendDefault(int index) {
    return 'Friend $index';
  }

  @override
  String get splitterSubtotal => 'Subtotal';

  @override
  String get splitterGrandTotal => 'Grand Total';

  @override
  String get splitterBreakdownTitle => 'Per-Person Breakdown';

  @override
  String get splitterSelectMyShare => 'Tap your row to log your share';

  @override
  String get splitterCopy => 'Copy';

  @override
  String get splitterShare => 'Share';

  @override
  String get splitterLogMyShare => 'Log My Share';

  @override
  String get splitterCopied => 'Split summary copied to clipboard.';

  @override
  String get splitterNotePrefix => 'Split bill';

  @override
  String get splitterZeroWarning => 'Enter a bill amount greater than 0 first.';

  @override
  String get recurringTitle => 'Recurring Bills';

  @override
  String get recurringShortTitle => 'Bills';

  @override
  String get recurringNewBtn => 'Add Bill';

  @override
  String get recurringEditTitle => 'Edit Recurring Bill';

  @override
  String get recurringNewTitle => 'New Recurring Bill';

  @override
  String get recurringTitleLabel => 'Title';

  @override
  String get recurringTitleHint => 'e.g. Hostel WiFi, Spotify, Mobile Plan';

  @override
  String get recurringTitleEmpty => 'Please enter a title.';

  @override
  String get recurringFreqLabel => 'Frequency';

  @override
  String get recurringWeekly => 'Weekly';

  @override
  String get recurringMonthly => 'Monthly';

  @override
  String recurringDueDateLabel(String date) {
    return 'Next due: $date';
  }

  @override
  String get recurringEmptyTitle => 'No recurring bills yet';

  @override
  String get recurringEmptySubtitle =>
      'Track hostel rent, mobile plans, or subscriptions and mark them paid in one tap.';

  @override
  String get recurringDueToday => 'Due today';

  @override
  String recurringOverdue(int days) {
    return '${days}d overdue';
  }

  @override
  String recurringDueIn(int days) {
    return 'In ${days}d';
  }

  @override
  String get recurringPaused => 'Paused';

  @override
  String get recurringMarkPaid => 'Mark Paid';

  @override
  String recurringPaidMsg(String title, String amount) {
    return 'Logged \"$title\" ($amount) and moved to next due date.';
  }

  @override
  String get recurringDeleteTitle => 'Delete recurring bill?';

  @override
  String recurringDeleteBody(String title) {
    return 'Remove \"$title\" from your recurring schedule?';
  }

  @override
  String get recurringLimitTitle => 'Recurring bill limit reached';

  @override
  String recurringLimitBody(int max) {
    return 'Your Free plan supports up to $max recurring bills. Upgrade to Pro or Ultra for unlimited bills.';
  }

  @override
  String recurringBannerTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills due within 7 days',
      one: '1 bill due within 7 days',
    );
    return '$_temp0';
  }

  @override
  String get recurringQuickPay => 'Pay';

  @override
  String get healthTitle => 'Financial Health';

  @override
  String get healthCardTitle => 'Health Score & Forecast';

  @override
  String healthGradeLabel(String grade) {
    return 'Grade $grade';
  }

  @override
  String get healthForecastTitle => 'Month-End Burn Forecast';

  @override
  String get healthSpentSoFar => 'Spent so far';

  @override
  String get healthDailyBurn => 'Daily burn';

  @override
  String get healthProjectedEnd => 'Projected end';

  @override
  String healthDaysLeft(int days) {
    return '${days}d left';
  }

  @override
  String get healthPaceOk => 'On pace';

  @override
  String get healthPaceOver => 'Over pace';

  @override
  String get healthBreakdownTitle => '4-Factor Breakdown';

  @override
  String get healthFactorSavings => 'Savings Rate';

  @override
  String get healthFactorBudget => 'Budget Discipline';

  @override
  String get healthFactorPace => 'Spending Pace';

  @override
  String get healthFactorConsistency => 'Tracking Habits';

  @override
  String get healthAnomaliesTitle => 'Spending Signals';

  @override
  String get healthNoAnomalies => 'No unusual spikes detected this month.';

  @override
  String get healthUltraTitle => 'Ultra AI Anomaly Diagnosis';

  @override
  String get healthUltraDesc =>
      'Get a tailored diagnosis of unusual spending spikes and a practical action plan powered by Gemini 3.5 Flash Lite.';

  @override
  String get healthUltraBtn => 'Run AI Diagnosis';

  @override
  String get healthUltraRunning => 'Diagnosing...';

  @override
  String get healthUltraLocked =>
      'Deep AI anomaly diagnosis is exclusive to SpendWise Ultra (RM 9.90/mo).';

  @override
  String get syncNever => 'Never synced';

  @override
  String get syncUpToDate => 'Already up to date.';

  @override
  String syncChangedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Synced $count changes.',
      one: 'Synced 1 change.',
    );
    return '$_temp0';
  }

  @override
  String get syncTimeout =>
      'Sync timed out. Your data is safely saved on this device — check your connection and try again.';

  @override
  String get syncOffline =>
      'Offline mode: your changes are saved locally and will sync when online.';

  @override
  String get syncFailed => 'Cloud sync failed. Please try again.';

  @override
  String syncFreeQuotaReached(int used, int max) {
    return 'Free cloud sync supports up to $max active transactions (currently $used/$max). Upgrade to Pro for unlimited cloud sync.';
  }

  @override
  String receiptAttachedMsg(String size) {
    return 'Receipt attached$size';
  }

  @override
  String get receiptAttachFailed => 'Unable to attach receipt image.';

  @override
  String get receiptCamPermDenied => 'Camera permission is permanently denied.';

  @override
  String exportFailedMsg(String kind, String error) {
    return '$kind export failed: $error';
  }

  @override
  String get authErrInvalidCredential =>
      'Invalid email or password. Please check your credentials.';

  @override
  String get authErrUserNotFound => 'No account found with this email.';

  @override
  String get authErrWrongPassword => 'Incorrect password. Please try again.';

  @override
  String get authErrEmailInUse =>
      'This email is already registered. Please sign in instead.';

  @override
  String get authErrWeakPassword =>
      'Password is too weak. Use at least 6 characters.';

  @override
  String get authErrTooManyRequests =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get authErrNetwork =>
      'Network error. Please check your internet connection.';

  @override
  String get hubAiShort => 'AI Advisor';

  @override
  String get hubHealthShort => 'Health Score';

  @override
  String get hubSplitShort => 'Split Bill';

  @override
  String get hubBillsShort => 'Recurring';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsCatAccount => 'Account & Security';

  @override
  String get settingsCatAppearance => 'Appearance & Region';

  @override
  String get settingsCatSync => 'Ledger & Cloud Sync';

  @override
  String get settingsCatAiReports => 'AI & Reports';

  @override
  String get settingsCatDataAbout => 'Data & About';

  @override
  String get settingsAutoSyncGroupTitle => 'Auto-sync group shares';

  @override
  String get settingsAutoSyncGroupSubtitle =>
      'Automatically add your share from accepted family/group splits to your personal ledger';

  @override
  String get settingsAiByokTitle => 'Gemini API Key (Personal)';

  @override
  String get settingsAiByokConfigured => 'Custom key saved on this device';

  @override
  String get settingsAiByokNotSet => 'Using built-in / offline fallback';

  @override
  String get settingsAboutTitle => 'About SpendWise';

  @override
  String get settingsAboutDesc =>
      'Offline-first student finance tracker built with Flutter, SQLite, Firebase Auth & Cloud Firestore (UPM SSW3401 Group 2).';

  @override
  String get profileToolsSection => 'Smart Tools';

  @override
  String get profileSettingsSubtitle =>
      'Account, theme, currency, cloud sync & exports';

  @override
  String get profileFamilyPlaceholderTitle => 'Family & Circles';

  @override
  String dashHealthPill(int score) {
    return 'Health $score/100';
  }

  @override
  String get dashQuickSplit => 'Split';

  @override
  String get groupsTitle => 'Family & Circles';

  @override
  String get groupsCreateBtn => 'Create Group';

  @override
  String get groupsJoinCodeBtn => 'Join by Code';

  @override
  String get groupsEmptyTitle => 'No groups yet';

  @override
  String get groupsEmptySubtitle =>
      'Create a family/roommate circle or join with a 6-character code to split bills and sync shares in one tap.';

  @override
  String groupsPendingInvites(int count) {
    return 'Pending Invites ($count)';
  }

  @override
  String groupsInviteFrom(String name) {
    return 'Invited by $name';
  }

  @override
  String get groupsAccept => 'Accept';

  @override
  String get groupsDecline => 'Decline';

  @override
  String get groupsTypeFamily => 'Family';

  @override
  String get groupsTypeRoommates => 'Roommates';

  @override
  String get groupsTypeFriends => 'Friends';

  @override
  String get groupsNameLabel => 'Group Name';

  @override
  String get groupsNameHint => 'e.g., Block A Housemates';

  @override
  String groupsMemberCount(int count) {
    return '$count members';
  }

  @override
  String groupsUnsyncedBadge(int count) {
    return '$count to sync';
  }

  @override
  String get groupsCodeLabel => 'Invite Code';

  @override
  String get groupsCodeHint => '6-character code';

  @override
  String get groupsCodeCopied => 'Invite code copied';

  @override
  String get groupsCodeRegenerated => 'New invite code generated';

  @override
  String get groupsCodeLookup => 'Look Up';

  @override
  String get groupsCodeNotFound => 'No group found for that code.';

  @override
  String groupsConfirmJoin(String name) {
    return 'Join $name?';
  }

  @override
  String groupsOwnerLabel(String name) {
    return 'Owner: $name';
  }

  @override
  String get groupsJoinBtn => 'Confirm Join';

  @override
  String get groupsInviteFriend => 'Invite Friend';

  @override
  String get groupsFriendEmailLabel => 'Registered Email';

  @override
  String get groupsFriendEmailHint => 'friend@student.upm.edu.my';

  @override
  String get groupsFriendNotFound =>
      'No SpendWise account found with this email.';

  @override
  String groupsFriendFound(String name) {
    return 'Found: $name';
  }

  @override
  String get groupsSendInvite => 'Send Invite';

  @override
  String get groupsInviteSent => 'Invitation sent! Waiting for them to accept.';

  @override
  String get groupsLeave => 'Leave Group';

  @override
  String groupsLeaveConfirm(String name) {
    return 'Leave \"$name\"? Your personal synced records will remain safely in your ledger.';
  }

  @override
  String groupsSyncBannerTitle(int count) {
    return '$count share(s) ready to sync';
  }

  @override
  String get groupsSyncAllBtn => '1-Tap Sync';

  @override
  String groupsSyncedResult(int count) {
    return 'Synced $count item(s) to your personal ledger.';
  }

  @override
  String get groupsAlreadySynced => 'Synced';

  @override
  String get groupsSettlementTitle => 'Settlement Plan';

  @override
  String get groupsTotalSpend => 'Total Group Spend';

  @override
  String get groupsAllSettled => 'All settled up!';

  @override
  String groupsOwes(String from, String to) {
    return '$from pays $to';
  }

  @override
  String get groupsSharedExpensesTitle => 'Shared Expenses';

  @override
  String get groupsNoExpenses =>
      'No shared expenses yet. Tap + to add one or send a bill from AA Split.';

  @override
  String groupsPaidBy(String name) {
    return 'Paid by $name';
  }

  @override
  String groupsMyShare(String amount) {
    return 'My share: $amount';
  }

  @override
  String get groupsSettled => 'Settled';

  @override
  String get groupsMarkSettled => 'Mark settled';

  @override
  String get groupsAddExpense => 'Add Expense';

  @override
  String get groupsExpenseTitleLabel => 'Title';

  @override
  String get groupsExpenseAmountLabel => 'Total Amount';

  @override
  String get groupsSplitAmong => 'Split equally among';

  @override
  String groupsLimitReached(int limit) {
    return 'Your plan allows up to $limit group(s). Upgrade to Pro/Ultra for more.';
  }

  @override
  String groupsMemberLimitReached(int limit) {
    return 'Your plan allows up to $limit members per group.';
  }

  @override
  String get groupsAlreadyMember => 'This friend is already in the group.';

  @override
  String get splitterLinkGroupTitle => 'Link Family / Group (Optional)';

  @override
  String get splitterNoGroup => 'Standalone';

  @override
  String get splitterSendToGroupBtn => 'Send to Group (1-Tap Sync)';

  @override
  String splitterSentToGroupMsg(String name) {
    return 'Published to $name! Members can sync their share in 1 tap.';
  }

  @override
  String get groupsRegenCode => 'Regenerate';

  @override
  String get commonCopy => 'Copy';

  @override
  String get groupsPublishFailed =>
      'Could not publish to group. Check your connection or Firestore rules.';

  @override
  String get groupsShareCode => 'Share';

  @override
  String groupsShareInviteText(String name, String code) {
    return 'Join my SpendWise group \"$name\"! Enter invite code: $code';
  }

  @override
  String get groupsEditGroup => 'Edit Group & Budget';

  @override
  String get groupsMonthlyBudgetLabel => 'Shared Monthly Budget (optional)';

  @override
  String get groupsMonthlyBudgetHint => 'e.g., 800';

  @override
  String get groupsMonthlyBudgetTitle => 'Monthly Group Budget';

  @override
  String get groupsMemberBreakdownTitle => 'Paid by Member';

  @override
  String get groupsRemoveMemberTitle => 'Remove Member?';

  @override
  String groupsRemoveMemberConfirm(String name) {
    return 'Remove \"$name\" from this group?';
  }

  @override
  String get groupsSettleNow => 'Settle';

  @override
  String groupsSettleConfirm(String from, String to, String amount) {
    return 'Record settlement: $from paid $to $amount?';
  }

  @override
  String groupsSettlementRecord(String from, String to) {
    return 'Settlement: $from → $to';
  }

  @override
  String get groupsReminderCopied => 'Reminder copied';

  @override
  String groupsReminderText(
    String from,
    String group,
    String amount,
    String to,
  ) {
    return 'Hi $from, friendly reminder for SpendWise group \"$group\": please settle $amount to $to.';
  }

  @override
  String get groupsDeleteExpenseTitle => 'Delete Shared Expense?';

  @override
  String groupsDeleteExpenseConfirm(String title) {
    return 'Delete \"$title\" from this group?';
  }

  @override
  String get groupsEditExpense => 'Edit Expense';

  @override
  String get profileEditTitle => 'Edit Profile';

  @override
  String get profileBasicInfoSection => 'Basic Info';

  @override
  String get profileBioLabel => 'Bio / Tagline (optional)';

  @override
  String get profileBioHint => 'e.g. UPM Computer Science · Saving for laptop';

  @override
  String get profileChangeAvatar => 'Change Avatar';

  @override
  String get profileAvatarCamera => 'Take Photo';

  @override
  String get profileAvatarGallery => 'Choose from Gallery';

  @override
  String get profileAvatarPresets => 'Preset Avatars';

  @override
  String get profileAvatarReset => 'Use Initials';

  @override
  String get profileAvatarTooLarge =>
      'Could not process image. Please choose another photo.';

  @override
  String get profileSavedMsg => 'Profile updated.';

  @override
  String get profileLedgerToolsSection => 'Ledger Tools';

  @override
  String get profileExportReports => 'Export Monthly Reports';

  @override
  String profileExportReportsSub(String month) {
    return 'PDF & CSV summary for $month';
  }

  @override
  String get dashExpandCharts => 'Show Charts';

  @override
  String get dashCollapseCharts => 'Hide Charts';

  @override
  String get historyFiltersTitle => 'Filter Transactions';

  @override
  String get historyTimeScope => 'Time Range';

  @override
  String get budgetsRemainingAvail => 'Remaining Available';

  @override
  String get commonUnlimited => 'Unlimited';

  @override
  String plansPerMonthShort(int count) {
    return '$count/mo';
  }

  @override
  String get quotaUnlimitedCalls => 'Unlimited';

  @override
  String quotaLeftShort(int remaining, int limit) {
    return '$remaining/$limit left';
  }

  @override
  String get aiProfileUnlimitedSub => 'Unlimited AI chat & receipt scans';

  @override
  String aiProfileRemainingSub(
    int chatLeft,
    int chatMax,
    int scanLeft,
    int scanMax,
  ) {
    return 'Left this mo: $chatLeft/$chatMax chats · $scanLeft/$scanMax scans';
  }

  @override
  String settingsAiUnlimitedSub(String entries) {
    return 'Unlimited AI · $entries';
  }

  @override
  String settingsAiRemainingSub(int chatLeft, int scanLeft, String entries) {
    return 'AI left: $chatLeft chats / $scanLeft scans · $entries';
  }

  @override
  String recurringCountTotal(int count) {
    return '$count rules';
  }

  @override
  String recurringCountLimit(int used, int max) {
    return '$used/$max rules';
  }

  @override
  String goalsCountTotal(int count) {
    return '$count active';
  }

  @override
  String goalsCountLimit(int used, int max) {
    return '$used/$max goals';
  }

  @override
  String get plansBadgeRecommended => 'Popular';

  @override
  String get plansBadgeAllIn => 'All-in';

  @override
  String plansRecordsCount(int count) {
    return '$count records';
  }

  @override
  String get plansUnlimitedRecords => 'Unlimited';

  @override
  String plansGoalsCount(int count) {
    return '$count';
  }

  @override
  String get plansUnlimitedGoals => 'Unlimited';

  @override
  String plansRulesCount(int count) {
    return '$count';
  }

  @override
  String get plansUnlimitedRules => 'Unlimited';

  @override
  String aiChatQuotaChip(String label) {
    return 'Chat: $label';
  }

  @override
  String aiScanQuotaChip(String label) {
    return 'Scan: $label';
  }

  @override
  String get aiOfflineTapHint => 'Offline · Tap to set Key';

  @override
  String get aiCopyReply => 'Copy reply';

  @override
  String get aiReplyCopied => 'Reply copied to clipboard.';

  @override
  String get authResetPasswordFailed =>
      'Could not send the reset email. Check the address and your connection, then try again.';

  @override
  String goalsDeletedMsg(String title) {
    return 'Deleted \"$title\".';
  }

  @override
  String get profileNameUpdateFailed =>
      'Could not update your name. Please try again.';

  @override
  String get dashAiQuickTitle => 'AI Quick Log';

  @override
  String get dashAiQuickHint => 'e.g. \"Lunch Nasi Lemak 12.5\"';

  @override
  String get dashAiQuickBtn => 'Log';

  @override
  String get dashAiSnapReceipt => 'AI Receipt Scan';

  @override
  String get dashAiAskAdvisor => 'Ask AI Advisor';

  @override
  String get addModeAiQuick => '✨ AI Quick Log';

  @override
  String get addModeManual => 'Manual';

  @override
  String get addAiInputTitle => 'One-sentence expense logging';

  @override
  String get addAiInputSubtitle =>
      'Type what you spent or received — AI extracts amount, currency, category & date.';

  @override
  String get addAiInputHint => 'e.g. Mamak dinner RM 14.5 yesterday';

  @override
  String get addAiParseBtn => 'Parse';

  @override
  String get addAiSample1 => 'Lunch Nasi Lemak 12.5';

  @override
  String get addAiSample2 => 'Grab to campus 18';

  @override
  String get addAiSample3 => 'Allowance received 1000';

  @override
  String get addAiEmptyPrompt => 'Type a short expense or income note first.';

  @override
  String get addAiNoAmountFound =>
      'Could not find a valid amount. Try adding a number like 12.50.';

  @override
  String get addAiReceiptTitle => 'AI Receipt Auto-Scan';

  @override
  String get addAiReceiptSubtitle =>
      'Snap or pick a receipt photo to auto-extract fields into a ready-to-save card.';

  @override
  String get addAiSnapAutoLog => 'Snap & Scan';

  @override
  String get addAiTweakBtn => 'Edit Details';

  @override
  String get addAiConfirmSaveBtn => 'Confirm & Save';

  @override
  String get aiScanning => 'Scanning receipt with AI...';

  @override
  String get addReceiptProcessing => 'Preparing receipt image...';

  @override
  String aiChatQuickLogBtn(String amount) {
    return 'Quick Log · $amount';
  }

  @override
  String get aiChatLoggedDone => 'Logged to ledger';

  @override
  String planHealthForecast(String amount) {
    return 'Projected month-end: $amount';
  }

  @override
  String planRecurringActiveSub(int count) {
    return '$count active rules';
  }

  @override
  String planRecurringDueSub(int active, int due) {
    return '$active active · $due due soon';
  }

  @override
  String groupPendingBadge(int count) {
    return '$count pending requests';
  }

  @override
  String groupJoinedCount(int count) {
    return '$count groups';
  }

  @override
  String get groupEmptyShort => 'Share & sync expenses with friends';
}
