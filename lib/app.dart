import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'data/local/group_cache_store.dart';
import 'data/local/prefs_service.dart';
import 'data/remote/auth_service.dart';
import 'data/remote/cloud_sync_backend.dart';
import 'data/remote/firestore_group_sync_backend.dart';
import 'data/remote/group_sync_backend.dart';
import 'data/repositories/fake_spendwise_repository.dart';
import 'data/repositories/spendwise_repository.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/l10n_extensions.dart';
import 'models/category_item.dart';
import 'models/currency_config.dart';
import 'models/recurring_rule.dart';
import 'models/transaction_item.dart';
import 'models/user_profile.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/ai_assistant_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/bill_splitter_screen.dart';
import 'screens/budgets_goals_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/family_groups_screen.dart';
import 'screens/financial_health_screen.dart';
import 'screens/history_screen.dart';
import 'screens/manage_categories_screen.dart';
import 'screens/pro_upgrade_screen.dart';
import 'screens/profile_sync_screen.dart';
import 'screens/recurring_bills_screen.dart';
import 'screens/settings_screen.dart';
import 'services/ai_advisor_service.dart';
import 'services/budget_alert_service.dart';
import 'services/exchange_rate_service.dart';
import 'services/quota_service.dart';
import 'services/receipt_camera_service.dart';
import 'services/receipt_thumbnail_service.dart';
import 'services/report_export_service.dart';
import 'services/tts_summary_service.dart';
import 'theme/spendwise_theme.dart';
import 'utils/formatters.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/finance_viewmodel.dart';
import 'viewmodels/group_viewmodel.dart';
import 'viewmodels/settings_viewmodel.dart';
import 'viewmodels/sync_viewmodel.dart';
import 'viewmodels/theme_viewmodel.dart';
import 'widgets/adaptive_shell.dart';
import 'widgets/ios_components.dart';
import 'widgets/receipt_viewer_page.dart';

/// Root SpendWise application integrating all 6 team modules:
/// - Data/Backend: SQLite repository, Firebase Auth lifecycle, Firestore sync
/// - UI/UX: Emerald Fintech Material 3 theme, AuthScreen, ProfileSyncScreen
/// - Frontend: AdaptiveShell, Dashboard charts, Quick Add, Grouped History, Budgets
/// - Mobile/QA: Camera receipts, Spark `<150 KB` thumbnails, TTS summary, Viewer
/// - Business/QA: Pro comparison screen, instant 80%/100% alerts, PDF/CSV, Goals
///
/// Accepts optional dependency overrides so widget tests can run fully
/// deterministically without SQLite, Firebase, or device hardware plugins.
class SpendWiseApp extends StatefulWidget {
  final bool firebaseReady;
  final SpendWiseRepository? repository;
  final AuthService? authService;
  final CloudSyncBackend? syncBackend;
  final PrefsService? prefsService;
  final ThemeViewModel? themeViewModel;
  final SettingsViewModel? settingsViewModel;
  final ReceiptCameraService? cameraService;
  final ReceiptThumbnailService? thumbnailService;
  final TtsSummaryService? ttsService;
  final ReportExportService? exportService;
  final QuotaService? quotaService;
  final AiAdvisorService? aiAdvisorService;
  final GroupSyncBackend? groupSyncBackend;
  final GroupCacheStore? groupCacheStore;

  const SpendWiseApp({
    super.key,
    required this.firebaseReady,
    this.repository,
    this.authService,
    this.syncBackend,
    this.prefsService,
    this.themeViewModel,
    this.settingsViewModel,
    this.cameraService,
    this.thumbnailService,
    this.ttsService,
    this.exportService,
    this.quotaService,
    this.aiAdvisorService,
    this.groupSyncBackend,
    this.groupCacheStore,
  });

  @override
  State<SpendWiseApp> createState() => _SpendWiseAppState();
}

class _TtsStopNavigatorObserver extends NavigatorObserver {
  final TtsSummaryService tts;

  _TtsStopNavigatorObserver(this.tts);

  void _stopIfSpeaking() {
    if (tts.isSpeaking) {
      unawaited(tts.stop());
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stopIfSpeaking();
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stopIfSpeaking();
    super.didPop(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _stopIfSpeaking();
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stopIfSpeaking();
    super.didRemove(route, previousRoute);
  }
}

class _SpendWiseAppState extends State<SpendWiseApp>
    with WidgetsBindingObserver {
  late final SpendWiseRepository _repository;
  late final AuthService _authService;
  late final CloudSyncBackend _syncBackend;
  late final PrefsService _prefsService;
  late final ThemeViewModel _themeViewModel;
  late final SettingsViewModel _settingsViewModel;
  late final AuthViewModel _authViewModel;
  late final FinanceViewModel _financeViewModel;
  late final SyncViewModel _syncViewModel;
  late final ReceiptCameraService _cameraService;
  late final ReceiptThumbnailService _thumbnailService;
  late final TtsSummaryService _ttsService;
  late final _TtsStopNavigatorObserver _ttsNavObserver;
  late final ReportExportService _exportService;
  late final QuotaService _quotaService;
  late final AiAdvisorService _aiAdvisorService;
  late final GroupViewModel _groupViewModel;

  late final bool _ownsThemeVm;
  late final bool _ownsSettingsVm;
  late final bool _ownsTtsService;
  late final bool _ownsQuotaService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _repository = widget.repository ?? FakeSpendWiseRepository();
    _authService = widget.authService ?? LocalPreviewAuthService();
    _syncBackend = widget.syncBackend ?? FakeCloudSyncBackend();
    _prefsService = widget.prefsService ?? PrefsService();
    _cameraService = widget.cameraService ?? ReceiptCameraService();
    _thumbnailService =
        widget.thumbnailService ?? const ReceiptThumbnailService();
    _exportService = widget.exportService ?? const ReportExportService();
    _aiAdvisorService = widget.aiAdvisorService ?? AiAdvisorService();
    _ownsQuotaService = widget.quotaService == null;
    _quotaService =
        widget.quotaService ?? QuotaService(prefsService: _prefsService);

    _ownsThemeVm = widget.themeViewModel == null;
    _themeViewModel = widget.themeViewModel ?? ThemeViewModel();
    if (_ownsThemeVm) {
      unawaited(_themeViewModel.load());
    }

    _ownsSettingsVm = widget.settingsViewModel == null;
    _settingsViewModel = widget.settingsViewModel ??
        SettingsViewModel(
          prefsService: _prefsService,
          exchangeRateService: ExchangeRateService(prefsService: _prefsService),
        );
    if (_ownsSettingsVm) {
      unawaited(_settingsViewModel.load());
    }

    _ownsTtsService = widget.ttsService == null;
    _ttsService = widget.ttsService ?? TtsSummaryService();
    _ttsNavObserver = _TtsStopNavigatorObserver(_ttsService);

    _authViewModel = AuthViewModel(
      authService: _authService,
      repository: _repository,
      syncBackend: _syncBackend,
    );
    _financeViewModel = FinanceViewModel(
      repository: _repository,
      onDataMutated: () =>
          _syncViewModel.scheduleAutoSync(_authViewModel.currentUser),
    );
    _syncViewModel = SyncViewModel(
      repository: _repository,
      backend: _syncBackend,
      prefsService: _prefsService,
      onRemoteChangesApplied: () => unawaited(_financeViewModel.refreshAll()),
    );
    final groupBackend = widget.groupSyncBackend ??
        (widget.firebaseReady
            ? FirestoreGroupSyncBackend()
            : FakeGroupSyncBackend());
    final groupCache = widget.groupCacheStore ??
        (widget.firebaseReady
            ? SqliteGroupCacheStore()
            : InMemoryGroupCacheStore());
    _groupViewModel = GroupViewModel(backend: groupBackend, cache: groupCache);
    _groupViewModel.onExpensesStreamUpdated = (groupId) {
      final user = _authViewModel.currentUser;
      if (user != null && _settingsViewModel.autoSyncGroupShares) {
        unawaited(
          _groupViewModel.syncPendingSharesForGroup(
            groupId: groupId,
            user: user,
            financeVm: _financeViewModel,
            settingsVm: _settingsViewModel,
          ),
        );
      }
    };
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.inactive ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        _ttsService.isSpeaking) {
      unawaited(_ttsService.stop());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authViewModel.dispose();
    _financeViewModel.dispose();
    _syncViewModel.dispose();
    _groupViewModel.dispose();
    if (_ownsThemeVm) {
      _themeViewModel.dispose();
    }
    if (_ownsSettingsVm) {
      _settingsViewModel.dispose();
    }
    if (_ownsTtsService) {
      _ttsService.dispose();
    }
    if (_ownsQuotaService) {
      _quotaService.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeViewModel>.value(value: _themeViewModel),
        ChangeNotifierProvider<SettingsViewModel>.value(
          value: _settingsViewModel,
        ),
        ChangeNotifierProvider<AuthViewModel>.value(value: _authViewModel),
        ChangeNotifierProvider<FinanceViewModel>.value(
          value: _financeViewModel,
        ),
        ChangeNotifierProvider<SyncViewModel>.value(value: _syncViewModel),
        ChangeNotifierProvider<TtsSummaryService>.value(value: _ttsService),
        ChangeNotifierProvider<QuotaService>.value(value: _quotaService),
        ChangeNotifierProvider<GroupViewModel>.value(value: _groupViewModel),
      ],
      child: Consumer2<ThemeViewModel, SettingsViewModel>(
        builder: (context, themeVm, settingsVm, _) {
          return MaterialApp(
            title: 'SpendWise',
            debugShowCheckedModeBanner: false,
            navigatorObservers: [_ttsNavObserver],
            theme: SpendWiseTheme.light(),
            darkTheme: SpendWiseTheme.dark(),
            themeMode: themeVm.themeMode,
            locale: settingsVm.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final iconBrightness =
                  isDark ? Brightness.light : Brightness.dark;
              final overlay = SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: iconBrightness,
                statusBarBrightness:
                    isDark ? Brightness.dark : Brightness.light,
                systemNavigationBarColor: isDark
                    ? SpendWiseTheme.darkCard
                    : SpendWiseTheme.lightCard,
                systemNavigationBarDividerColor: Colors.transparent,
                systemNavigationBarIconBrightness: iconBrightness,
              );
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlay,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: _SpendWiseRootGate(
              firebaseReady: widget.firebaseReady,
              cameraService: _cameraService,
              thumbnailService: _thumbnailService,
              exportService: _exportService,
              aiAdvisorService: _aiAdvisorService,
            ),
          );
        },
      ),
    );
  }
}

