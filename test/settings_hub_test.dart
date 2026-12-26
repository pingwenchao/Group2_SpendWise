import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/data/local/prefs_service.dart';
import 'package:spendwise/data/remote/auth_service.dart';
import 'package:spendwise/data/remote/cloud_sync_backend.dart';
import 'package:spendwise/data/repositories/fake_spendwise_repository.dart';
import 'package:spendwise/l10n/generated/app_localizations.dart';
import 'package:spendwise/models/user_profile.dart';
import 'package:spendwise/screens/dashboard_screen.dart';
import 'package:spendwise/screens/settings_screen.dart';
import 'package:spendwise/services/exchange_rate_service.dart';
import 'package:spendwise/services/quota_service.dart';
import 'package:spendwise/theme/spendwise_theme.dart';
import 'package:spendwise/viewmodels/auth_viewmodel.dart';
import 'package:spendwise/viewmodels/finance_viewmodel.dart';
import 'package:spendwise/viewmodels/settings_viewmodel.dart';
import 'package:spendwise/viewmodels/theme_viewmodel.dart';
import 'package:spendwise/widgets/hero_balance_card.dart';

SpendWiseApp _buildTestApp({
  PrefsService? prefsService,
  ThemeViewModel? themeVm,
  SettingsViewModel? settingsVm,
  QuotaService? quotaService,
}) {
  final prefs = prefsService ?? PrefsService();
  return SpendWiseApp(
    firebaseReady: false,
    repository: FakeSpendWiseRepository(),
    authService: LocalPreviewAuthService(),
    syncBackend: FakeCloudSyncBackend(),
    prefsService: prefs,
    themeViewModel: themeVm,
    settingsViewModel: settingsVm,
    quotaService: quotaService,
  );
}

