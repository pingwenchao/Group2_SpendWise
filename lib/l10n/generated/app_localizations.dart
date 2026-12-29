import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'SpendWise'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Smart money habits for students'**
  String get appTagline;

  /// No description provided for @appFooterVersion.
  ///
  /// In en, this message translates to:
  /// **'SpendWise v3.0.5 · Offline-First Personal Finance'**
  String get appFooterVersion;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get navAdd;

  /// No description provided for @navBudgets.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navBudgets;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get commonReset;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @commonGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get commonGotIt;

  /// No description provided for @commonView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get commonView;

  /// No description provided for @commonSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get commonSettings;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @commonManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get commonManage;

  /// No description provided for @commonSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get commonSeeAll;

  /// No description provided for @commonAddPlus.
  ///
  /// In en, this message translates to:
  /// **'+ Add'**
  String get commonAddPlus;

  /// No description provided for @commonNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get commonNone;

  /// No description provided for @commonYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get commonNo;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Please wait'**
  String get commonLoading;

  /// No description provided for @commonSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get commonSaving;

  /// No description provided for @commonInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get commonInProgress;

  /// No description provided for @commonLightMode.
  ///
  /// In en, this message translates to:
  /// **'Switch to light mode'**
  String get commonLightMode;

  /// No description provided for @commonDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Switch to dark mode'**
  String get commonDarkMode;

  /// No description provided for @commonPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get commonPreviousMonth;

  /// No description provided for @commonNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get commonNextMonth;

  /// No description provided for @commonGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get commonGenericError;

  /// No description provided for @commonProBadge.
  ///
  /// In en, this message translates to:
  /// **'PRO'**
  String get commonProBadge;

  /// No description provided for @commonFreeBadge.
  ///
  /// In en, this message translates to:
  /// **'FREE'**
  String get commonFreeBadge;

  /// No description provided for @commonDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get commonDemo;

  /// No description provided for @commonOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get commonOnline;

  /// No description provided for @commonOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get commonOffline;

  /// No description provided for @commonExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get commonExpense;

  /// No description provided for @commonExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get commonExpenses;

  /// No description provided for @commonIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get commonIncome;

  /// No description provided for @commonAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get commonAll;

  /// No description provided for @commonToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get commonToday;

  /// No description provided for @commonYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get commonYesterday;

  /// No description provided for @commonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get commonOther;

  /// No description provided for @commonEntriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String commonEntriesCount(int count);

  /// No description provided for @commonTransactionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction} other{{count} transactions}}'**
  String commonTransactionsCount(int count);

  /// No description provided for @statusOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On Track'**
  String get statusOnTrack;

  /// No description provided for @statusNearLimit.
  ///
  /// In en, this message translates to:
  /// **'Near Limit'**
  String get statusNearLimit;

  /// No description provided for @statusOverBudget.
  ///
  /// In en, this message translates to:
  /// **'Over Budget'**
  String get statusOverBudget;

  /// No description provided for @catFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get catFood;

  /// No description provided for @catTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get catTransport;

  /// No description provided for @catStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get catStudy;

  /// No description provided for @catBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get catBills;

  /// No description provided for @catShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get catShopping;

  /// No description provided for @catAllowance.
  ///
  /// In en, this message translates to:
  /// **'Allowance'**
  String get catAllowance;

  /// No description provided for @catOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get catOther;

  /// No description provided for @authCloudReady.
  ///
  /// In en, this message translates to:
  /// **'Cloud account ready'**
  String get authCloudReady;

  /// No description provided for @authLocalPreviewBadge.
  ///
  /// In en, this message translates to:
  /// **'Local Offline Preview'**
  String get authLocalPreviewBadge;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authRegister.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get authRegister;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authCreateAccount;

  /// No description provided for @authFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get authFullName;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authEmailHint.
  ///
  /// In en, this message translates to:
  /// **'name@student.upm.edu.my'**
  String get authEmailHint;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authPasswordHelper.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get authPasswordHelper;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get authForgotPassword;

  /// No description provided for @authContinueLocalPreview.
  ///
  /// In en, this message translates to:
  /// **'Continue in Local Preview'**
  String get authContinueLocalPreview;

  /// No description provided for @authPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Only your name, email, and records you enter are stored. No bank login required.'**
  String get authPrivacyNote;

  /// No description provided for @authDismissError.
  ///
  /// In en, this message translates to:
  /// **'Dismiss error'**
  String get authDismissError;

  /// No description provided for @authResetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get authResetPasswordTitle;

  /// No description provided for @authResetPasswordCloudMsg.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email and we will send you a reset link.'**
  String get authResetPasswordCloudMsg;

  /// No description provided for @authResetPasswordLocalMsg.
  ///
  /// In en, this message translates to:
  /// **'You are in Local Preview, so no real email will be sent.'**
  String get authResetPasswordLocalMsg;

  /// No description provided for @authAccountEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Account email'**
  String get authAccountEmailLabel;

  /// No description provided for @authSendLink.
  ///
  /// In en, this message translates to:
  /// **'Send Link'**
  String get authSendLink;

  /// No description provided for @authResetSentCloud.
  ///
  /// In en, this message translates to:
  /// **'If {email} is registered, a reset link is on its way. Check your Spam/Junk folder if it does not arrive.'**
  String authResetSentCloud(String email);

  /// No description provided for @authResetSentLocal.
  ///
  /// In en, this message translates to:
  /// **'Local Preview: no real email was sent.'**
  String get authResetSentLocal;

  /// No description provided for @authErrNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name.'**
  String get authErrNameEmpty;

  /// No description provided for @authErrNameShort.
  ///
  /// In en, this message translates to:
  /// **'Name must have at least 2 characters.'**
  String get authErrNameShort;

  /// No description provided for @authErrEmailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email.'**
  String get authErrEmailEmpty;

  /// No description provided for @authErrEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get authErrEmailInvalid;

  /// No description provided for @authErrPasswordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get authErrPasswordEmpty;

  /// No description provided for @authErrPasswordCreate.
  ///
  /// In en, this message translates to:
  /// **'Please create a password.'**
  String get authErrPasswordCreate;

  /// No description provided for @authErrPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 6 characters.'**
  String get authErrPasswordShort;

  /// No description provided for @heroNetBalance.
  ///
  /// In en, this message translates to:
  /// **'Net Balance'**
  String get heroNetBalance;

  /// No description provided for @heroMonthlyBudgetUsed.
  ///
  /// In en, this message translates to:
  /// **'Monthly budget used'**
  String get heroMonthlyBudgetUsed;

  /// No description provided for @heroReadSummary.
  ///
  /// In en, this message translates to:
  /// **'Read summary aloud'**
  String get heroReadSummary;

  /// No description provided for @heroStopReading.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get heroStopReading;

  /// No description provided for @heroExceedsIncome.
  ///
  /// In en, this message translates to:
  /// **'Spending exceeds income'**
  String get heroExceedsIncome;

  /// No description provided for @heroVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice unavailable (check media volume or Android TTS settings) — {script}'**
  String heroVoiceUnavailable(String script);

  /// No description provided for @dashQuickExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get dashQuickExpense;

  /// No description provided for @dashQuickReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get dashQuickReceipt;

  /// No description provided for @dashQuickBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get dashQuickBudget;

  /// No description provided for @dashQuickExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get dashQuickExport;

  /// No description provided for @dashBudgetExceeded.
  ///
  /// In en, this message translates to:
  /// **'Budget limit exceeded'**
  String get dashBudgetExceeded;

  /// No description provided for @dashBudgetApproaching.
  ///
  /// In en, this message translates to:
  /// **'Approaching budget limit'**
  String get dashBudgetApproaching;

  /// No description provided for @dashFreeAlertReached.
  ///
  /// In en, this message translates to:
  /// **'{count} budget threshold reached — upgrade to Pro for instant 80%/100% alerts.'**
  String dashFreeAlertReached(int count);

  /// No description provided for @dashFreeAlertPromo.
  ///
  /// In en, this message translates to:
  /// **'Enable SpendWise Pro for instant 80%/100% budget alerts & cloud sync.'**
  String get dashFreeAlertPromo;

  /// No description provided for @dashDailyAvg.
  ///
  /// In en, this message translates to:
  /// **'Daily Avg'**
  String get dashDailyAvg;

  /// No description provided for @dashSavingsRate.
  ///
  /// In en, this message translates to:
  /// **'Savings Rate'**
  String get dashSavingsRate;

  /// No description provided for @dashTopCategory.
  ///
  /// In en, this message translates to:
  /// **'Top Category'**
  String get dashTopCategory;

  /// No description provided for @dashAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending Analytics'**
  String get dashAnalyticsTitle;

  /// No description provided for @dashTabCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get dashTabCategories;

  /// No description provided for @dashTabSixMonth.
  ///
  /// In en, this message translates to:
  /// **'6-Month'**
  String get dashTabSixMonth;

  /// No description provided for @dashNoDataInMonth.
  ///
  /// In en, this message translates to:
  /// **'No {type} data in {month}'**
  String dashNoDataInMonth(String type, String month);

  /// No description provided for @dashAddDataHint.
  ///
  /// In en, this message translates to:
  /// **'Add a {type} record to view your category breakdown.'**
  String dashAddDataHint(String type);

  /// No description provided for @dashAddRecord.
  ///
  /// In en, this message translates to:
  /// **'Add Record'**
  String get dashAddRecord;

  /// No description provided for @dashTotalType.
  ///
  /// In en, this message translates to:
  /// **'Total {type}'**
  String dashTotalType(String type);

  /// No description provided for @dashBarHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any bar once transactions are logged to inspect monthly totals.'**
  String get dashBarHint;

  /// No description provided for @dashRecentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent Transactions'**
  String get dashRecentTransactions;

  /// No description provided for @dashNoRecordsInMonth.
  ///
  /// In en, this message translates to:
  /// **'No records in {month}'**
  String dashNoRecordsInMonth(String month);

  /// No description provided for @dashNoRecordsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Log your first expense or allowance to see charts and monthly insights come alive.'**
  String get dashNoRecordsSubtitle;

  /// No description provided for @dashAddFirstTx.
  ///
  /// In en, this message translates to:
  /// **'Add First Transaction'**
  String get dashAddFirstTx;

  /// No description provided for @dashTrySampleData.
  ///
  /// In en, this message translates to:
  /// **'Try Sample Student Data'**
  String get dashTrySampleData;

  /// No description provided for @dashSampleLoaded.
  ///
  /// In en, this message translates to:
  /// **'Loaded sample Malaysian student records.'**
  String get dashSampleLoaded;

  /// No description provided for @dashDeletedTx.
  ///
  /// In en, this message translates to:
  /// **'Deleted {amount}'**
  String dashDeletedTx(String amount);

  /// No description provided for @dashUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not undo delete: {error}'**
  String dashUndoFailed(String error);

  /// No description provided for @dashDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete record: {error}'**
  String dashDeleteFailed(String error);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes, categories, or amounts...'**
  String get historySearchHint;

  /// No description provided for @historyClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get historyClearSearch;

  /// No description provided for @historyAllMonths.
  ///
  /// In en, this message translates to:
  /// **'All Months'**
  String get historyAllMonths;

  /// No description provided for @historyWithReceipt.
  ///
  /// In en, this message translates to:
  /// **'With Receipt'**
  String get historyWithReceipt;

  /// No description provided for @historyCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get historyCategory;

  /// No description provided for @historyFilterByCategory.
  ///
  /// In en, this message translates to:
  /// **'Filter by Category'**
  String get historyFilterByCategory;

  /// No description provided for @historyAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All Categories'**
  String get historyAllCategories;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start logging your daily campus meals, transport, or allowance to build your history.'**
  String get historyEmptySubtitle;

  /// No description provided for @historyRecordTx.
  ///
  /// In en, this message translates to:
  /// **'Record Transaction'**
  String get historyRecordTx;

  /// No description provided for @historyNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching entries'**
  String get historyNoMatchTitle;

  /// No description provided for @historyNoMatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try clearing search text or switching to All Months to see more records.'**
  String get historyNoMatchSubtitle;

  /// No description provided for @historyClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get historyClearFilters;

  /// No description provided for @historyReceiptTag.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get historyReceiptTag;

  /// No description provided for @addTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Add'**
  String get addTitle;

  /// No description provided for @addEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Transaction'**
  String get addEditTitle;

  /// No description provided for @addIncomeAmount.
  ///
  /// In en, this message translates to:
  /// **'Income Amount'**
  String get addIncomeAmount;

  /// No description provided for @addExpenseAmount.
  ///
  /// In en, this message translates to:
  /// **'Expense Amount'**
  String get addExpenseAmount;

  /// No description provided for @addAmountHintEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount.'**
  String get addAmountHintEmpty;

  /// No description provided for @addAmountHintPositive.
  ///
  /// In en, this message translates to:
  /// **'Amount must be greater than 0.'**
  String get addAmountHintPositive;

  /// No description provided for @addAmountHintMax.
  ///
  /// In en, this message translates to:
  /// **'Amount is unrealistically large.'**
  String get addAmountHintMax;

  /// No description provided for @addCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get addCategoryLabel;

  /// No description provided for @addLoadingCategories.
  ///
  /// In en, this message translates to:
  /// **'Loading categories...'**
  String get addLoadingCategories;

  /// No description provided for @addDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get addDateLabel;

  /// No description provided for @addNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get addNoteLabel;

  /// No description provided for @addNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Nasi lemak, MRT reload, lab printing'**
  String get addNoteHint;

  /// No description provided for @addReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt Photo (Optional)'**
  String get addReceiptTitle;

  /// No description provided for @addReceiptHint.
  ///
  /// In en, this message translates to:
  /// **'Attach a compressed receipt photo for self-checks or club claims. Stored privately on your device.'**
  String get addReceiptHint;

  /// No description provided for @addReceiptCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get addReceiptCamera;

  /// No description provided for @addReceiptGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get addReceiptGallery;

  /// No description provided for @addReceiptAttached.
  ///
  /// In en, this message translates to:
  /// **'Receipt attached'**
  String get addReceiptAttached;

  /// No description provided for @addReceiptAttachedWithSize.
  ///
  /// In en, this message translates to:
  /// **'Receipt attached ({size})'**
  String addReceiptAttachedWithSize(String size);

  /// No description provided for @addReceiptStoredPrivately.
  ///
  /// In en, this message translates to:
  /// **'{size} · Stored privately'**
  String addReceiptStoredPrivately(String size);

  /// No description provided for @addReceiptTapPreview.
  ///
  /// In en, this message translates to:
  /// **'Tap preview to inspect full receipt'**
  String get addReceiptTapPreview;

  /// No description provided for @addReceiptPreviewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Preview receipt'**
  String get addReceiptPreviewTooltip;

  /// No description provided for @addReceiptRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove receipt'**
  String get addReceiptRemoveTooltip;

  /// No description provided for @addSaveExpense.
  ///
  /// In en, this message translates to:
  /// **'Save Expense'**
  String get addSaveExpense;

  /// No description provided for @addSaveIncome.
  ///
  /// In en, this message translates to:
  /// **'Save Income'**
  String get addSaveIncome;

  /// No description provided for @addUpdateTx.
  ///
  /// In en, this message translates to:
  /// **'Update Transaction'**
  String get addUpdateTx;

  /// No description provided for @addSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'{type} {amount} saved.'**
  String addSavedMsg(String type, String amount);

  /// No description provided for @addSelectCurrency.
  ///
  /// In en, this message translates to:
  /// **'Select Currency'**
  String get addSelectCurrency;

  /// No description provided for @addBaseCurrencyBadge.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get addBaseCurrencyBadge;

  /// No description provided for @addFxRateInfo.
  ///
  /// In en, this message translates to:
  /// **'1 {from} ≈ {rate} {to}'**
  String addFxRateInfo(String from, String rate, String to);

  /// No description provided for @addFxConverted.
  ///
  /// In en, this message translates to:
  /// **'Converted: {amount}'**
  String addFxConverted(String amount);

  /// No description provided for @addFxEditRate.
  ///
  /// In en, this message translates to:
  /// **'Edit Rate'**
  String get addFxEditRate;

  /// No description provided for @addFxRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get addFxRefresh;

  /// No description provided for @addFxRatesUpdated.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates updated.'**
  String get addFxRatesUpdated;

  /// No description provided for @addFxRatesFallback.
  ///
  /// In en, this message translates to:
  /// **'Offline — using built-in reference rates.'**
  String get addFxRatesFallback;

  /// No description provided for @addFxCustomRateTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom Exchange Rate'**
  String get addFxCustomRateTitle;

  /// No description provided for @addFxCustomRateLabel.
  ///
  /// In en, this message translates to:
  /// **'1 {from} equals ({to})'**
  String addFxCustomRateLabel(String from, String to);

  /// No description provided for @addFxCustomRateHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to use default rate.'**
  String get addFxCustomRateHint;

  /// No description provided for @addFxRateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid positive rate.'**
  String get addFxRateInvalid;

  /// No description provided for @addFxResetRate.
  ///
  /// In en, this message translates to:
  /// **'Use Auto'**
  String get addFxResetRate;

  /// No description provided for @addFxLiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Live rate'**
  String get addFxLiveLabel;

  /// No description provided for @addFxReferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference rate'**
  String get addFxReferenceLabel;

  /// No description provided for @addFxManualLabel.
  ///
  /// In en, this message translates to:
  /// **'Manual rate'**
  String get addFxManualLabel;

  /// No description provided for @detailNoteEmpty.
  ///
  /// In en, this message translates to:
  /// **'No note added'**
  String get detailNoteEmpty;

  /// No description provided for @detailOriginalAmount.
  ///
  /// In en, this message translates to:
  /// **'Original Amount'**
  String get detailOriginalAmount;

  /// No description provided for @detailReceiptAttached.
  ///
  /// In en, this message translates to:
  /// **'Receipt Attached'**
  String get detailReceiptAttached;

  /// No description provided for @detailCloudThumb.
  ///
  /// In en, this message translates to:
  /// **'Compact cloud thumbnail'**
  String get detailCloudThumb;

  /// No description provided for @budgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get budgetsTitle;

  /// No description provided for @budgetsCategoriesBtn.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get budgetsCategoriesBtn;

  /// No description provided for @budgetsOverallTitle.
  ///
  /// In en, this message translates to:
  /// **'Overall Monthly Budget'**
  String get budgetsOverallTitle;

  /// No description provided for @budgetsSpentSoFar.
  ///
  /// In en, this message translates to:
  /// **'Spent so far: {amount}'**
  String budgetsSpentSoFar(String amount);

  /// No description provided for @budgetsSetOverallBtn.
  ///
  /// In en, this message translates to:
  /// **'Set Overall Monthly Budget'**
  String get budgetsSetOverallBtn;

  /// No description provided for @budgetsSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get budgetsSpent;

  /// No description provided for @budgetsRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get budgetsRemaining;

  /// No description provided for @budgetsOverBy.
  ///
  /// In en, this message translates to:
  /// **'Over by'**
  String get budgetsOverBy;

  /// No description provided for @budgetsLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Limit: {amount}'**
  String budgetsLimitLabel(String amount);

  /// No description provided for @budgetsLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String budgetsLeft(String amount);

  /// No description provided for @budgetsOverByValue.
  ///
  /// In en, this message translates to:
  /// **'Over by {amount}'**
  String budgetsOverByValue(String amount);

  /// No description provided for @budgetsCategorySection.
  ///
  /// In en, this message translates to:
  /// **'Category Budgets'**
  String get budgetsCategorySection;

  /// No description provided for @budgetsNoCatTitle.
  ///
  /// In en, this message translates to:
  /// **'No category limits yet'**
  String get budgetsNoCatTitle;

  /// No description provided for @budgetsNoCatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set limits on categories like Food or Shopping to track your allowance comfortably.'**
  String get budgetsNoCatSubtitle;

  /// No description provided for @budgetsAddCatBtn.
  ///
  /// In en, this message translates to:
  /// **'Add Category Budget'**
  String get budgetsAddCatBtn;

  /// No description provided for @budgetsSetDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Set Monthly Budget'**
  String get budgetsSetDialogTitle;

  /// No description provided for @budgetsEditDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Budget'**
  String get budgetsEditDialogTitle;

  /// No description provided for @budgetsMonthPrefix.
  ///
  /// In en, this message translates to:
  /// **'Month: {month}'**
  String budgetsMonthPrefix(String month);

  /// No description provided for @budgetsScopeLabel.
  ///
  /// In en, this message translates to:
  /// **'Budget Scope'**
  String get budgetsScopeLabel;

  /// No description provided for @budgetsExistingLimit.
  ///
  /// In en, this message translates to:
  /// **'Existing limit: {amount} — saving will update it.'**
  String budgetsExistingLimit(String amount);

  /// No description provided for @budgetsMonthlyLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly Limit ({code})'**
  String budgetsMonthlyLimitLabel(String code);

  /// No description provided for @budgetsSaveBtn.
  ///
  /// In en, this message translates to:
  /// **'Save Budget'**
  String get budgetsSaveBtn;

  /// No description provided for @budgetsSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Budget saved.'**
  String get budgetsSavedMsg;

  /// No description provided for @budgetsRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove budget?'**
  String get budgetsRemoveTitle;

  /// No description provided for @budgetsRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Remove the {label} limit for this month?'**
  String budgetsRemoveBody(String label);

  /// No description provided for @budgetsRemovedMsg.
  ///
  /// In en, this message translates to:
  /// **'{label} removed.'**
  String budgetsRemovedMsg(String label);

  /// No description provided for @alertDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget alert'**
  String get alertDialogTitle;

  /// No description provided for @alertDialogLine.
  ///
  /// In en, this message translates to:
  /// **'{status} · {percent}% used\n{spent} of {limit}'**
  String alertDialogLine(
    String status,
    int percent,
    String spent,
    String limit,
  );

  /// No description provided for @goalsSection.
  ///
  /// In en, this message translates to:
  /// **'Savings Goals (Pro)'**
  String get goalsSection;

  /// No description provided for @goalsNewAction.
  ///
  /// In en, this message translates to:
  /// **'+ New Goal'**
  String get goalsNewAction;

  /// No description provided for @goalsNoGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'No savings goals yet'**
  String get goalsNoGoalsTitle;

  /// No description provided for @goalsNoGoalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan ahead for semester fees, textbooks, or a new laptop with progress milestones.'**
  String get goalsNoGoalsSubtitle;

  /// No description provided for @goalsCreateBtn.
  ///
  /// In en, this message translates to:
  /// **'Create Savings Goal'**
  String get goalsCreateBtn;

  /// No description provided for @goalsUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock Savings Goals'**
  String get goalsUnlockTitle;

  /// No description provided for @goalsUnlockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Part of SpendWise Pro Pack (RM 5.90/mo)'**
  String get goalsUnlockSubtitle;

  /// No description provided for @goalsUnlockBody.
  ///
  /// In en, this message translates to:
  /// **'Track semester fees, textbooks, or trip milestones alongside instant 80%/100% budget alerts and cloud backup.'**
  String get goalsUnlockBody;

  /// No description provided for @goalsExplorePro.
  ///
  /// In en, this message translates to:
  /// **'Explore SpendWise Pro'**
  String get goalsExplorePro;

  /// No description provided for @goalsNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Savings Goal'**
  String get goalsNewTitle;

  /// No description provided for @goalsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Savings Goal'**
  String get goalsEditTitle;

  /// No description provided for @goalsTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal title'**
  String get goalsTitleLabel;

  /// No description provided for @goalsTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Semester Fees, New Laptop'**
  String get goalsTitleHint;

  /// No description provided for @goalsTitleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter a goal title.'**
  String get goalsTitleEmpty;

  /// No description provided for @goalsTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target Amount ({code})'**
  String goalsTargetLabel(String code);

  /// No description provided for @goalsCurrentSavedLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Saved ({code})'**
  String goalsCurrentSavedLabel(String code);

  /// No description provided for @goalsDeadlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Deadline: {date}'**
  String goalsDeadlineLabel(String date);

  /// No description provided for @goalsSaveBtn.
  ///
  /// In en, this message translates to:
  /// **'Save Goal'**
  String get goalsSaveBtn;

  /// No description provided for @goalsSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Savings goal \"{title}\" saved.'**
  String goalsSavedMsg(String title);

  /// No description provided for @goalsTopUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Top Up \"{title}\"'**
  String goalsTopUpTitle(String title);

  /// No description provided for @goalsAddAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Amount ({code})'**
  String goalsAddAmountLabel(String code);

  /// No description provided for @goalsAddSavingsBtn.
  ///
  /// In en, this message translates to:
  /// **'Add Savings'**
  String get goalsAddSavingsBtn;

  /// No description provided for @goalsToppedUpMsg.
  ///
  /// In en, this message translates to:
  /// **'Added {amount} to {title}.'**
  String goalsToppedUpMsg(String amount, String title);

  /// No description provided for @goalsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete savings goal?'**
  String get goalsDeleteTitle;

  /// No description provided for @goalsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\" permanently from your goals?'**
  String goalsDeleteBody(String title);

  /// No description provided for @goalsReached.
  ///
  /// In en, this message translates to:
  /// **'Reached'**
  String get goalsReached;

  /// No description provided for @goalsDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String goalsDueDate(String date);

  /// No description provided for @goalsSavedField.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get goalsSavedField;

  /// No description provided for @goalsTargetField.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get goalsTargetField;

  /// No description provided for @goalsRemainingField.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get goalsRemainingField;

  /// No description provided for @goalsTopUpBtn.
  ///
  /// In en, this message translates to:
  /// **'Top Up'**
  String get goalsTopUpBtn;

  /// No description provided for @catsTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Categories'**
  String get catsTitle;

  /// No description provided for @catsNewBtn.
  ///
  /// In en, this message translates to:
  /// **'New Category'**
  String get catsNewBtn;

  /// No description provided for @catsEditBtn.
  ///
  /// In en, this message translates to:
  /// **'Edit Category'**
  String get catsEditBtn;

  /// No description provided for @catsDefaultHeader.
  ///
  /// In en, this message translates to:
  /// **'Default Categories ({count}, protected)'**
  String catsDefaultHeader(int count);

  /// No description provided for @catsDefaultDesc.
  ///
  /// In en, this message translates to:
  /// **'Built-in categories including Other stay protected for reliable cross-device sync and safe transaction reassignment.'**
  String get catsDefaultDesc;

  /// No description provided for @catsDefaultBadge.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get catsDefaultBadge;

  /// No description provided for @catsCustomHeader.
  ///
  /// In en, this message translates to:
  /// **'Custom Categories ({count})'**
  String catsCustomHeader(int count);

  /// No description provided for @catsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No custom categories yet'**
  String get catsEmptyTitle;

  /// No description provided for @catsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create categories like Coffee, Printing, or Club Dues with your own icon and color.'**
  String get catsEmptySubtitle;

  /// No description provided for @catsCreateBtn.
  ///
  /// In en, this message translates to:
  /// **'Create Category'**
  String get catsCreateBtn;

  /// No description provided for @catsNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get catsNameLabel;

  /// No description provided for @catsNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Coffee, Printing, Club Dues'**
  String get catsNameHint;

  /// No description provided for @catsPreviewDefault.
  ///
  /// In en, this message translates to:
  /// **'Category Preview'**
  String get catsPreviewDefault;

  /// No description provided for @catsNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter a category name.'**
  String get catsNameEmpty;

  /// No description provided for @catsNameDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A category with this name already exists.'**
  String get catsNameDuplicate;

  /// No description provided for @catsChooseIcon.
  ///
  /// In en, this message translates to:
  /// **'Choose Icon (16)'**
  String get catsChooseIcon;

  /// No description provided for @catsChooseColor.
  ///
  /// In en, this message translates to:
  /// **'Choose Color (12)'**
  String get catsChooseColor;

  /// No description provided for @catsCreatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Category \"{name}\" created.'**
  String catsCreatedMsg(String name);

  /// No description provided for @catsUpdatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Category \"{name}\" updated.'**
  String catsUpdatedMsg(String name);

  /// No description provided for @catsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String catsDeleteTitle(String name);

  /// No description provided for @catsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Linked transactions will move to Other and linked budgets will be removed.'**
  String get catsDeleteBody;

  /// No description provided for @catsDeleteCountNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction is currently using this category.} other{{count} transactions are currently using this category.}}'**
  String catsDeleteCountNote(int count);

  /// No description provided for @catsDeletedMsg.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\". Linked entries moved to Other.'**
  String catsDeletedMsg(String name);

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile & Sync'**
  String get profileTitle;

  /// No description provided for @profileGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get profileGuest;

  /// No description provided for @profileNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get profileNotSignedIn;

  /// No description provided for @profileEditName.
  ///
  /// In en, this message translates to:
  /// **'Edit display name'**
  String get profileEditName;

  /// No description provided for @profileDisplayNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get profileDisplayNameLabel;

  /// No description provided for @profileEmailVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get profileEmailVerified;

  /// No description provided for @profileEmailUnverifiedCloud.
  ///
  /// In en, this message translates to:
  /// **'Email not verified. Check your inbox after you request a link, then tap Refresh.'**
  String get profileEmailUnverifiedCloud;

  /// No description provided for @profileEmailUnverifiedLocal.
  ///
  /// In en, this message translates to:
  /// **'Email not verified. Local Preview cannot send real emails.'**
  String get profileEmailUnverifiedLocal;

  /// No description provided for @profileRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get profileRefresh;

  /// No description provided for @profileVerifyEmail.
  ///
  /// In en, this message translates to:
  /// **'Verify Email'**
  String get profileVerifyEmail;

  /// No description provided for @profileCopyUid.
  ///
  /// In en, this message translates to:
  /// **'Copy Account UID'**
  String get profileCopyUid;

  /// No description provided for @profileUidCopied.
  ///
  /// In en, this message translates to:
  /// **'UID copied to clipboard.'**
  String get profileUidCopied;

  /// No description provided for @profileProTitle.
  ///
  /// In en, this message translates to:
  /// **'SpendWise Pro'**
  String get profileProTitle;

  /// No description provided for @profileProActive.
  ///
  /// In en, this message translates to:
  /// **'Active. Tap to view your benefits.'**
  String get profileProActive;

  /// No description provided for @profileProPromo.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup, budget alerts, exports, and goals from RM 5.90/month.'**
  String get profileProPromo;

  /// No description provided for @profileSyncSection.
  ///
  /// In en, this message translates to:
  /// **'Cloud Backup & Sync'**
  String get profileSyncSection;

  /// No description provided for @profileBackendLabel.
  ///
  /// In en, this message translates to:
  /// **'Backend'**
  String get profileBackendLabel;

  /// No description provided for @profileBackendFirestore.
  ///
  /// In en, this message translates to:
  /// **'Cloud Firestore'**
  String get profileBackendFirestore;

  /// No description provided for @profileBackendLocalDemo.
  ///
  /// In en, this message translates to:
  /// **'Local Demo Sync'**
  String get profileBackendLocalDemo;

  /// No description provided for @profileLastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced'**
  String get profileLastSynced;

  /// No description provided for @profileSyncThumbsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync Compact Receipt Thumbnails (<150 KB)'**
  String get profileSyncThumbsTitle;

  /// No description provided for @profileSyncThumbsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Uploads only small previews; full receipt photos never leave this device.'**
  String get profileSyncThumbsSubtitle;

  /// No description provided for @profileSyncHintPro.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup is a Pro feature. Your records stay on this device.'**
  String get profileSyncHintPro;

  /// No description provided for @profileSyncHintOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Changes are saved here and can sync later.'**
  String get profileSyncHintOffline;

  /// No description provided for @profileSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get profileSyncNow;

  /// No description provided for @profileSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get profileSyncing;

  /// No description provided for @profileExportSection.
  ///
  /// In en, this message translates to:
  /// **'Monthly Report Export'**
  String get profileExportSection;

  /// No description provided for @profileEntriesToExport.
  ///
  /// In en, this message translates to:
  /// **'{entries} to export'**
  String profileEntriesToExport(String entries);

  /// No description provided for @profileExportProOnly.
  ///
  /// In en, this message translates to:
  /// **'PDF and CSV export is a Pro feature.'**
  String get profileExportProOnly;

  /// No description provided for @profileExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get profileExportPdf;

  /// No description provided for @profileExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get profileExportCsv;

  /// No description provided for @profileExportMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Export {month}'**
  String profileExportMonthTitle(String month);

  /// No description provided for @profileExportReady.
  ///
  /// In en, this message translates to:
  /// **'{entries} ready for monthly summary export.'**
  String profileExportReady(String entries);

  /// No description provided for @profileExportPdfBtn.
  ///
  /// In en, this message translates to:
  /// **'Export Monthly PDF'**
  String get profileExportPdfBtn;

  /// No description provided for @profileExportCsvBtn.
  ///
  /// In en, this message translates to:
  /// **'Export Monthly CSV'**
  String get profileExportCsvBtn;

  /// No description provided for @profileExportCsvTip.
  ///
  /// In en, this message translates to:
  /// **'Tip: Export CSV if your notes contain non-English characters.'**
  String get profileExportCsvTip;

  /// No description provided for @profileExportLockedBanner.
  ///
  /// In en, this message translates to:
  /// **'One-tap PDF & CSV report export is included in SpendWise Pro (RM 5.90/mo).'**
  String get profileExportLockedBanner;

  /// No description provided for @profilePrefsSection.
  ///
  /// In en, this message translates to:
  /// **'Preferences & Tools'**
  String get profilePrefsSection;

  /// No description provided for @profileDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get profileDarkMode;

  /// No description provided for @profileLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileLanguage;

  /// No description provided for @profileLangSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow System'**
  String get profileLangSystem;

  /// No description provided for @profileLangEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get profileLangEn;

  /// No description provided for @profileLangZh.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get profileLangZh;

  /// No description provided for @profileBaseCurrency.
  ///
  /// In en, this message translates to:
  /// **'Base Currency'**
  String get profileBaseCurrency;

  /// No description provided for @profileCurrencyNote.
  ///
  /// In en, this message translates to:
  /// **'Switching changes display symbols and default entry currency. Existing record amounts are not converted automatically.'**
  String get profileCurrencyNote;

  /// No description provided for @profileFxRates.
  ///
  /// In en, this message translates to:
  /// **'Exchange Rates'**
  String get profileFxRates;

  /// No description provided for @profileFxUpdatedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String profileFxUpdatedAt(String time);

  /// No description provided for @profileFxUsingFallback.
  ///
  /// In en, this message translates to:
  /// **'Built-in reference rates'**
  String get profileFxUsingFallback;

  /// No description provided for @profileManageCategories.
  ///
  /// In en, this message translates to:
  /// **'Manage Categories'**
  String get profileManageCategories;

  /// No description provided for @profileResetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get profileResetPassword;

  /// No description provided for @profileResetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password?'**
  String get profileResetPasswordTitle;

  /// No description provided for @profileResetPasswordMsg.
  ///
  /// In en, this message translates to:
  /// **'Send a password reset link to {email}? Check your Spam/Junk folder if it does not arrive.'**
  String profileResetPasswordMsg(String email);

  /// No description provided for @profileDemoTools.
  ///
  /// In en, this message translates to:
  /// **'Demo Data Tools'**
  String get profileDemoTools;

  /// No description provided for @profileLoadDemo.
  ///
  /// In en, this message translates to:
  /// **'Load Demo'**
  String get profileLoadDemo;

  /// No description provided for @profileClearData.
  ///
  /// In en, this message translates to:
  /// **'Clear Data'**
  String get profileClearData;

  /// No description provided for @profileLoadDemoTitle.
  ///
  /// In en, this message translates to:
  /// **'Load demo data?'**
  String get profileLoadDemoTitle;

  /// No description provided for @profileLoadDemoMsg.
  ///
  /// In en, this message translates to:
  /// **'Sample student transactions, budgets, and a savings goal will be added to this account.'**
  String get profileLoadDemoMsg;

  /// No description provided for @profileClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all records?'**
  String get profileClearTitle;

  /// No description provided for @profileClearMsg.
  ///
  /// In en, this message translates to:
  /// **'This removes every transaction, budget, and goal in this account, including ones you added yourself.'**
  String get profileClearMsg;

  /// No description provided for @profileClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear Records'**
  String get profileClearConfirm;

  /// No description provided for @profileSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get profileSignOut;

  /// No description provided for @profileSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get profileSignOutTitle;

  /// No description provided for @profileSignOutMsg.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again to see your records.'**
  String get profileSignOutMsg;

  /// No description provided for @profileNameUpdated.
  ///
  /// In en, this message translates to:
  /// **'Display name updated.'**
  String get profileNameUpdated;

  /// No description provided for @profileVerifySentCloud.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent.'**
  String get profileVerifySentCloud;

  /// No description provided for @profileVerifySentLocal.
  ///
  /// In en, this message translates to:
  /// **'Local Preview: email verification simulated.'**
  String get profileVerifySentLocal;

  /// No description provided for @profileVerifiedSynced.
  ///
  /// In en, this message translates to:
  /// **'Email verified and synced to cloud!'**
  String get profileVerifiedSynced;

  /// No description provided for @profileVerifiedOffline.
  ///
  /// In en, this message translates to:
  /// **'Email verified locally, but cloud sync failed ({error}). Will retry when online.'**
  String profileVerifiedOffline(String error);

  /// No description provided for @profileStillUnverified.
  ///
  /// In en, this message translates to:
  /// **'Still unverified. Check your inbox or Spam folder, click the link, then tap Refresh.'**
  String get profileStillUnverified;

  /// No description provided for @profileAllCleared.
  ///
  /// In en, this message translates to:
  /// **'All account records cleared.'**
  String get profileAllCleared;

  /// No description provided for @profileAllClearedSynced.
  ///
  /// In en, this message translates to:
  /// **'All account records cleared and synced to cloud.'**
  String get profileAllClearedSynced;

  /// No description provided for @profileAllClearedSyncPending.
  ///
  /// In en, this message translates to:
  /// **'Cleared locally, but cloud sync failed ({reason}). Tap Sync Now when online.'**
  String profileAllClearedSyncPending(String reason);

  /// No description provided for @profilePdfShared.
  ///
  /// In en, this message translates to:
  /// **'Monthly PDF report shared.'**
  String get profilePdfShared;

  /// No description provided for @profileCsvShared.
  ///
  /// In en, this message translates to:
  /// **'Monthly CSV report shared.'**
  String get profileCsvShared;

  /// No description provided for @proTitle.
  ///
  /// In en, this message translates to:
  /// **'SpendWise Pro'**
  String get proTitle;

  /// No description provided for @proPlanLabel.
  ///
  /// In en, this message translates to:
  /// **'Pro plan'**
  String get proPlanLabel;

  /// No description provided for @proFreeLabel.
  ///
  /// In en, this message translates to:
  /// **'Free plan'**
  String get proFreeLabel;

  /// No description provided for @proHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay ahead of your budget'**
  String get proHeroTitle;

  /// No description provided for @proHeroBody.
  ///
  /// In en, this message translates to:
  /// **'Get an alert at 80% and 100%, back up your records and share reports for club claims.'**
  String get proHeroBody;

  /// No description provided for @proDemoNotice.
  ///
  /// In en, this message translates to:
  /// **'Academic Demo Mode — In-App Switch (No Real Payment)'**
  String get proDemoNotice;

  /// No description provided for @proYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly · Save 30%'**
  String get proYearly;

  /// No description provided for @proMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get proMonthly;

  /// No description provided for @proYearlySub.
  ///
  /// In en, this message translates to:
  /// **'RM 4.16/mo equivalent · Save RM 20.90 a year'**
  String get proYearlySub;

  /// No description provided for @proMonthlySub.
  ///
  /// In en, this message translates to:
  /// **'RM 5.90 each month · RM 70.80 over 12 months'**
  String get proMonthlySub;

  /// No description provided for @proCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare plans'**
  String get proCompareTitle;

  /// No description provided for @proFeatCore.
  ///
  /// In en, this message translates to:
  /// **'5 Core Functions & Offline SQLite'**
  String get proFeatCore;

  /// No description provided for @proFeatCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera Receipt Capture & Compression'**
  String get proFeatCamera;

  /// No description provided for @proFeatCharts.
  ///
  /// In en, this message translates to:
  /// **'Basic Monthly Charts & Summaries'**
  String get proFeatCharts;

  /// No description provided for @proFeatSync.
  ///
  /// In en, this message translates to:
  /// **'Firebase Cloud Backup & Multi-Device Sync'**
  String get proFeatSync;

  /// No description provided for @proFeatThumb.
  ///
  /// In en, this message translates to:
  /// **'Optional Compact Cloud Receipt Thumbnails (<150 KB)'**
  String get proFeatThumb;

  /// No description provided for @proFeatAlerts.
  ///
  /// In en, this message translates to:
  /// **'Instant 80% / 100% Budget-Limit Alerts'**
  String get proFeatAlerts;

  /// No description provided for @proFeatExport.
  ///
  /// In en, this message translates to:
  /// **'One-Tap Monthly PDF & CSV Report Export'**
  String get proFeatExport;

  /// No description provided for @proFeatGoals.
  ///
  /// In en, this message translates to:
  /// **'Custom Savings Goals & Top-Ups'**
  String get proFeatGoals;

  /// No description provided for @proFooterNote.
  ///
  /// In en, this message translates to:
  /// **'Priced for Malaysian students — less than one campus drink per month, zero ads, no bank login required.'**
  String get proFooterNote;

  /// No description provided for @proSwitchToFree.
  ///
  /// In en, this message translates to:
  /// **'Switch Back to Free (Demo)'**
  String get proSwitchToFree;

  /// No description provided for @proActivateDemo.
  ///
  /// In en, this message translates to:
  /// **'Activate Pro (Demo)'**
  String get proActivateDemo;

  /// No description provided for @receiptViewerDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptViewerDefaultTitle;

  /// No description provided for @receiptViewerClose.
  ///
  /// In en, this message translates to:
  /// **'Close receipt viewer'**
  String get receiptViewerClose;

  /// No description provided for @receiptViewerLocalOriginal.
  ///
  /// In en, this message translates to:
  /// **'Local Original'**
  String get receiptViewerLocalOriginal;

  /// No description provided for @receiptViewerCloudThumb.
  ///
  /// In en, this message translates to:
  /// **'Compact Cloud Thumbnail'**
  String get receiptViewerCloudThumb;

  /// No description provided for @receiptViewerDeviceOnly.
  ///
  /// In en, this message translates to:
  /// **'Device Only'**
  String get receiptViewerDeviceOnly;

  /// No description provided for @receiptViewerZoomHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch to zoom (1.0x–4.5x) · Drag to pan'**
  String get receiptViewerZoomHint;

  /// No description provided for @receiptViewerUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt image is stored on the original device only.'**
  String get receiptViewerUnavailableTitle;

  /// No description provided for @receiptViewerUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Full receipt photos remain private on the device where they were captured. Enable Pro thumbnail sync in Profile to preview compact receipts across devices.'**
  String get receiptViewerUnavailableBody;

  /// No description provided for @commonUltraBadge.
  ///
  /// In en, this message translates to:
  /// **'ULTRA'**
  String get commonUltraBadge;

  /// No description provided for @planFreeName.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get planFreeName;

  /// No description provided for @planProName.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get planProName;

  /// No description provided for @planUltraName.
  ///
  /// In en, this message translates to:
  /// **'Ultra'**
  String get planUltraName;

  /// No description provided for @plansTitle.
  ///
  /// In en, this message translates to:
  /// **'SpendWise Plans'**
  String get plansTitle;

  /// No description provided for @plansHeroBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the plan that fits your campus life — core budgeting stays free forever.'**
  String get plansHeroBody;

  /// No description provided for @plansActiveTier.
  ///
  /// In en, this message translates to:
  /// **'Active: {tier}'**
  String plansActiveTier(String tier);

  /// No description provided for @plansProPriceMo.
  ///
  /// In en, this message translates to:
  /// **'RM 5.90/mo'**
  String get plansProPriceMo;

  /// No description provided for @plansProPriceYr.
  ///
  /// In en, this message translates to:
  /// **'RM 49.90/yr'**
  String get plansProPriceYr;

  /// No description provided for @plansUltraPriceMo.
  ///
  /// In en, this message translates to:
  /// **'RM 9.90/mo'**
  String get plansUltraPriceMo;

  /// No description provided for @plansUltraPriceYr.
  ///
  /// In en, this message translates to:
  /// **'RM 89.90/yr'**
  String get plansUltraPriceYr;

  /// No description provided for @plansSwitchToTier.
  ///
  /// In en, this message translates to:
  /// **'Active: {tier}'**
  String plansSwitchToTier(String tier);

  /// No description provided for @plansFeatCloudSync.
  ///
  /// In en, this message translates to:
  /// **'Cloud Backup & Sync'**
  String get plansFeatCloudSync;

  /// No description provided for @plansFeatCsv.
  ///
  /// In en, this message translates to:
  /// **'Monthly CSV Export'**
  String get plansFeatCsv;

  /// No description provided for @plansFeatPdf.
  ///
  /// In en, this message translates to:
  /// **'Monthly PDF Report'**
  String get plansFeatPdf;

  /// No description provided for @plansFeatGoals.
  ///
  /// In en, this message translates to:
  /// **'Savings Goals'**
  String get plansFeatGoals;

  /// No description provided for @plansFeatAiChat.
  ///
  /// In en, this message translates to:
  /// **'AI Financial Advisor'**
  String get plansFeatAiChat;

  /// No description provided for @plansFeatAiScan.
  ///
  /// In en, this message translates to:
  /// **'AI Receipt Auto-Fill'**
  String get plansFeatAiScan;

  /// No description provided for @plansFeatAlerts.
  ///
  /// In en, this message translates to:
  /// **'80% / 100% Budget Alerts'**
  String get plansFeatAlerts;

  /// No description provided for @plansFeatThumb.
  ///
  /// In en, this message translates to:
  /// **'Cloud Receipt Thumbnails'**
  String get plansFeatThumb;

  /// No description provided for @plansFooter3Tier.
  ///
  /// In en, this message translates to:
  /// **'Free stays practical for daily campus tracking. Pro & Ultra unlock cloud scale and Gemini 3.5 Flash Lite AI — no bank login required.'**
  String get plansFooter3Tier;

  /// No description provided for @syncQuotaLabel.
  ///
  /// In en, this message translates to:
  /// **'Free cloud sync quota: {used} / {max} records'**
  String syncQuotaLabel(int used, int max);

  /// No description provided for @syncQuotaExceeded.
  ///
  /// In en, this message translates to:
  /// **'Free sync supports up to {max} records ({used}/{max}). Upgrade to Pro for unlimited cloud sync.'**
  String syncQuotaExceeded(int used, int max);

  /// No description provided for @syncFreeHint.
  ///
  /// In en, this message translates to:
  /// **'Free plan includes up to 50 cloud-synced records (thumbnails are Pro+).'**
  String get syncFreeHint;

  /// No description provided for @exportPdfProOnly.
  ///
  /// In en, this message translates to:
  /// **'PDF export requires Pro or Ultra. CSV export is free for all plans!'**
  String get exportPdfProOnly;

  /// No description provided for @exportPdfLockedShort.
  ///
  /// In en, this message translates to:
  /// **'PDF requires Pro/Ultra'**
  String get exportPdfLockedShort;

  /// No description provided for @goalsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings Goals'**
  String get goalsSectionTitle;

  /// No description provided for @goalsQuotaCount.
  ///
  /// In en, this message translates to:
  /// **'{used}/{max}'**
  String goalsQuotaCount(int used, int max);

  /// No description provided for @goalsLimitReachedTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal limit reached'**
  String get goalsLimitReachedTitle;

  /// No description provided for @goalsLimitReachedBody.
  ///
  /// In en, this message translates to:
  /// **'Your {tier} plan allows up to {max} savings goal(s). Upgrade to Pro (5) or Ultra (unlimited) to add more.'**
  String goalsLimitReachedBody(String tier, int max);

  /// No description provided for @goalsUpgradeBtn.
  ///
  /// In en, this message translates to:
  /// **'View Plans'**
  String get goalsUpgradeBtn;

  /// No description provided for @aiTitle.
  ///
  /// In en, this message translates to:
  /// **'SpendWise AI'**
  String get aiTitle;

  /// No description provided for @aiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask anything about your budget, spending, or savings goals.'**
  String get aiSubtitle;

  /// No description provided for @aiHomeCardTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Financial Advisor'**
  String get aiHomeCardTitle;

  /// No description provided for @aiHomeCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask about your spending, budgets, or saving tips'**
  String get aiHomeCardSubtitle;

  /// No description provided for @aiProfileTileTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Financial Advisor'**
  String get aiProfileTileTitle;

  /// No description provided for @aiProfileTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Chat {chat} · Scan {scan}'**
  String aiProfileTileSubtitle(String chat, String scan);

  /// No description provided for @aiInputHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about your spending or budget...'**
  String get aiInputHint;

  /// No description provided for @aiPromptSpend.
  ///
  /// In en, this message translates to:
  /// **'How much did I spend this month?'**
  String get aiPromptSpend;

  /// No description provided for @aiPromptTop.
  ///
  /// In en, this message translates to:
  /// **'What is my top spending category?'**
  String get aiPromptTop;

  /// No description provided for @aiPromptBudget.
  ///
  /// In en, this message translates to:
  /// **'How much budget is left?'**
  String get aiPromptBudget;

  /// No description provided for @aiPromptSave.
  ///
  /// In en, this message translates to:
  /// **'Give me a practical saving tip'**
  String get aiPromptSave;

  /// No description provided for @aiBadgeGemini.
  ///
  /// In en, this message translates to:
  /// **'Gemini 3.5 Flash Lite'**
  String get aiBadgeGemini;

  /// No description provided for @aiBadgeOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline Smart Mode'**
  String get aiBadgeOffline;

  /// No description provided for @aiQuotaExhaustedTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly AI quota reached'**
  String get aiQuotaExhaustedTitle;

  /// No description provided for @aiQuotaExhaustedChat.
  ///
  /// In en, this message translates to:
  /// **'You used all monthly AI chat queries on your current plan. Upgrade for more or unlimited queries.'**
  String get aiQuotaExhaustedChat;

  /// No description provided for @aiQuotaExhaustedScan.
  ///
  /// In en, this message translates to:
  /// **'You used all monthly AI receipt scans on your current plan. Upgrade for more or unlimited scans.'**
  String get aiQuotaExhaustedScan;

  /// No description provided for @aiByokTooltip.
  ///
  /// In en, this message translates to:
  /// **'Gemini API Key settings'**
  String get aiByokTooltip;

  /// No description provided for @aiByokTitle.
  ///
  /// In en, this message translates to:
  /// **'Gemini API Key (Optional)'**
  String get aiByokTitle;

  /// No description provided for @aiByokDesc.
  ///
  /// In en, this message translates to:
  /// **'Use your own Google AI Studio key for Gemini 3.5 Flash Lite chat and receipt scanning. Stored privately on this device. Leave blank to use the built-in key or Offline Smart Mode.'**
  String get aiByokDesc;

  /// No description provided for @aiByokLabel.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get aiByokLabel;

  /// No description provided for @aiByokHint.
  ///
  /// In en, this message translates to:
  /// **'AQ... / AIza...'**
  String get aiByokHint;

  /// No description provided for @aiByokSaved.
  ///
  /// In en, this message translates to:
  /// **'Gemini API key saved.'**
  String get aiByokSaved;

  /// No description provided for @aiByokCleared.
  ///
  /// In en, this message translates to:
  /// **'Custom API key cleared.'**
  String get aiByokCleared;

  /// No description provided for @aiReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read reply aloud'**
  String get aiReadAloud;

  /// No description provided for @aiThinking.
  ///
  /// In en, this message translates to:
  /// **'Analyzing your ledger...'**
  String get aiThinking;

  /// No description provided for @aiScanBtn.
  ///
  /// In en, this message translates to:
  /// **'AI Scan & Auto-Fill'**
  String get aiScanBtn;

  /// No description provided for @aiScanScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning receipt...'**
  String get aiScanScanning;

  /// No description provided for @aiScanConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply scanned receipt?'**
  String get aiScanConfirmTitle;

  /// No description provided for @aiScanConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Review the details extracted by Gemini AI before filling the form.'**
  String get aiScanConfirmBody;

  /// No description provided for @aiScanApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get aiScanApply;

  /// No description provided for @aiScanFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get aiScanFieldAmount;

  /// No description provided for @aiScanFieldCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get aiScanFieldCurrency;

  /// No description provided for @aiScanFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get aiScanFieldDate;

  /// No description provided for @aiScanFieldNote.
  ///
  /// In en, this message translates to:
  /// **'Merchant / Note'**
  String get aiScanFieldNote;

  /// No description provided for @aiScanFieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get aiScanFieldCategory;

  /// No description provided for @aiScanNoKey.
  ///
  /// In en, this message translates to:
  /// **'No Gemini API key configured. Add your free key in SpendWise AI settings to scan receipts.'**
  String get aiScanNoKey;

  /// No description provided for @aiScanFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read this receipt automatically ({reason}). You can enter the amount manually.'**
  String aiScanFailed(String reason);

  /// No description provided for @aiScanApplied.
  ///
  /// In en, this message translates to:
  /// **'Receipt details applied. Please verify before saving.'**
  String get aiScanApplied;

  /// No description provided for @toolsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Student Tools'**
  String get toolsSectionTitle;

  /// No description provided for @plansFeatRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring Bills & Subs'**
  String get plansFeatRecurring;

  /// No description provided for @plansFeatAnomalyAi.
  ///
  /// In en, this message translates to:
  /// **'Ultra AI Anomaly Diagnosis'**
  String get plansFeatAnomalyAi;

  /// No description provided for @splitterTitle.
  ///
  /// In en, this message translates to:
  /// **'Makan Bill Splitter'**
  String get splitterTitle;

  /// No description provided for @splitterVenueLabel.
  ///
  /// In en, this message translates to:
  /// **'Meal / Restaurant (optional)'**
  String get splitterVenueLabel;

  /// No description provided for @splitterVenueHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Mamak Supper, Kafe UPM'**
  String get splitterVenueHint;

  /// No description provided for @splitterModeEqual.
  ///
  /// In en, this message translates to:
  /// **'Equal'**
  String get splitterModeEqual;

  /// No description provided for @splitterModeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get splitterModeCustom;

  /// No description provided for @splitterSc10.
  ///
  /// In en, this message translates to:
  /// **'Service Charge 10%'**
  String get splitterSc10;

  /// No description provided for @splitterSst6.
  ///
  /// In en, this message translates to:
  /// **'SST 6%'**
  String get splitterSst6;

  /// No description provided for @splitterTotalBillLabel.
  ///
  /// In en, this message translates to:
  /// **'Bill Subtotal ({code})'**
  String splitterTotalBillLabel(String code);

  /// No description provided for @splitterPeopleCount.
  ///
  /// In en, this message translates to:
  /// **'Diners: {count}'**
  String splitterPeopleCount(int count);

  /// No description provided for @splitterAddPerson.
  ///
  /// In en, this message translates to:
  /// **'Add Person'**
  String get splitterAddPerson;

  /// No description provided for @splitterMeDefault.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get splitterMeDefault;

  /// No description provided for @splitterFriendDefault.
  ///
  /// In en, this message translates to:
  /// **'Friend {index}'**
  String splitterFriendDefault(int index);

  /// No description provided for @splitterSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get splitterSubtotal;

  /// No description provided for @splitterGrandTotal.
  ///
  /// In en, this message translates to:
  /// **'Grand Total'**
  String get splitterGrandTotal;

  /// No description provided for @splitterBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Per-Person Breakdown'**
  String get splitterBreakdownTitle;

  /// No description provided for @splitterSelectMyShare.
  ///
  /// In en, this message translates to:
  /// **'Tap your row to log your share'**
  String get splitterSelectMyShare;

  /// No description provided for @splitterCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get splitterCopy;

  /// No description provided for @splitterShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get splitterShare;

  /// No description provided for @splitterLogMyShare.
  ///
  /// In en, this message translates to:
  /// **'Log My Share'**
  String get splitterLogMyShare;

  /// No description provided for @splitterCopied.
  ///
  /// In en, this message translates to:
  /// **'Split summary copied to clipboard.'**
  String get splitterCopied;

  /// No description provided for @splitterNotePrefix.
  ///
  /// In en, this message translates to:
  /// **'Split bill'**
  String get splitterNotePrefix;

  /// No description provided for @splitterZeroWarning.
  ///
  /// In en, this message translates to:
  /// **'Enter a bill amount greater than 0 first.'**
  String get splitterZeroWarning;

  /// No description provided for @recurringTitle.
  ///
  /// In en, this message translates to:
  /// **'Recurring Bills'**
  String get recurringTitle;

  /// No description provided for @recurringShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get recurringShortTitle;

  /// No description provided for @recurringNewBtn.
  ///
  /// In en, this message translates to:
  /// **'Add Bill'**
  String get recurringNewBtn;

  /// No description provided for @recurringEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Recurring Bill'**
  String get recurringEditTitle;

  /// No description provided for @recurringNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Recurring Bill'**
  String get recurringNewTitle;

  /// No description provided for @recurringTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get recurringTitleLabel;

  /// No description provided for @recurringTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Hostel WiFi, Spotify, Mobile Plan'**
  String get recurringTitleHint;

  /// No description provided for @recurringTitleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title.'**
  String get recurringTitleEmpty;

  /// No description provided for @recurringFreqLabel.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get recurringFreqLabel;

  /// No description provided for @recurringWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get recurringWeekly;

  /// No description provided for @recurringMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get recurringMonthly;

  /// No description provided for @recurringDueDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Next due: {date}'**
  String recurringDueDateLabel(String date);

  /// No description provided for @recurringEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No recurring bills yet'**
  String get recurringEmptyTitle;

  /// No description provided for @recurringEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track hostel rent, mobile plans, or subscriptions and mark them paid in one tap.'**
  String get recurringEmptySubtitle;

  /// No description provided for @recurringDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get recurringDueToday;

  /// No description provided for @recurringOverdue.
  ///
  /// In en, this message translates to:
  /// **'{days}d overdue'**
  String recurringOverdue(int days);

  /// No description provided for @recurringDueIn.
  ///
  /// In en, this message translates to:
  /// **'In {days}d'**
  String recurringDueIn(int days);

  /// No description provided for @recurringPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get recurringPaused;

  /// No description provided for @recurringMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark Paid'**
  String get recurringMarkPaid;

  /// No description provided for @recurringPaidMsg.
  ///
  /// In en, this message translates to:
  /// **'Logged \"{title}\" ({amount}) and moved to next due date.'**
  String recurringPaidMsg(String title, String amount);

  /// No description provided for @recurringDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete recurring bill?'**
  String get recurringDeleteTitle;

  /// No description provided for @recurringDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{title}\" from your recurring schedule?'**
  String recurringDeleteBody(String title);

  /// No description provided for @recurringLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Recurring bill limit reached'**
  String get recurringLimitTitle;

  /// No description provided for @recurringLimitBody.
  ///
  /// In en, this message translates to:
  /// **'Your Free plan supports up to {max} recurring bills. Upgrade to Pro or Ultra for unlimited bills.'**
  String recurringLimitBody(int max);

  /// No description provided for @recurringBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bill due within 7 days} other{{count} bills due within 7 days}}'**
  String recurringBannerTitle(int count);

  /// No description provided for @recurringQuickPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get recurringQuickPay;

  /// No description provided for @healthTitle.
  ///
  /// In en, this message translates to:
  /// **'Financial Health'**
  String get healthTitle;

  /// No description provided for @healthCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Score & Forecast'**
  String get healthCardTitle;

  /// No description provided for @healthGradeLabel.
  ///
  /// In en, this message translates to:
  /// **'Grade {grade}'**
  String healthGradeLabel(String grade);

  /// No description provided for @healthForecastTitle.
  ///
  /// In en, this message translates to:
  /// **'Month-End Burn Forecast'**
  String get healthForecastTitle;

  /// No description provided for @healthSpentSoFar.
  ///
  /// In en, this message translates to:
  /// **'Spent so far'**
  String get healthSpentSoFar;

  /// No description provided for @healthDailyBurn.
  ///
  /// In en, this message translates to:
  /// **'Daily burn'**
  String get healthDailyBurn;

  /// No description provided for @healthProjectedEnd.
  ///
  /// In en, this message translates to:
  /// **'Projected end'**
  String get healthProjectedEnd;

  /// No description provided for @healthDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days}d left'**
  String healthDaysLeft(int days);

  /// No description provided for @healthPaceOk.
  ///
  /// In en, this message translates to:
  /// **'On pace'**
  String get healthPaceOk;

  /// No description provided for @healthPaceOver.
  ///
  /// In en, this message translates to:
  /// **'Over pace'**
  String get healthPaceOver;

  /// No description provided for @healthBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'4-Factor Breakdown'**
  String get healthBreakdownTitle;

  /// No description provided for @healthFactorSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings Rate'**
  String get healthFactorSavings;

  /// No description provided for @healthFactorBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget Discipline'**
  String get healthFactorBudget;

  /// No description provided for @healthFactorPace.
  ///
  /// In en, this message translates to:
  /// **'Spending Pace'**
  String get healthFactorPace;

  /// No description provided for @healthFactorConsistency.
  ///
  /// In en, this message translates to:
  /// **'Tracking Habits'**
  String get healthFactorConsistency;

  /// No description provided for @healthAnomaliesTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending Signals'**
  String get healthAnomaliesTitle;

  /// No description provided for @healthNoAnomalies.
  ///
  /// In en, this message translates to:
  /// **'No unusual spikes detected this month.'**
  String get healthNoAnomalies;

  /// No description provided for @healthUltraTitle.
  ///
  /// In en, this message translates to:
  /// **'Ultra AI Anomaly Diagnosis'**
  String get healthUltraTitle;

  /// No description provided for @healthUltraDesc.
  ///
  /// In en, this message translates to:
  /// **'Get a tailored diagnosis of unusual spending spikes and a practical action plan powered by Gemini 3.5 Flash Lite.'**
  String get healthUltraDesc;

  /// No description provided for @healthUltraBtn.
  ///
  /// In en, this message translates to:
  /// **'Run AI Diagnosis'**
  String get healthUltraBtn;

  /// No description provided for @healthUltraRunning.
  ///
  /// In en, this message translates to:
  /// **'Diagnosing...'**
  String get healthUltraRunning;

  /// No description provided for @healthUltraLocked.
  ///
  /// In en, this message translates to:
  /// **'Deep AI anomaly diagnosis is exclusive to SpendWise Ultra (RM 9.90/mo).'**
  String get healthUltraLocked;

  /// No description provided for @syncNever.
  ///
  /// In en, this message translates to:
  /// **'Never synced'**
  String get syncNever;

  /// No description provided for @syncUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Already up to date.'**
  String get syncUpToDate;

  /// No description provided for @syncChangedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Synced 1 change.} other{Synced {count} changes.}}'**
  String syncChangedCount(int count);

  /// No description provided for @syncTimeout.
  ///
  /// In en, this message translates to:
  /// **'Sync timed out. Your data is safely saved on this device — check your connection and try again.'**
  String get syncTimeout;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline mode: your changes are saved locally and will sync when online.'**
  String get syncOffline;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync failed. Please try again.'**
  String get syncFailed;

  /// No description provided for @syncFreeQuotaReached.
  ///
  /// In en, this message translates to:
  /// **'Free cloud sync supports up to {max} active transactions (currently {used}/{max}). Upgrade to Pro for unlimited cloud sync.'**
  String syncFreeQuotaReached(int used, int max);

  /// No description provided for @receiptAttachedMsg.
  ///
  /// In en, this message translates to:
  /// **'Receipt attached{size}'**
  String receiptAttachedMsg(String size);

  /// No description provided for @receiptAttachFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to attach receipt image.'**
  String get receiptAttachFailed;

  /// No description provided for @receiptCamPermDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is permanently denied.'**
  String get receiptCamPermDenied;

  /// No description provided for @exportFailedMsg.
  ///
  /// In en, this message translates to:
  /// **'{kind} export failed: {error}'**
  String exportFailedMsg(String kind, String error);

  /// No description provided for @authErrInvalidCredential.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password. Please check your credentials.'**
  String get authErrInvalidCredential;

  /// No description provided for @authErrUserNotFound.
  ///
  /// In en, this message translates to:
  /// **'No account found with this email.'**
  String get authErrUserNotFound;

  /// No description provided for @authErrWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password. Please try again.'**
  String get authErrWrongPassword;

  /// No description provided for @authErrEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Please sign in instead.'**
  String get authErrEmailInUse;

  /// No description provided for @authErrWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password is too weak. Use at least 6 characters.'**
  String get authErrWeakPassword;

  /// No description provided for @authErrTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get authErrTooManyRequests;

  /// No description provided for @authErrNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network error. Please check your internet connection.'**
  String get authErrNetwork;

  /// No description provided for @hubAiShort.
  ///
  /// In en, this message translates to:
  /// **'AI Advisor'**
  String get hubAiShort;

  /// No description provided for @hubHealthShort.
  ///
  /// In en, this message translates to:
  /// **'Health Score'**
  String get hubHealthShort;

  /// No description provided for @hubSplitShort.
  ///
  /// In en, this message translates to:
  /// **'Split Bill'**
  String get hubSplitShort;

  /// No description provided for @hubBillsShort.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get hubBillsShort;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsCatAccount.
  ///
  /// In en, this message translates to:
  /// **'Account & Security'**
  String get settingsCatAccount;

  /// No description provided for @settingsCatAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Region'**
  String get settingsCatAppearance;

  /// No description provided for @settingsCatSync.
  ///
  /// In en, this message translates to:
  /// **'Ledger & Cloud Sync'**
  String get settingsCatSync;

  /// No description provided for @settingsCatAiReports.
  ///
  /// In en, this message translates to:
  /// **'AI & Reports'**
  String get settingsCatAiReports;

  /// No description provided for @settingsCatDataAbout.
  ///
  /// In en, this message translates to:
  /// **'Data & About'**
  String get settingsCatDataAbout;

  /// No description provided for @settingsAutoSyncGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync group shares'**
  String get settingsAutoSyncGroupTitle;

  /// No description provided for @settingsAutoSyncGroupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically add your share from accepted family/group splits to your personal ledger'**
  String get settingsAutoSyncGroupSubtitle;

  /// No description provided for @settingsAiByokTitle.
  ///
  /// In en, this message translates to:
  /// **'Gemini API Key (Personal)'**
  String get settingsAiByokTitle;

  /// No description provided for @settingsAiByokConfigured.
  ///
  /// In en, this message translates to:
  /// **'Custom key saved on this device'**
  String get settingsAiByokConfigured;

  /// No description provided for @settingsAiByokNotSet.
  ///
  /// In en, this message translates to:
  /// **'Using built-in / offline fallback'**
  String get settingsAiByokNotSet;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About SpendWise'**
  String get settingsAboutTitle;

  /// No description provided for @settingsAboutDesc.
  ///
  /// In en, this message translates to:
  /// **'Offline-first student finance tracker built with Flutter, SQLite, Firebase Auth & Cloud Firestore (UPM SSW3401 Group 2).'**
  String get settingsAboutDesc;

  /// No description provided for @profileToolsSection.
  ///
  /// In en, this message translates to:
  /// **'Smart Tools'**
  String get profileToolsSection;

  /// No description provided for @profileSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Account, theme, currency, cloud sync & exports'**
  String get profileSettingsSubtitle;

  /// No description provided for @profileFamilyPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Family & Circles'**
  String get profileFamilyPlaceholderTitle;

  /// No description provided for @dashHealthPill.
  ///
  /// In en, this message translates to:
  /// **'Health {score}/100'**
  String dashHealthPill(int score);

  /// No description provided for @dashQuickSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get dashQuickSplit;

  /// No description provided for @groupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Family & Circles'**
  String get groupsTitle;

  /// No description provided for @groupsCreateBtn.
  ///
  /// In en, this message translates to:
  /// **'Create Group'**
  String get groupsCreateBtn;

  /// No description provided for @groupsJoinCodeBtn.
  ///
  /// In en, this message translates to:
  /// **'Join by Code'**
  String get groupsJoinCodeBtn;

  /// No description provided for @groupsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No groups yet'**
  String get groupsEmptyTitle;

  /// No description provided for @groupsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a family/roommate circle or join with a 6-character code to split bills and sync shares in one tap.'**
  String get groupsEmptySubtitle;

  /// No description provided for @groupsPendingInvites.
  ///
  /// In en, this message translates to:
  /// **'Pending Invites ({count})'**
  String groupsPendingInvites(int count);

  /// No description provided for @groupsInviteFrom.
  ///
  /// In en, this message translates to:
  /// **'Invited by {name}'**
  String groupsInviteFrom(String name);

  /// No description provided for @groupsAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get groupsAccept;

  /// No description provided for @groupsDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get groupsDecline;

  /// No description provided for @groupsTypeFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get groupsTypeFamily;

  /// No description provided for @groupsTypeRoommates.
  ///
  /// In en, this message translates to:
  /// **'Roommates'**
  String get groupsTypeRoommates;

  /// No description provided for @groupsTypeFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get groupsTypeFriends;

  /// No description provided for @groupsNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Group Name'**
  String get groupsNameLabel;

  /// No description provided for @groupsNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Block A Housemates'**
  String get groupsNameHint;

  /// No description provided for @groupsMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String groupsMemberCount(int count);

  /// No description provided for @groupsUnsyncedBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} to sync'**
  String groupsUnsyncedBadge(int count);

  /// No description provided for @groupsCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite Code'**
  String get groupsCodeLabel;

  /// No description provided for @groupsCodeHint.
  ///
  /// In en, this message translates to:
  /// **'6-character code'**
  String get groupsCodeHint;

  /// No description provided for @groupsCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite code copied'**
  String get groupsCodeCopied;

  /// No description provided for @groupsCodeRegenerated.
  ///
  /// In en, this message translates to:
  /// **'New invite code generated'**
  String get groupsCodeRegenerated;

  /// No description provided for @groupsCodeLookup.
  ///
  /// In en, this message translates to:
  /// **'Look Up'**
  String get groupsCodeLookup;

  /// No description provided for @groupsCodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No group found for that code.'**
  String get groupsCodeNotFound;

  /// No description provided for @groupsConfirmJoin.
  ///
  /// In en, this message translates to:
  /// **'Join {name}?'**
  String groupsConfirmJoin(String name);

  /// No description provided for @groupsOwnerLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner: {name}'**
  String groupsOwnerLabel(String name);

  /// No description provided for @groupsJoinBtn.
  ///
  /// In en, this message translates to:
  /// **'Confirm Join'**
  String get groupsJoinBtn;

  /// No description provided for @groupsInviteFriend.
  ///
  /// In en, this message translates to:
  /// **'Invite Friend'**
  String get groupsInviteFriend;

  /// No description provided for @groupsFriendEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Registered Email'**
  String get groupsFriendEmailLabel;

  /// No description provided for @groupsFriendEmailHint.
  ///
  /// In en, this message translates to:
  /// **'friend@student.upm.edu.my'**
  String get groupsFriendEmailHint;

  /// No description provided for @groupsFriendNotFound.
  ///
  /// In en, this message translates to:
  /// **'No SpendWise account found with this email.'**
  String get groupsFriendNotFound;

  /// No description provided for @groupsFriendFound.
  ///
  /// In en, this message translates to:
  /// **'Found: {name}'**
  String groupsFriendFound(String name);

  /// No description provided for @groupsSendInvite.
  ///
  /// In en, this message translates to:
  /// **'Send Invite'**
  String get groupsSendInvite;

  /// No description provided for @groupsInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent! Waiting for them to accept.'**
  String get groupsInviteSent;

  /// No description provided for @groupsLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave Group'**
  String get groupsLeave;

  /// No description provided for @groupsLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave \"{name}\"? Your personal synced records will remain safely in your ledger.'**
  String groupsLeaveConfirm(String name);

  /// No description provided for @groupsSyncBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} share(s) ready to sync'**
  String groupsSyncBannerTitle(int count);

  /// No description provided for @groupsSyncAllBtn.
  ///
  /// In en, this message translates to:
  /// **'1-Tap Sync'**
  String get groupsSyncAllBtn;

  /// No description provided for @groupsSyncedResult.
  ///
  /// In en, this message translates to:
  /// **'Synced {count} item(s) to your personal ledger.'**
  String groupsSyncedResult(int count);

  /// No description provided for @groupsAlreadySynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get groupsAlreadySynced;

  /// No description provided for @groupsSettlementTitle.
  ///
  /// In en, this message translates to:
  /// **'Settlement Plan'**
  String get groupsSettlementTitle;

  /// No description provided for @groupsTotalSpend.
  ///
  /// In en, this message translates to:
  /// **'Total Group Spend'**
  String get groupsTotalSpend;

  /// No description provided for @groupsAllSettled.
  ///
  /// In en, this message translates to:
  /// **'All settled up!'**
  String get groupsAllSettled;

  /// No description provided for @groupsOwes.
  ///
  /// In en, this message translates to:
  /// **'{from} pays {to}'**
  String groupsOwes(String from, String to);

  /// No description provided for @groupsSharedExpensesTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared Expenses'**
  String get groupsSharedExpensesTitle;

  /// No description provided for @groupsNoExpenses.
  ///
  /// In en, this message translates to:
  /// **'No shared expenses yet. Tap + to add one or send a bill from AA Split.'**
  String get groupsNoExpenses;

  /// No description provided for @groupsPaidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by {name}'**
  String groupsPaidBy(String name);

  /// No description provided for @groupsMyShare.
  ///
  /// In en, this message translates to:
  /// **'My share: {amount}'**
  String groupsMyShare(String amount);

  /// No description provided for @groupsSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get groupsSettled;

  /// No description provided for @groupsMarkSettled.
  ///
  /// In en, this message translates to:
  /// **'Mark settled'**
  String get groupsMarkSettled;

  /// No description provided for @groupsAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get groupsAddExpense;

  /// No description provided for @groupsExpenseTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get groupsExpenseTitleLabel;

  /// No description provided for @groupsExpenseAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Amount'**
  String get groupsExpenseAmountLabel;

  /// No description provided for @groupsSplitAmong.
  ///
  /// In en, this message translates to:
  /// **'Split equally among'**
  String get groupsSplitAmong;

  /// No description provided for @groupsLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Your plan allows up to {limit} group(s). Upgrade to Pro/Ultra for more.'**
  String groupsLimitReached(int limit);

  /// No description provided for @groupsMemberLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Your plan allows up to {limit} members per group.'**
  String groupsMemberLimitReached(int limit);

  /// No description provided for @groupsAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'This friend is already in the group.'**
  String get groupsAlreadyMember;

  /// No description provided for @splitterLinkGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Link Family / Group (Optional)'**
  String get splitterLinkGroupTitle;

  /// No description provided for @splitterNoGroup.
  ///
  /// In en, this message translates to:
  /// **'Standalone'**
  String get splitterNoGroup;

  /// No description provided for @splitterSendToGroupBtn.
  ///
  /// In en, this message translates to:
  /// **'Send to Group (1-Tap Sync)'**
  String get splitterSendToGroupBtn;

  /// No description provided for @splitterSentToGroupMsg.
  ///
  /// In en, this message translates to:
  /// **'Published to {name}! Members can sync their share in 1 tap.'**
  String splitterSentToGroupMsg(String name);

  /// No description provided for @groupsRegenCode.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get groupsRegenCode;

  /// No description provided for @commonCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commonCopy;

  /// No description provided for @groupsPublishFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not publish to group. Check your connection or Firestore rules.'**
  String get groupsPublishFailed;

  /// No description provided for @groupsShareCode.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get groupsShareCode;

  /// No description provided for @groupsShareInviteText.
  ///
  /// In en, this message translates to:
  /// **'Join my SpendWise group \"{name}\"! Enter invite code: {code}'**
  String groupsShareInviteText(String name, String code);

  /// No description provided for @groupsEditGroup.
  ///
  /// In en, this message translates to:
  /// **'Edit Group & Budget'**
  String get groupsEditGroup;

  /// No description provided for @groupsMonthlyBudgetLabel.
  ///
  /// In en, this message translates to:
  /// **'Shared Monthly Budget (optional)'**
  String get groupsMonthlyBudgetLabel;

  /// No description provided for @groupsMonthlyBudgetHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., 800'**
  String get groupsMonthlyBudgetHint;

  /// No description provided for @groupsMonthlyBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Group Budget'**
  String get groupsMonthlyBudgetTitle;

  /// No description provided for @groupsMemberBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Paid by Member'**
  String get groupsMemberBreakdownTitle;

  /// No description provided for @groupsRemoveMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Member?'**
  String get groupsRemoveMemberTitle;

  /// No description provided for @groupsRemoveMemberConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\" from this group?'**
  String groupsRemoveMemberConfirm(String name);

  /// No description provided for @groupsSettleNow.
  ///
  /// In en, this message translates to:
  /// **'Settle'**
  String get groupsSettleNow;

  /// No description provided for @groupsSettleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Record settlement: {from} paid {to} {amount}?'**
  String groupsSettleConfirm(String from, String to, String amount);

  /// No description provided for @groupsSettlementRecord.
  ///
  /// In en, this message translates to:
  /// **'Settlement: {from} → {to}'**
  String groupsSettlementRecord(String from, String to);

  /// No description provided for @groupsReminderCopied.
  ///
  /// In en, this message translates to:
  /// **'Reminder copied'**
  String get groupsReminderCopied;

  /// No description provided for @groupsReminderText.
  ///
  /// In en, this message translates to:
  /// **'Hi {from}, friendly reminder for SpendWise group \"{group}\": please settle {amount} to {to}.'**
  String groupsReminderText(
    String from,
    String group,
    String amount,
    String to,
  );

  /// No description provided for @groupsDeleteExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Shared Expense?'**
  String get groupsDeleteExpenseTitle;

  /// No description provided for @groupsDeleteExpenseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\" from this group?'**
  String groupsDeleteExpenseConfirm(String title);

  /// No description provided for @groupsEditExpense.
  ///
  /// In en, this message translates to:
  /// **'Edit Expense'**
  String get groupsEditExpense;

  /// No description provided for @profileEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get profileEditTitle;

  /// No description provided for @profileBasicInfoSection.
  ///
  /// In en, this message translates to:
  /// **'Basic Info'**
  String get profileBasicInfoSection;

  /// No description provided for @profileBioLabel.
  ///
  /// In en, this message translates to:
  /// **'Bio / Tagline (optional)'**
  String get profileBioLabel;

  /// No description provided for @profileBioHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. UPM Computer Science · Saving for laptop'**
  String get profileBioHint;

  /// No description provided for @profileChangeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change Avatar'**
  String get profileChangeAvatar;

  /// No description provided for @profileAvatarCamera.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get profileAvatarCamera;

  /// No description provided for @profileAvatarGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get profileAvatarGallery;

  /// No description provided for @profileAvatarPresets.
  ///
  /// In en, this message translates to:
  /// **'Preset Avatars'**
  String get profileAvatarPresets;

  /// No description provided for @profileAvatarReset.
  ///
  /// In en, this message translates to:
  /// **'Use Initials'**
  String get profileAvatarReset;

  /// No description provided for @profileAvatarTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Could not process image. Please choose another photo.'**
  String get profileAvatarTooLarge;

  /// No description provided for @profileSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get profileSavedMsg;

  /// No description provided for @profileLedgerToolsSection.
  ///
  /// In en, this message translates to:
  /// **'Ledger Tools'**
  String get profileLedgerToolsSection;

  /// No description provided for @profileExportReports.
  ///
  /// In en, this message translates to:
  /// **'Export Monthly Reports'**
  String get profileExportReports;

  /// No description provided for @profileExportReportsSub.
  ///
  /// In en, this message translates to:
  /// **'PDF & CSV summary for {month}'**
  String profileExportReportsSub(String month);

  /// No description provided for @dashExpandCharts.
  ///
  /// In en, this message translates to:
  /// **'Show Charts'**
  String get dashExpandCharts;

  /// No description provided for @dashCollapseCharts.
  ///
  /// In en, this message translates to:
  /// **'Hide Charts'**
  String get dashCollapseCharts;

  /// No description provided for @historyFiltersTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter Transactions'**
  String get historyFiltersTitle;

  /// No description provided for @historyTimeScope.
  ///
  /// In en, this message translates to:
  /// **'Time Range'**
  String get historyTimeScope;

  /// No description provided for @budgetsRemainingAvail.
  ///
  /// In en, this message translates to:
  /// **'Remaining Available'**
  String get budgetsRemainingAvail;

  /// No description provided for @commonUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get commonUnlimited;

  /// No description provided for @plansPerMonthShort.
  ///
  /// In en, this message translates to:
  /// **'{count}/mo'**
  String plansPerMonthShort(int count);

  /// No description provided for @quotaUnlimitedCalls.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get quotaUnlimitedCalls;

  /// No description provided for @quotaLeftShort.
  ///
  /// In en, this message translates to:
  /// **'{remaining}/{limit} left'**
  String quotaLeftShort(int remaining, int limit);

  /// No description provided for @aiProfileUnlimitedSub.
  ///
  /// In en, this message translates to:
  /// **'Unlimited AI chat & receipt scans'**
  String get aiProfileUnlimitedSub;

  /// No description provided for @aiProfileRemainingSub.
  ///
  /// In en, this message translates to:
  /// **'Left this mo: {chatLeft}/{chatMax} chats · {scanLeft}/{scanMax} scans'**
  String aiProfileRemainingSub(
    int chatLeft,
    int chatMax,
    int scanLeft,
    int scanMax,
  );

  /// No description provided for @settingsAiUnlimitedSub.
  ///
  /// In en, this message translates to:
  /// **'Unlimited AI · {entries}'**
  String settingsAiUnlimitedSub(String entries);

  /// No description provided for @settingsAiRemainingSub.
  ///
  /// In en, this message translates to:
  /// **'AI left: {chatLeft} chats / {scanLeft} scans · {entries}'**
  String settingsAiRemainingSub(int chatLeft, int scanLeft, String entries);

  /// No description provided for @recurringCountTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} rules'**
  String recurringCountTotal(int count);

  /// No description provided for @recurringCountLimit.
  ///
  /// In en, this message translates to:
  /// **'{used}/{max} rules'**
  String recurringCountLimit(int used, int max);

  /// No description provided for @goalsCountTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String goalsCountTotal(int count);

  /// No description provided for @goalsCountLimit.
  ///
  /// In en, this message translates to:
  /// **'{used}/{max} goals'**
  String goalsCountLimit(int used, int max);

  /// No description provided for @plansBadgeRecommended.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get plansBadgeRecommended;

  /// No description provided for @plansBadgeAllIn.
  ///
  /// In en, this message translates to:
  /// **'All-in'**
  String get plansBadgeAllIn;

  /// No description provided for @plansRecordsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} records'**
  String plansRecordsCount(int count);

  /// No description provided for @plansUnlimitedRecords.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get plansUnlimitedRecords;

  /// No description provided for @plansGoalsCount.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String plansGoalsCount(int count);

  /// No description provided for @plansUnlimitedGoals.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get plansUnlimitedGoals;

  /// No description provided for @plansRulesCount.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String plansRulesCount(int count);

  /// No description provided for @plansUnlimitedRules.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get plansUnlimitedRules;

  /// No description provided for @aiChatQuotaChip.
  ///
  /// In en, this message translates to:
  /// **'Chat: {label}'**
  String aiChatQuotaChip(String label);

  /// No description provided for @aiScanQuotaChip.
  ///
  /// In en, this message translates to:
  /// **'Scan: {label}'**
  String aiScanQuotaChip(String label);

  /// No description provided for @aiOfflineTapHint.
  ///
  /// In en, this message translates to:
  /// **'Offline · Tap to set Key'**
  String get aiOfflineTapHint;

  /// No description provided for @aiCopyReply.
  ///
  /// In en, this message translates to:
  /// **'Copy reply'**
  String get aiCopyReply;

  /// No description provided for @aiReplyCopied.
  ///
  /// In en, this message translates to:
  /// **'Reply copied to clipboard.'**
  String get aiReplyCopied;

  /// No description provided for @authResetPasswordFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the reset email. Check the address and your connection, then try again.'**
  String get authResetPasswordFailed;

  /// No description provided for @goalsDeletedMsg.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{title}\".'**
  String goalsDeletedMsg(String title);

  /// No description provided for @profileNameUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update your name. Please try again.'**
  String get profileNameUpdateFailed;

  /// No description provided for @dashAiQuickTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Quick Log'**
  String get dashAiQuickTitle;

  /// No description provided for @dashAiQuickHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. \"Lunch Nasi Lemak 12.5\"'**
  String get dashAiQuickHint;

  /// No description provided for @dashAiQuickBtn.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get dashAiQuickBtn;

  /// No description provided for @dashAiSnapReceipt.
  ///
  /// In en, this message translates to:
  /// **'AI Receipt Scan'**
  String get dashAiSnapReceipt;

  /// No description provided for @dashAiAskAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Ask AI Advisor'**
  String get dashAiAskAdvisor;

  /// No description provided for @addModeAiQuick.
  ///
  /// In en, this message translates to:
  /// **'✨ AI Quick Log'**
  String get addModeAiQuick;

  /// No description provided for @addModeManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get addModeManual;

  /// No description provided for @addAiInputTitle.
  ///
  /// In en, this message translates to:
  /// **'One-sentence expense logging'**
  String get addAiInputTitle;

  /// No description provided for @addAiInputSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Type what you spent or received — AI extracts amount, currency, category & date.'**
  String get addAiInputSubtitle;

  /// No description provided for @addAiInputHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Mamak dinner RM 14.5 yesterday'**
  String get addAiInputHint;

  /// No description provided for @addAiParseBtn.
  ///
  /// In en, this message translates to:
  /// **'Parse'**
  String get addAiParseBtn;

  /// No description provided for @addAiSample1.
  ///
  /// In en, this message translates to:
  /// **'Lunch Nasi Lemak 12.5'**
  String get addAiSample1;

  /// No description provided for @addAiSample2.
  ///
  /// In en, this message translates to:
  /// **'Grab to campus 18'**
  String get addAiSample2;

  /// No description provided for @addAiSample3.
  ///
  /// In en, this message translates to:
  /// **'Allowance received 1000'**
  String get addAiSample3;

  /// No description provided for @addAiEmptyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type a short expense or income note first.'**
  String get addAiEmptyPrompt;

  /// No description provided for @addAiNoAmountFound.
  ///
  /// In en, this message translates to:
  /// **'Could not find a valid amount. Try adding a number like 12.50.'**
  String get addAiNoAmountFound;

  /// No description provided for @addAiReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Receipt Auto-Scan'**
  String get addAiReceiptTitle;

  /// No description provided for @addAiReceiptSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Snap or pick a receipt photo to auto-extract fields into a ready-to-save card.'**
  String get addAiReceiptSubtitle;

  /// No description provided for @addAiSnapAutoLog.
  ///
  /// In en, this message translates to:
  /// **'Snap & Scan'**
  String get addAiSnapAutoLog;

  /// No description provided for @addAiTweakBtn.
  ///
  /// In en, this message translates to:
  /// **'Edit Details'**
  String get addAiTweakBtn;

  /// No description provided for @addAiConfirmSaveBtn.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Save'**
  String get addAiConfirmSaveBtn;

  /// No description provided for @aiScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning receipt with AI...'**
  String get aiScanning;

  /// No description provided for @addReceiptProcessing.
  ///
  /// In en, this message translates to:
  /// **'Preparing receipt image...'**
  String get addReceiptProcessing;

  /// No description provided for @aiChatQuickLogBtn.
  ///
  /// In en, this message translates to:
  /// **'Quick Log · {amount}'**
  String aiChatQuickLogBtn(String amount);

  /// No description provided for @aiChatLoggedDone.
  ///
  /// In en, this message translates to:
  /// **'Logged to ledger'**
  String get aiChatLoggedDone;

  /// No description provided for @planHealthForecast.
  ///
  /// In en, this message translates to:
  /// **'Projected month-end: {amount}'**
  String planHealthForecast(String amount);

  /// No description provided for @planRecurringActiveSub.
  ///
  /// In en, this message translates to:
  /// **'{count} active rules'**
  String planRecurringActiveSub(int count);

  /// No description provided for @planRecurringDueSub.
  ///
  /// In en, this message translates to:
  /// **'{active} active · {due} due soon'**
  String planRecurringDueSub(int active, int due);

  /// No description provided for @groupPendingBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} pending requests'**
  String groupPendingBadge(int count);

  /// No description provided for @groupJoinedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} groups'**
  String groupJoinedCount(int count);

  /// No description provided for @groupEmptyShort.
  ///
  /// In en, this message translates to:
  /// **'Share & sync expenses with friends'**
  String get groupEmptyShort;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