class _SpendWiseRootGate extends StatefulWidget {
  final bool firebaseReady;
  final ReceiptCameraService cameraService;
  final ReceiptThumbnailService thumbnailService;
  final ReportExportService exportService;
  final AiAdvisorService aiAdvisorService;

  const _SpendWiseRootGate({
    required this.firebaseReady,
    required this.cameraService,
    required this.thumbnailService,
    required this.exportService,
    required this.aiAdvisorService,
  });

  @override
  State<_SpendWiseRootGate> createState() => _SpendWiseRootGateState();
}

class _SpendWiseRootGateState extends State<_SpendWiseRootGate>
    with WidgetsBindingObserver {
  AuthViewModel? _authVm;
  String? _lastBoundUid;
  String? _autoSyncedUid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _handleAuthChanged();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextVm = context.read<AuthViewModel>();
    if (!identical(_authVm, nextVm)) {
      _authVm?.removeListener(_handleAuthChanged);
      _authVm = nextVm;
      _authVm?.addListener(_handleAuthChanged);
    }
  }

  @override
  void dispose() {
    _authVm?.removeListener(_handleAuthChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      context.read<SyncViewModel>().flushPendingAutoSync();
      return;
    }
    if (state == AppLifecycleState.resumed) {
      final authVm = context.read<AuthViewModel>();
      final syncVm = context.read<SyncViewModel>();
      final user = authVm.currentUser;
      if (user != null) {
        syncVm.scheduleAutoSync(user);
      }
      if (user != null &&
          authVm.isFirebaseBacked &&
          (!user.emailVerified || !authVm.lastCloudMirrorSucceeded)) {
        unawaited(authVm.reloadUser(silent: true));
      }
    }
  }

  void _handleAuthChanged() {
    if (!mounted) return;
    final authVm = context.read<AuthViewModel>();
    final user = authVm.currentUser;
    final nextUid = user?.uid;
    if (nextUid == _lastBoundUid) return;

    _lastBoundUid = nextUid;
    if (nextUid == null) {
      _autoSyncedUid = null;
    }

    final financeVm = context.read<FinanceViewModel>();
    final syncVm = context.read<SyncViewModel>();
    final settingsVm = context.read<SettingsViewModel>();
    final quotaService = context.read<QuotaService>();
    final groupVm = context.read<GroupViewModel>();
    final tts = context.read<TtsSummaryService>();
    unawaited(tts.stop());
    unawaited(financeVm.bindUser(nextUid));
    unawaited(syncVm.bindUser(user));
    unawaited(groupVm.bindUser(user));
    if (user != null) {
      unawaited(settingsVm.syncFromUserProfile(user));
      unawaited(quotaService.loadForUser(user));
    } else {
      quotaService.clearSnapshot();
    }
    if (user != null && _autoSyncedUid != nextUid) {
      _autoSyncedUid = nextUid;
      unawaited(
        _restoreAndAutoSync(
          user,
          authVm,
          syncVm,
          financeVm,
          settingsVm,
          quotaService,
        ),
      );
    }
  }

  Future<void> _restoreAndAutoSync(
    UserProfile user,
    AuthViewModel authVm,
    SyncViewModel syncVm,
    FinanceViewModel financeVm,
    SettingsViewModel settingsVm,
    QuotaService quotaService,
  ) async {
    if (syncVm.isFirebaseBacked || syncVm.isOnline) {
      final remote = await syncVm.fetchRemoteUserProfile(user.uid);
      if (!mounted) return;
      await authVm.reconcileWithCloud(remote);
      if (!mounted) return;
    }

    final effectiveUser = authVm.currentUser ?? user;
    if (effectiveUser.uid != user.uid) return;
    await settingsVm.syncFromUserProfile(effectiveUser);
    await quotaService.loadForUser(effectiveUser);
    if (!mounted) return;
    await syncVm.autoSyncOnLogin(effectiveUser);
    if (!mounted) return;
    if (financeVm.activeUid == effectiveUser.uid) {
      await financeVm.refreshAll();
    }
    if (!mounted) return;
    if (settingsVm.autoSyncGroupShares &&
        financeVm.activeUid == effectiveUser.uid) {
      final groupVm = context.read<GroupViewModel>();
      await groupVm.syncAllPendingShares(
        user: effectiveUser,
        financeVm: financeVm,
        settingsVm: settingsVm,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final themeVm = context.watch<ThemeViewModel>();
    final user = authVm.currentUser;

    if (authVm.isInitializing && user == null) {
      return const _SpendWiseSplashScreen();
    }

    if (user == null) {
      final l10n = context.l10n;
      return AuthScreen(
        isFirebaseBacked: authVm.isFirebaseBacked,
        isLoading: authVm.isLoading,
        errorMessage: authVm.errorMessage != null
            ? localizeAuthError(l10n, authVm.errorMessage!)
            : null,
        isDarkMode: themeVm.isDarkMode,
        onSignIn: (email, password) =>
            authVm.signIn(email: email, password: password),
        onRegister: (name, email, password) =>
            authVm.register(name: name, email: email, password: password),
        onLocalDemoSignIn:
            widget.firebaseReady ? null : authVm.signInAsLocalDemo,
        onSendPasswordReset: authVm.sendPasswordReset,
        onClearError: authVm.clearError,
        onToggleTheme: themeVm.toggleTheme,
      );
    }

    return _SpendWiseWorkspace(
      user: user,
      cameraService: widget.cameraService,
      thumbnailService: widget.thumbnailService,
      exportService: widget.exportService,
      aiAdvisorService: widget.aiAdvisorService,
    );
  }
}

class _SpendWiseWorkspace extends StatefulWidget {
  final UserProfile user;
  final ReceiptCameraService cameraService;
  final ReceiptThumbnailService thumbnailService;
  final ReportExportService exportService;
  final AiAdvisorService aiAdvisorService;

  const _SpendWiseWorkspace({
    required this.user,
    required this.cameraService,
    required this.thumbnailService,
    required this.exportService,
    required this.aiAdvisorService,
  });

  @override
  State<_SpendWiseWorkspace> createState() => _SpendWiseWorkspaceState();
}

class _SpendWiseWorkspaceState extends State<_SpendWiseWorkspace> {
  int _selectedIndex = 0;
  bool _isExportingPdf = false;
  bool _isExportingCsv = false;

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    final tts = context.read<TtsSummaryService>();
    if (tts.isSpeaking) {
      unawaited(tts.stop());
    }
    setState(() => _selectedIndex = index);
  }

  void _showSnack(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  List<BudgetEvaluation> _evaluateMonthBudgets(
    FinanceViewModel financeVm,
    String monthKey, {
    List<TransactionItem>? overrideTransactions,
  }) {
    final txs = overrideTransactions ??
        financeVm.transactions.where((t) => t.monthKey == monthKey).toList();
    return BudgetAlertService.evaluateAll(
      budgets: financeVm.budgetsForMonth(monthKey),
      monthTransactions: txs,
      categoryById: financeVm.categoryById,
    );
  }

  Future<ReceiptAttachmentData?> _handleReceiptPick({
    required bool fromCamera,
  }) async {
    final result = fromCamera
        ? await widget.cameraService.captureFromCamera()
        : await widget.cameraService.pickFromGallery();

    if (!mounted) return null;

    if (result.status == ReceiptCaptureStatus.cancelled) {
      return null;
    }

    final l10n = context.l10n;
    if (result.status == ReceiptCaptureStatus.permissionPermanentlyDenied) {
      _showSnack(
        result.errorMessage ?? l10n.receiptCamPermDenied,
        action: SnackBarAction(
          label: l10n.commonSettings,
          onPressed: () {
            unawaited(widget.cameraService.openSettings());
          },
        ),
      );
      return ReceiptAttachmentData(
        message: result.errorMessage ?? l10n.receiptCamPermDenied,
        isError: true,
      );
    }

    if (!result.isCaptured) {
      return ReceiptAttachmentData(
        message: result.errorMessage ?? l10n.receiptAttachFailed,
        isError: true,
      );
    }

    String? thumbBase64;
    if (result.bytes != null && result.bytes!.isNotEmpty) {
      thumbBase64 =
          await widget.thumbnailService.encodeCompactThumbnail(result.bytes!);
    }

    final sizeText = result.fileSizeBytes != null
        ? ' (${SpendWiseFormatters.formatFileSize(result.fileSizeBytes!)})'
        : '';
    return ReceiptAttachmentData(
      fileName: result.fileName,
      thumbBase64: thumbBase64,
      fileSizeBytes: result.fileSizeBytes,
      bytes: result.bytes,
      message: l10n.receiptAttachedMsg(sizeText),
      isError: false,
    );
  }

  Future<void> _openReceiptViewer({
    String? receiptFile,
    String? thumbBase64,
    String title = 'Receipt',
  }) async {
    final File? resolved =
        await widget.cameraService.resolveReceiptFile(receiptFile);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReceiptViewerPage(
          localFile: resolved,
          thumbBase64: thumbBase64,
          title: title,
        ),
      ),
    );
  }

  Future<ReceiptScanResult?> _handleScanReceipt({
    required String? receiptFile,
    required String? thumbBase64,
    required Uint8List? rawBytes,
    required List<CategoryItem> categories,
  }) async {
    final authVm = context.read<AuthViewModel>();
    final quotaService = context.read<QuotaService>();
    final settingsVm = context.read<SettingsViewModel>();
    final l10n = context.l10n;
    final user = authVm.currentUser ?? widget.user;

    Uint8List? imageBytes = rawBytes;
    if (imageBytes == null || imageBytes.isEmpty) {
      final resolved =
          await widget.cameraService.resolveReceiptFile(receiptFile);
      if (resolved != null && await resolved.exists()) {
        imageBytes = await resolved.readAsBytes();
      }
    }
    if ((imageBytes == null || imageBytes.isEmpty) &&
        thumbBase64 != null &&
        thumbBase64.trim().isNotEmpty) {
      try {
        imageBytes = base64Decode(thumbBase64.trim());
      } catch (_) {
        imageBytes = null;
      }
    }
    if (imageBytes == null || imageBytes.isEmpty) {
      return const ReceiptScanResult(errorMessage: 'EMPTY_IMAGE');
    }

    // Do not consume scan quota if no API key is configured.
    final byok = await quotaService.getUserGeminiApiKey(uid: user.uid);
    if (!widget.aiAdvisorService.hasEffectiveApiKey(overrideApiKey: byok)) {
      return const ReceiptScanResult(
        errorMessage: AiAdvisorService.noApiKeyCode,
      );
    }

    final allowed = await quotaService.canUseAiScan(user);
    if (!allowed) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            scrollable: true,
            title: Text(l10n.aiQuotaExhaustedTitle),
            content: Text(l10n.aiQuotaExhaustedScan),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.commonClose),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  unawaited(_openProUpgrade());
                },
                child: Text(l10n.goalsUpgradeBtn),
              ),
            ],
          ),
        );
      }
      return null;
    }

    final categoryNames = [
      for (final c in categories) c.name,
    ];
    final scanned = await widget.aiAdvisorService.extractReceiptFromImage(
      imageBytes: imageBytes,
      categoryNames: categoryNames,
      baseCurrencyCode: settingsVm.currencyCode,
      overrideApiKey: byok,
    );
    if (scanned.isSuccess) {
      await quotaService.consumeAiScan(user);
    }
    return scanned;
  }

  Future<QuickExpenseParseResult?> _handleQuickParseText(
    String text,
    List<CategoryItem> categories,
  ) async {
    final authVm = context.read<AuthViewModel>();
    final quotaService = context.read<QuotaService>();
    final settingsVm = context.read<SettingsViewModel>();
    final user = authVm.currentUser ?? widget.user;
    final categoryNames = [for (final c in categories) c.name];

    final byok = await quotaService.getUserGeminiApiKey(uid: user.uid);
    final hasKey = widget.aiAdvisorService.hasEffectiveApiKey(
      overrideApiKey: byok,
    );
    final canCloud = hasKey && await quotaService.canUseAiChat(user);
    if (!canCloud) {
      return AiAdvisorService.parseQuickExpenseOffline(
        text: text,
        categoryNames: categoryNames,
        baseCurrencyCode: settingsVm.currencyCode,
        now: DateTime.now(),
      );
    }

    final parsed = await widget.aiAdvisorService.parseQuickExpenseText(
      text: text,
      categoryNames: categoryNames,
      baseCurrencyCode: settingsVm.currencyCode,
      now: DateTime.now(),
      overrideApiKey: byok,
    );
    if (parsed.usedCloudAi) {
      await quotaService.consumeAiChat(user);
    }
    return parsed;
  }

  Future<bool> _quickLogFromAiChat(QuickExpenseParseResult parsed) async {
    if (!parsed.isSuccess) return false;
    final financeVm = context.read<FinanceViewModel>();
    final settingsVm = context.read<SettingsViewModel>();
    final l10n = context.l10n;
    final baseCode = settingsVm.currencyCode;
    final entryCode =
        CurrencyCatalog.normalizeCode(parsed.currencyCode ?? baseCode);
    final isForeign = entryCode != baseCode;
    final rawAmount = parsed.amount!;
    final baseAmount = isForeign
        ? settingsVm.exchangeRateService.convert(
            rawAmount,
            from: entryCode,
            to: baseCode,
          )
        : rawAmount;

    String? categoryId;
    final hint = parsed.categoryHint?.trim().toLowerCase() ?? '';
    if (hint.isNotEmpty) {
      for (final c in financeVm.categories) {
        if (c.name.toLowerCase() == hint ||
            c.localizedName(l10n).toLowerCase() == hint) {
          categoryId = c.id;
          break;
        }
      }
    }
    categoryId ??= financeVm.categories.isNotEmpty
        ? financeVm.categories.first.id
        : null;
    if (categoryId == null) return false;

    try {
      final saved = await financeVm.saveTransaction(
        type: parsed.type,
        amount: baseAmount,
        categoryId: categoryId,
        date: parsed.date ?? DateTime.now(),
        note: parsed.note ?? '',
        originalAmount: isForeign ? rawAmount : null,
        originalCurrency: isForeign ? entryCode : null,
      );
      if (!mounted) return true;
      _showSnack(
        l10n.addSavedMsg(
          parsed.type.localizedLabel(l10n),
          SpendWiseFormatters.formatMoney(saved.amount, currencyCode: baseCode),
        ),
      );
      await _runBudgetAlertAfterPaid(saved);
      return true;
    } catch (_) {
      if (mounted) _showSnack(l10n.commonGenericError);
      return false;
    }
  }

  Future<void> _openAiAssistant() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Consumer<AuthViewModel>(
          builder: (_, vm, _) => AiAssistantScreen(
            user: vm.currentUser ?? widget.user,
            aiService: widget.aiAdvisorService,
            onOpenPlans: () => unawaited(_openProUpgrade()),
            onQuickLogExpense: _quickLogFromAiChat,
          ),
        ),
      ),
    );
  }

  Future<void> _openFamilyGroups() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Consumer<AuthViewModel>(
          builder: (_, vm, _) => FamilyGroupsScreen(
            user: vm.currentUser ?? widget.user,
            onOpenPlans: () => unawaited(_openProUpgrade()),
          ),
        ),
      ),
    );
  }

  Future<void> _openBillSplitter() async {
    final groupVm = context.read<GroupViewModel>();
    final authVm = context.read<AuthViewModel>();
    final financeVm = context.read<FinanceViewModel>();
    final settingsVm = context.read<SettingsViewModel>();
    final currentUser = authVm.currentUser ?? widget.user;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeCtx) => BillSplitterScreen(
          groups: groupVm.groups,
          currentUser: currentUser,
          onLogMyShare: (amount, note) {
            Navigator.of(routeCtx).pop();
            unawaited(
              _openAddScreen(
                prefillAmount: amount,
                prefillNote: note,
                prefillCategoryName: 'food',
              ),
            );
          },
          onPublishToGroup: ({
            required group,
            required title,
            required calculation,
            required currencyCode,
            required includeSc10,
            required includeSst6,
            required mode,
          }) async {
            final sharesMap = <String, double>{
              for (final s in calculation.shares) s.id: s.total,
            };
            await groupVm.addSharedExpense(
              group: group,
              paidBy: authVm.currentUser ?? currentUser,
              title: title,
              totalAmount: calculation.grandTotal,
              currencyCode: currencyCode,
              shareAmountsByUid: sharesMap,
              includeSc10: includeSc10,
              includeSst6: includeSst6,
              splitMode: mode.name,
            );
            if (settingsVm.autoSyncGroupShares && mounted) {
              await groupVm.syncPendingSharesForGroup(
                groupId: group.id,
                user: authVm.currentUser ?? currentUser,
                financeVm: financeVm,
                settingsVm: settingsVm,
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _runBudgetAlertAfterPaid(TransactionItem saved) async {
    if (!mounted) return;
    final financeVm = context.read<FinanceViewModel>();
    final authVm = context.read<AuthViewModel>();
    financeVm.setSelectedMonth(saved.monthKey);
    final afterEvals = _evaluateMonthBudgets(financeVm, saved.monthKey);
    final beforeEvals = _evaluateMonthBudgets(
      financeVm,
      saved.monthKey,
      overrideTransactions: financeVm.transactions
          .where((t) => t.monthKey == saved.monthKey && t.id != saved.id)
          .toList(),
    );
    await BudgetAlertService.showNewlyCrossedAlerts(
      context: context,
      isPro: authVm.isPro,
      before: beforeEvals,
      after: afterEvals,
    );
  }

  Future<void> _openRecurringBills() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Consumer<AuthViewModel>(
          builder: (_, vm, _) => RecurringBillsScreen(
            planTier: vm.planTier,
            onOpenPlans: () => unawaited(_openProUpgrade()),
            onAfterRulePaid: _runBudgetAlertAfterPaid,
          ),
        ),
      ),
    );
  }

  Future<void> _quickPayRecurringRule(RecurringRule rule) async {
    final l10n = context.l10n;
    final financeVm = context.read<FinanceViewModel>();
    try {
      final saved = await financeVm.markRecurringRulePaid(rule.id);
      if (!mounted) return;
      _showSnack(
        l10n.recurringPaidMsg(
          rule.title,
          SpendWiseFormatters.formatMyr(saved.amount),
        ),
      );
      await _runBudgetAlertAfterPaid(saved);
    } catch (e) {
      _showSnack('$e');
    }
  }

  Future<void> _openFinancialHealth() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Consumer<AuthViewModel>(
          builder: (_, vm, _) => FinancialHealthScreen(
            user: vm.currentUser ?? widget.user,
            aiService: widget.aiAdvisorService,
            onOpenPlans: () => unawaited(_openProUpgrade()),
          ),
        ),
      ),
    );
  }

  Future<void> _openAddScreen({
    TransactionItem? editing,
    bool autoTriggerCamera = false,
    bool autoAiScanOnReceipt = false,
    bool initialAiMode = false,
    String? initialAiPrompt,
    double? prefillAmount,
    String? prefillNote,
    String? prefillCategoryName,
  }) async {
    final financeVm = context.read<FinanceViewModel>();
    final authVm = context.read<AuthViewModel>();
    final quotaService = context.read<QuotaService>();
    final preEditTransactions =
        List<TransactionItem>.from(financeVm.transactions);

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddTransactionScreen(
          initialTransaction: editing,
          autoTriggerCamera: autoTriggerCamera,
          autoAiScanOnReceipt: autoAiScanOnReceipt,
          initialAiMode: initialAiMode,
          initialAiPrompt: initialAiPrompt,
          prefillAmount: prefillAmount,
          prefillNote: prefillNote,
          prefillCategoryName: prefillCategoryName,
          onCaptureReceipt: () => _handleReceiptPick(fromCamera: true),
          onPickGallery: () => _handleReceiptPick(fromCamera: false),
          onParseQuickText: _handleQuickParseText,
          onScanReceipt: (file, thumb, bytes, cats) => _handleScanReceipt(
            receiptFile: file,
            thumbBase64: thumb,
            rawBytes: bytes,
            categories: cats,
          ),
          aiScanQuotaLabel: quotaService.currentSnapshot
              ?.formatScanRemainingBadge(
            unlimitedLabel: context.l10n.quotaUnlimitedCalls,
            formatLeft: context.l10n.quotaLeftShort,
          ),
          onPreviewReceipt: (file, thumb) {
            unawaited(
              _openReceiptViewer(receiptFile: file, thumbBase64: thumb),
            );
          },
          onDeleteOrphanReceipt: widget.cameraService.deleteReceiptFile,
          onAfterSaveBudgetCheck: (saved) async {
            if (!mounted) return;
            financeVm.setSelectedMonth(saved.monthKey);
            final afterEvals = _evaluateMonthBudgets(financeVm, saved.monthKey);
            final before = _evaluateMonthBudgets(
              financeVm,
              saved.monthKey,
              overrideTransactions: preEditTransactions
                  .where((t) => t.monthKey == saved.monthKey)
                  .toList(),
            );
            await BudgetAlertService.showNewlyCrossedAlerts(
              context: context,
              isPro: authVm.isPro,
              before: before,
              after: afterEvals,
            );
          },
          onSaved: editing == null
              ? () {
                  if (mounted && Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                }
              : null,
        ),
      ),
    );
  }

  Future<void> _applyPlanTierChange(PlanTier tier) async {
    final authVm = context.read<AuthViewModel>();
    final syncVm = context.read<SyncViewModel>();
    final financeVm = context.read<FinanceViewModel>();
    final quotaService = context.read<QuotaService>();

    await authVm.setPlanTier(tier);
    final updated = authVm.currentUser;
    if (updated != null) {
      await quotaService.loadForUser(updated);
      if (syncVm.isOnline) {
        await syncVm.autoSyncOnLogin(updated);
        if (mounted) {
          await financeVm.refreshAll();
        }
      }
    }
  }

  Future<void> _openProUpgrade() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Consumer<AuthViewModel>(
          builder: (_, vm, _) => ProUpgradeScreen(
            currentTier: vm.planTier,
            onChangeTier: _applyPlanTierChange,
          ),
        ),
      ),
    );
  }

  Future<void> _toggleSpeakSummary() async {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final settingsVm = context.read<SettingsViewModel>();
    final tts = context.read<TtsSummaryService>();
    if (tts.isSpeaking) {
      await tts.stop();
      return;
    }
    final financeVm = context.read<FinanceViewModel>();
    final overall = financeVm.overallBudget;
    final budgetStatusText = overall != null
        ? '${financeVm.statusForBudget(overall).localizedLabel(l10n)} (${financeVm.percentForBudget(overall)}%)'
        : (financeVm.totalIncome > 0 && financeVm.totalExpense > financeVm.totalIncome
            ? l10n.heroExceedsIncome
            : l10n.statusOnTrack);
    final script = TtsSummaryService.buildMonthlySummaryScript(
      monthLabel: SpendWiseFormatters.formatMonthLabel(
        financeVm.selectedMonth,
        localeCode: localeCode,
      ),
      totalIncome: financeVm.totalIncome,
      totalExpense: financeVm.totalExpense,
      netBalance: financeVm.netBalance,
      budgetStatusText: budgetStatusText,
      languageCode: localeCode,
      currencyCode: settingsVm.currencyCode,
    );
    final started = await tts.speakSummary(script, languageCode: localeCode);
    if (!started && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 6),
            content: Text(l10n.heroVoiceUnavailable(script)),
          ),
        );
    }
  }

  Future<void> _openQuickExportSheet() async {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final financeVm = context.read<FinanceViewModel>();
    final user = context.read<AuthViewModel>().currentUser ?? widget.user;
    final monthLabel = SpendWiseFormatters.formatMonthLabel(
      financeVm.selectedMonth,
      localeCode: localeCode,
    );
    final entryText = l10n.commonEntriesCount(financeVm.monthTransactions.length);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final sL10n = sheetContext.l10n;
        final theme = Theme.of(sheetContext);
        final scheme = theme.colorScheme;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  sL10n.profileExportMonthTitle(monthLabel),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sL10n.profileExportReady(entryText),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                if (user.isPro) ...[
                  FilledButton.icon(
                    onPressed: _isExportingPdf || _isExportingCsv
                        ? null
                        : () {
                            Navigator.of(sheetContext).pop();
                            unawaited(_exportPdf());
                          },
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
                    label: Text(sL10n.profileExportPdfBtn),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _isExportingPdf || _isExportingCsv
                        ? null
                        : () {
                            Navigator.of(sheetContext).pop();
                            unawaited(_exportCsv());
                          },
                    icon: const Icon(Icons.table_chart_rounded, size: 20),
                    label: Text(sL10n.profileExportCsvBtn),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    sL10n.profileExportCsvTip,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ] else ...[
                  FilledButton.icon(
                    onPressed: _isExportingPdf || _isExportingCsv
                        ? null
                        : () {
                            Navigator.of(sheetContext).pop();
                            unawaited(_exportCsv());
                          },
                    icon: const Icon(Icons.table_chart_rounded, size: 20),
                    label: Text(sL10n.profileExportCsvBtn),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SpendWiseTheme.warmGold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(
                        SpendWiseTheme.controlRadius,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_rounded,
                          color: SpendWiseTheme.warmGold,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            sL10n.exportPdfProOnly,
                            style: const TextStyle(fontSize: 13, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      unawaited(_openProUpgrade());
                    },
                    icon: const Icon(Icons.workspace_premium_rounded, size: 20),
                    label: Text(sL10n.goalsUpgradeBtn),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _exportPdf() async {
    final l10n = context.l10n;
    final financeVm = context.read<FinanceViewModel>();
    final settingsVm = context.read<SettingsViewModel>();
    final user = context.read<AuthViewModel>().currentUser;
    if (user == null || _isExportingPdf) return;
    setState(() => _isExportingPdf = true);
    try {
      final evals = _evaluateMonthBudgets(financeVm, financeVm.selectedMonth);
      final result = await widget.exportService.exportAndSharePdf(
        monthKey: financeVm.selectedMonth,
        user: user,
        transactions: financeVm.monthTransactions,
        categoryById: financeVm.categoryById,
        budgetEvaluations: evals,
        totalIncome: financeVm.totalIncome,
        totalExpense: financeVm.totalExpense,
        currencyCode: settingsVm.currencyCode,
      );
      if (result.status != ShareResultStatus.dismissed) {
        _showSnack(l10n.profilePdfShared);
      }
    } catch (e) {
      _showSnack(l10n.exportFailedMsg('PDF', '$e'));
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  Future<void> _exportCsv() async {
    final l10n = context.l10n;
    final financeVm = context.read<FinanceViewModel>();
    final settingsVm = context.read<SettingsViewModel>();
    if (_isExportingCsv) return;
    setState(() => _isExportingCsv = true);
    try {
      final result = await widget.exportService.exportAndShareCsv(
        monthKey: financeVm.selectedMonth,
        transactions: financeVm.monthTransactions,
        categoryById: financeVm.categoryById,
        currencyCode: settingsVm.currencyCode,
      );
      if (result.status != ShareResultStatus.dismissed) {
        _showSnack(l10n.profileCsvShared);
      }
    } catch (e) {
      _showSnack(l10n.exportFailedMsg('CSV', '$e'));
    } finally {
      if (mounted) {
        setState(() => _isExportingCsv = false);
      }
    }
  }

  Future<void> _syncNow() async {
    final l10n = context.l10n;
    final authVm = context.read<AuthViewModel>();
    final syncVm = context.read<SyncViewModel>();
    final financeVm = context.read<FinanceViewModel>();
    final user = authVm.currentUser;
    if (user == null) return;
    final ok = await syncVm.syncNow(user: user);
    if (ok && mounted) {
      await financeVm.refreshAll();
    }
    final msg = syncVm.localizedStatusMessage(l10n) ??
        syncVm.localizedErrorMessage(l10n);
    if (msg != null) {
      _showSnack(msg);
    }
  }

  Future<String?> _pickAvatarBase64({required bool fromCamera}) async {
    final result = fromCamera
        ? await widget.cameraService.captureFromCamera()
        : await widget.cameraService.pickFromGallery();
    if (!result.isCaptured || result.bytes == null || result.bytes!.isEmpty) {
      return null;
    }
    if (result.fileName != null) {
      unawaited(widget.cameraService.deleteReceiptFile(result.fileName!));
    }
    return widget.thumbnailService.encodeAvatarThumbnail(result.bytes!);
  }

  Future<void> _openEditProfile() async {
    final authVm = context.read<AuthViewModel>();
    final groupVm = context.read<GroupViewModel>();
    final initialUser = authVm.currentUser ?? widget.user;

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => Consumer<AuthViewModel>(
          builder: (_, vm, _) {
            final current = vm.currentUser ?? initialUser;
            return EditProfileScreen(
              user: current,
              isFirebaseBacked: vm.isFirebaseBacked,
              onPickAvatarBase64: _pickAvatarBase64,
              onSave: ({
                required name,
                bio,
                avatarPreset,
                avatarBase64,
                clearBio = false,
                clearAvatarPreset = false,
                clearAvatarBase64 = false,
              }) async {
                final ok = await vm.updateProfileDetails(
                  name: name,
                  bio: bio,
                  avatarPreset: avatarPreset,
                  avatarBase64: avatarBase64,
                  clearBio: clearBio,
                  clearAvatarPreset: clearAvatarPreset,
                  clearAvatarBase64: clearAvatarBase64,
                );
                if (ok && vm.currentUser != null) {
                  unawaited(groupVm.syncDirectoryProfile(vm.currentUser!));
                } else if (!ok && mounted) {
                  _showSnack(vm.errorMessage ?? context.l10n.commonGenericError);
                }
                return ok;
              },
              onSendEmailVerification: () async {
                final ok = await vm.sendEmailVerification();
                if (!mounted) return;
                final msgL10n = context.l10n;
                _showSnack(
                  ok
                      ? (vm.isFirebaseBacked
                          ? msgL10n.profileVerifySentCloud
                          : msgL10n.profileVerifySentLocal)
                      : (vm.errorMessage ?? msgL10n.commonGenericError),
                );
              },
              onReloadVerification: () async {
                final ok = await vm.reloadUser();
                if (!mounted) return;
                final msgL10n = context.l10n;
                if (!ok) {
                  _showSnack(vm.errorMessage ?? msgL10n.commonGenericError);
                  return;
                }
                final verified = vm.currentUser?.emailVerified ?? false;
                if (verified) {
                  _showSnack(
                    vm.isFirebaseBacked
                        ? msgL10n.profileVerifiedSynced
                        : msgL10n.profileEmailVerified,
                  );
                } else {
                  _showSnack(msgL10n.profileStillUnverified);
                }
              },
              onSendPasswordReset: () async {
                final ok = await vm.sendPasswordReset(current.email);
                if (!mounted) return;
                final msgL10n = context.l10n;
                _showSnack(
                  ok
                      ? (vm.isFirebaseBacked
                          ? msgL10n.authResetSentCloud(current.email)
                          : msgL10n.authResetSentLocal)
                      : (vm.errorMessage ?? msgL10n.commonGenericError),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _openSettings({SettingsSubSection? initialSection}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          dataBuilder: _buildSettingsData,
          initialSection: initialSection,
        ),
      ),
    );
  }

  String _formatProfileAiSubtitle(AppLocalizations l10n, QuotaSnapshot snap) {
    final chatLeft = snap.aiChatsRemaining;
    final scanLeft = snap.aiScansRemaining;
    final chatMax = snap.limits.monthlyAiChats;
    final scanMax = snap.limits.monthlyAiScans;
    if (chatLeft == null && scanLeft == null) {
      return l10n.aiProfileUnlimitedSub;
    }
    if (chatLeft != null &&
        scanLeft != null &&
        chatMax != null &&
        scanMax != null) {
      return l10n.aiProfileRemainingSub(chatLeft, chatMax, scanLeft, scanMax);
    }
    return l10n.aiProfileTileSubtitle(
      snap.formatChatRemainingBadge(
        unlimitedLabel: l10n.quotaUnlimitedCalls,
        formatLeft: l10n.quotaLeftShort,
      ),
      snap.formatScanRemainingBadge(
        unlimitedLabel: l10n.quotaUnlimitedCalls,
        formatLeft: l10n.quotaLeftShort,
      ),
    );
  }

  String _formatSettingsAiSubtitle(
    AppLocalizations l10n,
    QuotaSnapshot snap,
    String entries,
  ) {
    final chatLeft = snap.aiChatsRemaining;
    final scanLeft = snap.aiScansRemaining;
    if (chatLeft == null && scanLeft == null) {
      return l10n.settingsAiUnlimitedSub(entries);
    }
    if (chatLeft != null && scanLeft != null) {
      return l10n.settingsAiRemainingSub(chatLeft, scanLeft, entries);
    }
    return '${_formatProfileAiSubtitle(l10n, snap)} · $entries';
  }

  SettingsViewData _buildSettingsData(BuildContext ctx) {
    final l10n = ctx.l10n;
    final localeCode = Localizations.localeOf(ctx).languageCode;
    final themeVm = ctx.watch<ThemeViewModel>();
    final settingsVm = ctx.watch<SettingsViewModel>();
    final authVm = ctx.watch<AuthViewModel>();
    final financeVm = ctx.watch<FinanceViewModel>();
    final syncVm = ctx.watch<SyncViewModel>();
    final quotaService = ctx.watch<QuotaService>();
    final groupVm = ctx.read<GroupViewModel>();
    final user = authVm.currentUser ?? widget.user;
    final quotaSnap = quotaService.currentSnapshot;
    final hasByok = (quotaService.cachedCustomApiKey ?? '').trim().isNotEmpty;

    return SettingsViewData(
      user: user,
      isFirebaseBacked: authVm.isFirebaseBacked,
      isOnline: syncVm.isOnline,
      isSyncing: syncVm.isSyncing,
      formattedLastSynced: syncVm.localizedLastSynced(l10n, localeCode),
      syncStatusMessage: syncVm.localizedStatusMessage(l10n),
      syncErrorMessage: syncVm.localizedErrorMessage(l10n),
      selectedMonthLabel: SpendWiseFormatters.formatMonthLabel(
        financeVm.selectedMonth,
        localeCode: localeCode,
      ),
      monthEntryCount: financeVm.monthTransactions.length,
      activeTransactionCount: financeVm.transactions.length,
      aiUsageSubtitle: quotaSnap != null
          ? _formatProfileAiSubtitle(l10n, quotaSnap)
          : null,
      aiSettingsSubtitle: quotaSnap != null
          ? _formatSettingsAiSubtitle(
              l10n,
              quotaSnap,
              l10n.commonEntriesCount(financeVm.monthTransactions.length),
            )
          : null,
      isDarkMode: themeVm.isDarkMode,
      localeCode: settingsVm.localeCode,
      currencyCode: settingsVm.currencyCode,
      hasLiveFxRates: settingsVm.hasLiveRates,
      isRefreshingFxRates: settingsVm.isRefreshingRates,
      isExportingPdf: _isExportingPdf,
      isExportingCsv: _isExportingCsv,
      autoSyncGroupShares: settingsVm.autoSyncGroupShares,
      hasCustomByokKey: hasByok,
      onUpdateName: (newName) async {
        final ok = await authVm.updateDisplayName(newName);
        if (ok && authVm.currentUser != null) {
          unawaited(groupVm.syncDirectoryProfile(authVm.currentUser!));
        }
        if (!mounted) return;
        final msgL10n = context.l10n;
        _showSnack(
          ok
              ? msgL10n.profileNameUpdated
              : (authVm.errorMessage ?? msgL10n.commonGenericError),
        );
      },
      onSendEmailVerification: () async {
        final ok = await authVm.sendEmailVerification();
        if (!mounted) return;
        final msgL10n = context.l10n;
        _showSnack(
          ok
              ? (authVm.isFirebaseBacked
                  ? msgL10n.profileVerifySentCloud
                  : msgL10n.profileVerifySentLocal)
              : (authVm.errorMessage ?? msgL10n.commonGenericError),
        );
      },
      onReloadVerification: () async {
        final ok = await authVm.reloadUser();
        if (!mounted) return;
        final msgL10n = context.l10n;
        if (!ok) {
          _showSnack(authVm.errorMessage ?? msgL10n.commonGenericError);
          return;
        }
        final verified = authVm.currentUser?.emailVerified ?? false;
        if (verified) {
          if (!authVm.isFirebaseBacked) {
            _showSnack(msgL10n.profileEmailVerified);
          } else if (authVm.lastCloudMirrorSucceeded) {
            _showSnack(msgL10n.profileVerifiedSynced);
          } else {
            _showSnack(
              msgL10n.profileVerifiedOffline(
                authVm.lastCloudMirrorError ?? msgL10n.commonOffline,
              ),
            );
          }
        } else {
          _showSnack(msgL10n.profileStillUnverified);
        }
      },
      onSendPasswordReset: () async {
        final ok = await authVm.sendPasswordReset(user.email);
        if (!mounted) return;
        final msgL10n = context.l10n;
        _showSnack(
          ok
              ? (authVm.isFirebaseBacked
                  ? msgL10n.authResetSentCloud(user.email)
                  : msgL10n.authResetSentLocal)
              : (authVm.errorMessage ?? msgL10n.commonGenericError),
        );
      },
      onToggleDarkMode: themeVm.setDarkMode,
      onChangeLocale: (nextLocale) async {
        await settingsVm.setLocaleCode(nextLocale);
        await authVm.setLocaleCode(nextLocale);
      },
      onChangeCurrency: (nextCurrency) async {
        await settingsVm.setCurrencyCode(nextCurrency);
        await authVm.setCurrencyCode(nextCurrency);
      },
      onRefreshFxRates: () async {
        final ok = await settingsVm.refreshExchangeRates();
        if (!mounted) return;
        final msgL10n = context.l10n;
        _showSnack(ok ? msgL10n.addFxRatesUpdated : msgL10n.addFxRatesFallback);
      },
      onToggleSyncThumbnails: (enabled) async {
        await authVm.setSyncReceiptThumbnails(enabled);
        if (enabled) {
          await syncVm.resetSyncCursor(user.uid);
        }
      },
      onToggleAutoSyncGroupShares: (enabled) async {
        final uid = (authVm.currentUser ?? user).uid;
        await settingsVm.setAutoSyncGroupShares(uid, enabled);
      },
      onLoadByokKey: () {
        final uid = (authVm.currentUser ?? user).uid;
        return quotaService.getUserGeminiApiKey(uid: uid);
      },
      onSaveByokKey: (key) {
        final uid = (authVm.currentUser ?? user).uid;
        return quotaService.setUserGeminiApiKey(key, uid: uid);
      },
      onOpenAiAssistant: _openAiAssistant,
      onOpenRecurringBills: _openRecurringBills,
      onOpenProUpgrade: _openProUpgrade,
      onManageCategories: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ManageCategoriesScreen(),
          ),
        );
      },
      onSyncNow: _syncNow,
      onExportPdf: _exportPdf,
      onExportCsv: _exportCsv,
      onLoadDemoData: () async {
        await financeVm.seedDemoStudentData();
        if (!mounted) return;
        _showSnack(context.l10n.dashSampleLoaded);
      },
      onClearDemoData: () async {
        final currentUser = authVm.currentUser ?? user;
        if (syncVm.isOnline) {
          await syncVm.syncNow(
            user: currentUser,
            silent: true,
            bypassFreeQuota: true,
          );
          if (!mounted) return;
          await financeVm.refreshAll();
          if (!mounted) return;
        }
        final receiptFiles = financeVm.transactions
            .map((t) => t.receiptFile)
            .whereType<String>()
            .toList();
        await financeVm.clearAllUserData();
        for (final fileName in receiptFiles) {
          await widget.cameraService.deleteReceiptFile(fileName);
        }
        final synced = await syncVm.syncNow(
          user: currentUser,
          bypassFreeQuota: true,
        );
        if (!mounted) return;
        final msgL10n = context.l10n;
        _showSnack(
          synced
              ? msgL10n.profileAllClearedSynced
              : msgL10n.profileAllClearedSyncPending(
                  syncVm.localizedErrorMessage(msgL10n) ?? msgL10n.commonOffline,
                ),
        );
      },
      onSignOut: () {
        unawaited(authVm.signOut());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final themeVm = context.watch<ThemeViewModel>();
    final settingsVm = context.watch<SettingsViewModel>();
    final authVm = context.watch<AuthViewModel>();
    final financeVm = context.watch<FinanceViewModel>();
    final syncVm = context.watch<SyncViewModel>();
    final quotaService = context.watch<QuotaService>();
    final groupVm = context.watch<GroupViewModel>();
    final tts = context.watch<TtsSummaryService>();
    final user = authVm.currentUser ?? widget.user;
    final quotaSnap = quotaService.currentSnapshot;
    final groupBadgeCount = groupVm.totalBadgeCount(user.uid);

    final pages = [
      // Tab 0: Dashboard
      DashboardScreen(
        isDarkMode: themeVm.isDarkMode,
        isPro: user.isPro,
        planTier: user.planTier,
        isSpeaking: tts.isSpeaking,
        onToggleTheme: themeVm.toggleTheme,
        onLoadSampleData: () async {
          await financeVm.seedDemoStudentData();
          _showSnack(l10n.dashSampleLoaded);
        },
        onSpeakSummary: _toggleSpeakSummary,
        onOpenAdd: () => _selectTab(2),
        onOpenAddWithReceipt: () => _openAddScreen(autoTriggerCamera: true),
        onOpenHistory: () => _selectTab(1),
        onOpenBudgets: () => _selectTab(3),
        onOpenExport: _openQuickExportSheet,
        onOpenProUpgrade: _openProUpgrade,
        onOpenAiAssistant: _openAiAssistant,
        onAiQuickLogText: (text) => unawaited(
          _openAddScreen(
            initialAiMode: true,
            initialAiPrompt: text.isEmpty ? null : text,
          ),
        ),
        onAiScanReceipt: () => unawaited(
          _openAddScreen(
            initialAiMode: true,
            autoTriggerCamera: true,
            autoAiScanOnReceipt: true,
          ),
        ),
        onOpenBillSplitter: _openBillSplitter,
        onOpenRecurringBills: _openRecurringBills,
        onOpenFinancialHealth: _openFinancialHealth,
        onOpenFamilyGroups: _openFamilyGroups,
        pendingGroupBadgeCount: groupBadgeCount,
        onQuickPayRecurring: _quickPayRecurringRule,
        onEditTransaction: (tx) => _openAddScreen(editing: tx),
        onPreviewReceipt: (tx) => _openReceiptViewer(
          receiptFile: tx.receiptFile,
          thumbBase64: tx.receiptThumbBase64,
          title: tx.note.isNotEmpty ? tx.note : 'Receipt',
        ),
      ),
      // Tab 1: History
      HistoryScreen(
        onOpenAdd: () => _selectTab(2),
        onOpenExport: _openQuickExportSheet,
        onEditTransaction: (tx) => _openAddScreen(editing: tx),
        onPreviewReceipt: (tx) => _openReceiptViewer(
          receiptFile: tx.receiptFile,
          thumbBase64: tx.receiptThumbBase64,
          title: tx.note.isNotEmpty ? tx.note : 'Receipt',
        ),
      ),
      // Tab 2: Quick Add (AI-First dual-mode)
      AddTransactionScreen(
        initialAiMode: true,
        autoAiScanOnReceipt: true,
        onParseQuickText: _handleQuickParseText,
        onCaptureReceipt: () => _handleReceiptPick(fromCamera: true),
        onPickGallery: () => _handleReceiptPick(fromCamera: false),
        onScanReceipt: (file, thumb, bytes, cats) => _handleScanReceipt(
          receiptFile: file,
          thumbBase64: thumb,
          rawBytes: bytes,
          categories: cats,
        ),
        aiScanQuotaLabel: quotaSnap?.formatScanRemainingBadge(
          unlimitedLabel: l10n.quotaUnlimitedCalls,
          formatLeft: l10n.quotaLeftShort,
        ),
        onPreviewReceipt: (file, thumb) {
          unawaited(_openReceiptViewer(receiptFile: file, thumbBase64: thumb));
        },
        onDeleteOrphanReceipt: widget.cameraService.deleteReceiptFile,
        onAfterSaveBudgetCheck: (saved) async {
          if (!mounted) return;
          financeVm.setSelectedMonth(saved.monthKey);
          final afterEvals = _evaluateMonthBudgets(financeVm, saved.monthKey);
          final beforeEvals = _evaluateMonthBudgets(
            financeVm,
            saved.monthKey,
            overrideTransactions: financeVm.transactions
                .where((t) => t.monthKey == saved.monthKey && t.id != saved.id)
                .toList(),
          );
          await BudgetAlertService.showNewlyCrossedAlerts(
            context: context,
            isPro: authVm.isPro,
            before: beforeEvals,
            after: afterEvals,
          );
        },
        onSaved: () {
          if (mounted) {
            _selectTab(0);
          }
        },
      ),
      // Tab 3: Plan (Health + Budgets + Goals + Recurring)
      BudgetsGoalsScreen(
        planTier: user.planTier,
        onOpenProUpgrade: _openProUpgrade,
        onOpenFinancialHealth: _openFinancialHealth,
        onOpenRecurringBills: _openRecurringBills,
      ),
      // Tab 4: Profile & Sync
      ProfileSyncScreen(
        user: user,
        isFirebaseBacked: authVm.isFirebaseBacked,
        isOnline: syncVm.isOnline,
        isSyncing: syncVm.isSyncing,
        formattedLastSynced: syncVm.localizedLastSynced(l10n, localeCode),
        syncStatusMessage: syncVm.localizedStatusMessage(l10n),
        syncErrorMessage: syncVm.localizedErrorMessage(l10n),
        selectedMonthLabel: SpendWiseFormatters.formatMonthLabel(
          financeVm.selectedMonth,
          localeCode: localeCode,
        ),
        monthEntryCount: financeVm.monthTransactions.length,
        activeTransactionCount: financeVm.transactions.length,
        aiUsageSubtitle: quotaSnap != null
            ? _formatProfileAiSubtitle(l10n, quotaSnap)
            : null,
        isDarkMode: themeVm.isDarkMode,
        localeCode: settingsVm.localeCode,
        currencyCode: settingsVm.currencyCode,
        hasLiveFxRates: settingsVm.hasLiveRates,
        isRefreshingFxRates: settingsVm.isRefreshingRates,
        isExportingPdf: _isExportingPdf,
        isExportingCsv: _isExportingCsv,
        onUpdateName: (newName) async {
          final ok = await authVm.updateDisplayName(newName);
          if (ok && authVm.currentUser != null) {
            unawaited(groupVm.syncDirectoryProfile(authVm.currentUser!));
          }
          _showSnack(
            ok
                ? l10n.profileNameUpdated
                : (authVm.errorMessage ?? l10n.commonGenericError),
          );
        },
        onSendEmailVerification: () async {
          final ok = await authVm.sendEmailVerification();
          _showSnack(
            ok
                ? (authVm.isFirebaseBacked
                    ? l10n.profileVerifySentCloud
                    : l10n.profileVerifySentLocal)
                : (authVm.errorMessage ?? l10n.commonGenericError),
          );
        },
        onReloadVerification: () async {
          final ok = await authVm.reloadUser();
          if (!ok) {
            _showSnack(
              authVm.errorMessage ?? l10n.commonGenericError,
            );
            return;
          }
          final verified = authVm.currentUser?.emailVerified ?? false;
          if (verified) {
            if (!authVm.isFirebaseBacked) {
              _showSnack(l10n.profileEmailVerified);
            } else if (authVm.lastCloudMirrorSucceeded) {
              _showSnack(l10n.profileVerifiedSynced);
            } else {
              _showSnack(
                l10n.profileVerifiedOffline(
                  authVm.lastCloudMirrorError ?? l10n.commonOffline,
                ),
              );
            }
          } else {
            _showSnack(l10n.profileStillUnverified);
          }
        },
        onSendPasswordReset: () async {
          final ok = await authVm.sendPasswordReset(user.email);
          _showSnack(
            ok
                ? (authVm.isFirebaseBacked
                    ? l10n.authResetSentCloud(user.email)
                    : l10n.authResetSentLocal)
                : (authVm.errorMessage ?? l10n.commonGenericError),
          );
        },
        onToggleDarkMode: themeVm.setDarkMode,
        onChangeLocale: (nextLocale) async {
          await settingsVm.setLocaleCode(nextLocale);
          await authVm.setLocaleCode(nextLocale);
        },
        onChangeCurrency: (nextCurrency) async {
          await settingsVm.setCurrencyCode(nextCurrency);
          await authVm.setCurrencyCode(nextCurrency);
        },
        onRefreshFxRates: () async {
          final ok = await settingsVm.refreshExchangeRates();
          _showSnack(ok ? l10n.addFxRatesUpdated : l10n.addFxRatesFallback);
        },
        onTogglePro: (enabled) => _applyPlanTierChange(
          enabled ? PlanTier.pro : PlanTier.free,
        ),
        onChangePlanTier: _applyPlanTierChange,
        onToggleSyncThumbnails: (enabled) async {
          await authVm.setSyncReceiptThumbnails(enabled);
          if (enabled) {
            await syncVm.resetSyncCursor(user.uid);
          }
        },
        onOpenProUpgrade: _openProUpgrade,
        onOpenAiAssistant: _openAiAssistant,
        onOpenBillSplitter: _openBillSplitter,
        onOpenRecurringBills: _openRecurringBills,
        onOpenFinancialHealth: _openFinancialHealth,
        onOpenSettings: _openSettings,
        onOpenSettingsSection: (section) =>
            _openSettings(initialSection: section),
        onOpenFamilyGroups: _openFamilyGroups,
        onEditProfile: _openEditProfile,
        onOpenExportReports: _openQuickExportSheet,
        groupCount: groupVm.groups.length,
        pendingGroupBadgeCount: groupBadgeCount,
        autoSyncGroupShares: settingsVm.autoSyncGroupShares,
        hasCustomByokKey:
            (quotaService.cachedCustomApiKey ?? '').trim().isNotEmpty,
        onToggleAutoSyncGroupShares: (enabled) =>
            settingsVm.setAutoSyncGroupShares(user.uid, enabled),
        onLoadByokKey: () => quotaService.getUserGeminiApiKey(uid: user.uid),
        onSaveByokKey: (key) =>
            quotaService.setUserGeminiApiKey(key, uid: user.uid),
        onManageCategories: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ManageCategoriesScreen(),
            ),
          );
        },
        onSyncNow: _syncNow,
        onExportPdf: _exportPdf,
        onExportCsv: _exportCsv,
        onLoadDemoData: () async {
          await financeVm.seedDemoStudentData();
          _showSnack(l10n.dashSampleLoaded);
        },
        onClearDemoData: () async {
          final currentUser = authVm.currentUser ?? user;
          if (syncVm.isOnline) {
            await syncVm.syncNow(
              user: currentUser,
              silent: true,
              bypassFreeQuota: true,
            );
            if (!mounted) return;
            await financeVm.refreshAll();
            if (!mounted) return;
          }
          final receiptFiles = financeVm.transactions
              .map((t) => t.receiptFile)
              .whereType<String>()
              .toList();
          await financeVm.clearAllUserData();
          for (final fileName in receiptFiles) {
            await widget.cameraService.deleteReceiptFile(fileName);
          }
          final synced = await syncVm.syncNow(
            user: currentUser,
            bypassFreeQuota: true,
          );
          _showSnack(
            synced
                ? l10n.profileAllClearedSynced
                : l10n.profileAllClearedSyncPending(
                    syncVm.localizedErrorMessage(l10n) ?? l10n.commonOffline,
                  ),
          );
        },
        onSignOut: () {
          unawaited(authVm.signOut());
        },
      ),
    ];

    return AdaptiveShell(
      selectedIndex: _selectedIndex,
      onDestinationSelected: _selectTab,
      pages: pages,
    );
  }
}

class _SpendWiseSplashScreen extends StatelessWidget {
  const _SpendWiseSplashScreen();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: SpendWiseTheme.authAtmosphereDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SpendWiseBrandMark(size: 72, borderRadius: 22),
              const SizedBox(height: 18),
              Text(
                'SpendWise',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