Future<void> _signInLocalPreview(WidgetTester tester) async {
  final btn = find.text('Continue in Local Preview');
  await tester.ensureVisible(btn);
  await tester.tap(btn);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Dashboard gear icon and Profile tile both open SettingsScreen',
      (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();
    await _signInLocalPreview(tester);

    // 1. Open from Dashboard AppBar gear icon.
    await tester.tap(find.byIcon(Icons.settings_rounded).first);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Account & Security'), findsOneWidget);
    expect(find.text('Appearance & Region'), findsOneWidget);
    expect(find.text('Ledger & Cloud Sync'), findsOneWidget);
    expect(find.text('AI & Reports'), findsOneWidget);
    expect(find.text('Data & About'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);

    // 2. Open from Profile tab Settings tile.
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final lang in ['en', 'zh']) {
    testWidgets(
        'All 5 Settings sub-screens render without overflow ($lang @ 360x780 @ 1.3x)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      const user = UserProfile(
        uid: 'u_settings_test',
        name: 'Ping Wenchao',
        email: '226969@student.upm.edu.my',
        planTier: PlanTier.free,
        emailVerified: false,
        updatedAt: 1,
      );

      final data = SettingsViewData(
        user: user,
        isFirebaseBacked: true,
        isOnline: true,
        formattedLastSynced: lang == 'zh' ? '尚未同步' : 'Never synced',
        selectedMonthLabel: '2026-12',
        monthEntryCount: 14,
        activeTransactionCount: 14,
        aiUsageSubtitle: '0/3 · 0/2',
        isDarkMode: false,
        localeCode: lang,
        autoSyncGroupShares: false,
        hasCustomByokKey: false,
        onUpdateName: (_) async {},
        onSendEmailVerification: () async {},
        onReloadVerification: () async {},
        onSendPasswordReset: () async {},
        onToggleDarkMode: (_) {},
        onChangeLocale: (_) async {},
        onChangeCurrency: (_) async {},
        onRefreshFxRates: () async {},
        onToggleSyncThumbnails: (_) {},
        onToggleAutoSyncGroupShares: (_) async {},
        onLoadByokKey: () async => null,
        onSaveByokKey: (_) async {},
        onOpenAiAssistant: () {},
        onOpenRecurringBills: () {},
        onOpenProUpgrade: () {},
        onManageCategories: () {},
        onSyncNow: () async {},
        onExportPdf: () async {},
        onExportCsv: () async {},
        onLoadDemoData: () async {},
        onClearDemoData: () async {},
        onSignOut: () {},
      );

      final sections = [
        SettingsSubSection.account,
        SettingsSubSection.appearance,
        SettingsSubSection.sync,
        SettingsSubSection.aiReports,
        SettingsSubSection.dataAbout,
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: SpendWiseTheme.light(),
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: SettingsScreen(dataBuilder: (_) => data),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (final section in sections) {
        await tester.pumpWidget(
          MaterialApp(
            theme: SpendWiseTheme.light(),
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: SettingsSubScreen(
              section: section,
              dataBuilder: (_) => data,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow in SettingsSubSection.$section ($lang)',
        );
        if (section == SettingsSubSection.sync) {
          expect(find.byType(LinearProgressIndicator), findsOneWidget);
          final switchTile = tester.widget<SwitchListTile>(
            find.byType(SwitchListTile).first,
          );
          expect(switchTile.onChanged, isNull);
          expect(switchTile.value, isFalse);
        }
      }
    });
  }

  testWidgets(
      'Settings Hub toggles Dark Mode, Language, autoSyncGroupShares, and BYOK key reactively',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prefs = PrefsService();
    final themeVm = ThemeViewModel();
    final settingsVm = SettingsViewModel(
      prefsService: prefs,
      exchangeRateService: ExchangeRateService(prefsService: prefs),
    );
    final quotaService = QuotaService(prefsService: prefs);
    await settingsVm.setLocaleCode('en');

    await tester.pumpWidget(
      _buildTestApp(
        prefsService: prefs,
        themeVm: themeVm,
        settingsVm: settingsVm,
        quotaService: quotaService,
      ),
    );
    await tester.pumpAndSettle();
    await _signInLocalPreview(tester);

    // Open Settings Hub.
    await tester.tap(find.byIcon(Icons.settings_rounded).first);
    await tester.pumpAndSettle();

    // 1. Toggle Dark Mode in Appearance & Region.
    await tester.tap(find.text('Appearance & Region'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(themeVm.isDarkMode, isTrue);

    // Switch language EN -> ZH.
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('简体中文'));
    await tester.pumpAndSettle();
    expect(settingsVm.localeCode, 'zh');
    expect(find.text('外观与地区'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 2. Toggle autoSyncGroupShares in Ledger & Cloud Sync.
    await tester.tap(find.text('账本与云同步'));
    await tester.pumpAndSettle();
    final autoSyncSwitch = find.text('自动同步群组账单份额');
    await tester.ensureVisible(autoSyncSwitch);
    await tester.tap(autoSyncSwitch);
    await tester.pumpAndSettle();
    expect(settingsVm.autoSyncGroupShares, isTrue);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 3. Save and clear BYOK key in AI & Reports.
    await tester.tap(find.text('AI 与报表导出'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('个人 Gemini API Key'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'test-byok-123');
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await tester.pumpAndSettle();
    expect(find.text('已在本机保存自定义密钥'), findsOneWidget);
    expect(
      await quotaService.getUserGeminiApiKey(uid: AuthViewModel.localDemoUid),
      'test-byok-123',
    );

    await tester.tap(find.text('个人 Gemini API Key'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '清空'));
    await tester.pumpAndSettle();
    expect(find.text('使用默认内置或离线智能模式'), findsOneWidget);
    expect(
      await quotaService.getUserGeminiApiKey(uid: AuthViewModel.localDemoUid),
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'v2.0.0: Dashboard header stays unclipped with Ultra badge on 360x780 @ 1.3x',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final financeVm = FinanceViewModel(repository: FakeSpendWiseRepository());
    addTearDown(financeVm.dispose);
    await financeVm.bindUser('u_v2_header');

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: financeVm,
        child: MaterialApp(
          theme: SpendWiseTheme.light(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: DashboardScreen(
            isPro: true,
            planTier: PlanTier.ultra,
            pendingGroupBadgeCount: 2,
            onOpenAiAssistant: () {},
            onOpenFamilyGroups: () {},
            onOpenSettings: () {},
            onSpeakSummary: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final titleFinder = find.text('SpendWise');
    expect(titleFinder, findsOneWidget);
    expect(tester.getSize(titleFinder).width, greaterThanOrEqualTo(85));

    // Ultra badge moved inside HeroBalanceCard instead of AppBar.
    final appBarUltra = find.descendant(
      of: find.byType(AppBar),
      matching: find.textContaining('ULTRA'),
    );
    expect(appBarUltra, findsNothing);

    final heroUltra = find.descendant(
      of: find.byType(HeroBalanceCard),
      matching: find.textContaining('ULTRA'),
    );
    expect(heroUltra, findsOneWidget);
  });

  for (final isDark in [false, true]) {
    testWidgets(
        'v2.0.0: All 5 tabs render cleanly in ${isDark ? 'Dark' : 'Light'} mode (360x780 @ 1.3x)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final themeVm = ThemeViewModel();
      await themeVm.setDarkMode(isDark);

      await tester.pumpWidget(_buildTestApp(themeVm: themeVm));
      await tester.pumpAndSettle();
      await _signInLocalPreview(tester);

      for (final label in ['Home', 'History', 'Add', 'Budgets', 'Profile']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow on $label (isDark=$isDark)',
        );
      }
    });
  }
}
