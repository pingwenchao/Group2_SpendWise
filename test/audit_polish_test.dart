import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/data/local/app_database.dart';
import 'package:spendwise/data/local/group_cache_store.dart';
import 'package:spendwise/data/local/prefs_service.dart';
import 'package:spendwise/data/remote/auth_service.dart';
import 'package:spendwise/data/remote/cloud_sync_backend.dart';
import 'package:spendwise/data/remote/group_sync_backend.dart';
import 'package:spendwise/data/repositories/fake_spendwise_repository.dart';
import 'package:spendwise/data/repositories/spendwise_repository.dart';
import 'package:spendwise/data/repositories/sqlite_spendwise_repository.dart';
import 'package:spendwise/l10n/generated/app_localizations.dart';
import 'package:spendwise/models/category_item.dart';
import 'package:spendwise/models/group_models.dart';
import 'package:spendwise/models/recurring_rule.dart';
import 'package:spendwise/models/transaction_item.dart';
import 'package:spendwise/models/user_profile.dart';
import 'package:spendwise/screens/ai_assistant_screen.dart';
import 'package:spendwise/screens/auth_screen.dart';
import 'package:spendwise/screens/bill_splitter_screen.dart';
import 'package:spendwise/screens/dashboard_screen.dart';
import 'package:spendwise/screens/family_groups_screen.dart';
import 'package:spendwise/screens/financial_health_screen.dart';
import 'package:spendwise/screens/group_detail_screen.dart';
import 'package:spendwise/screens/manage_categories_screen.dart';
import 'package:spendwise/screens/profile_sync_screen.dart';
import 'package:spendwise/screens/recurring_bills_screen.dart';
import 'package:spendwise/services/ai_advisor_service.dart';
import 'package:spendwise/services/bill_splitter_service.dart';
import 'package:spendwise/services/exchange_rate_service.dart';
import 'package:spendwise/services/ledger_context_builder.dart';
import 'package:spendwise/services/quota_service.dart';
import 'package:spendwise/services/tts_summary_service.dart';
import 'package:spendwise/theme/spendwise_theme.dart';
import 'package:spendwise/viewmodels/finance_viewmodel.dart';
import 'package:spendwise/viewmodels/group_viewmodel.dart';
import 'package:spendwise/viewmodels/settings_viewmodel.dart';
import 'package:spendwise/viewmodels/sync_viewmodel.dart';
import 'package:spendwise/widgets/ios_components.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('P0-4: Chinese search matches built-in category labels & localizedDefaultName works',
      () async {
    expect(CategoryItem.localizedDefaultName('Food', 'zh'), '餐饮');
    expect(CategoryItem.localizedDefaultName('Transport', 'zh'), '交通');
    expect(CategoryItem.localizedDefaultName('Food', 'en'), 'Food');
    expect(CategoryItem.localizedDefaultName('MyCafe', 'zh'), 'MyCafe');

    final repo = FakeSpendWiseRepository();
    final vm = FinanceViewModel(repository: repo);
    addTearDown(vm.dispose);
    await vm.bindUser('u_zh_search');
    await vm.saveTransaction(
      type: TransactionType.expense,
      amount: 12,
      categoryId: CategoryItem.defaultIdFor('u_zh_search', 'food'),
      date: DateTime.now(),
      note: 'Nasi lemak',
    );
    await vm.saveTransaction(
      type: TransactionType.expense,
      amount: 5,
      categoryId: CategoryItem.defaultIdFor('u_zh_search', 'transport'),
      date: DateTime.now(),
      note: 'MRT',
    );

    vm.setSearchQuery('餐饮');
    expect(vm.filteredHistoryTransactions.length, 1);
    expect(vm.filteredHistoryTransactions.single.note, 'Nasi lemak');

    vm.setSearchQuery('交通');
    expect(vm.filteredHistoryTransactions.length, 1);
    expect(vm.filteredHistoryTransactions.single.note, 'MRT');
  });

  test(
      'P0-3: Custom category dedup migrates recurring_rules in both SQLite and Fake repos',
      () async {
    // 1. Fake repository
    final fakeRepo = FakeSpendWiseRepository();
    const uid = 'u_dedup_rec';
    await fakeRepo.seedDefaultCategories(uid);
    await fakeRepo.upsertCategory(
      const CategoryItem(
        id: 'cat_old',
        uid: uid,
        name: 'Subs',
        iconCode: CategoryIconCatalog.bills,
        colorValue: CategoryColorPalette.indigo,
        isCustom: true,
        updatedAt: 0,
      ),
    );
    final oldCat =
        (await fakeRepo.getCategories(uid)).firstWhere((c) => c.id == 'cat_old');
    await fakeRepo.upsertRecurringRule(
      RecurringRule(
        id: 'rec_1',
        uid: uid,
        title: 'Netflix',
        amount: 35,
        categoryId: 'cat_old',
        frequency: RecurringFrequency.monthly,
        nextDueDate: DateTime(2027, 1, 15),
        updatedAt: 0,
      ),
    );
    await fakeRepo.mergeRemoteChanges(
      uid: uid,
      bundle: SyncBundle(
        categories: [
          CategoryItem(
            id: 'cat_new',
            uid: uid,
            name: ' subs ',
            iconCode: CategoryIconCatalog.bills,
            colorValue: CategoryColorPalette.emerald,
            isCustom: true,
            updatedAt: oldCat.updatedAt + 500,
          ),
        ],
      ),
    );
    expect(
      (await fakeRepo.getRecurringRules(uid)).single.categoryId,
      'cat_new',
    );

    // 2. Real SQLite repository
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppDatabase.databaseVersion,
        onCreate: AppDatabase.onCreateSchema,
        onUpgrade: AppDatabase.onUpgradeSchema,
      ),
    );
    addTearDown(db.close);
    final sqlRepo = SqliteSpendWiseRepository(db: AppDatabase.forTest(db));
    await sqlRepo.seedDefaultCategories(uid);
    await sqlRepo.upsertCategory(
      const CategoryItem(
        id: 'sql_old',
        uid: uid,
        name: 'Streaming',
        iconCode: CategoryIconCatalog.bills,
        colorValue: CategoryColorPalette.indigo,
        isCustom: true,
        updatedAt: 0,
      ),
    );
    final sqlOld =
        (await sqlRepo.getCategories(uid)).firstWhere((c) => c.id == 'sql_old');
    await sqlRepo.upsertRecurringRule(
      RecurringRule(
        id: 'sql_rec_1',
        uid: uid,
        title: 'Disney+',
        amount: 25,
        categoryId: 'sql_old',
        frequency: RecurringFrequency.monthly,
        nextDueDate: DateTime(2027, 1, 20),
        updatedAt: 0,
      ),
    );
    await sqlRepo.mergeRemoteChanges(
      uid: uid,
      bundle: SyncBundle(
        categories: [
          CategoryItem(
            id: 'sql_new',
            uid: uid,
            name: 'streaming',
            iconCode: CategoryIconCatalog.bills,
            colorValue: CategoryColorPalette.emerald,
            isCustom: true,
            updatedAt: sqlOld.updatedAt + 500,
          ),
        ],
      ),
    );
    expect(
      (await sqlRepo.getRecurringRules(uid)).single.categoryId,
      'sql_new',
    );
  });

  test('P1-11: QuotaService isolates BYOK Gemini keys per UID & clears on sign-out',
      () async {
    final quota = QuotaService(prefsService: PrefsService());
    addTearDown(quota.dispose);
    const uA = UserProfile(
      uid: 'uid_key_a',
      name: 'A',
      email: 'a@upm.edu.my',
      updatedAt: 1,
    );
    const uB = UserProfile(
      uid: 'uid_key_b',
      name: 'B',
      email: 'b@upm.edu.my',
      updatedAt: 1,
    );

    await quota.setUserGeminiApiKey('key-for-A', uid: uA.uid);
    expect(await quota.getUserGeminiApiKey(uid: uA.uid), 'key-for-A');
    expect(await quota.getUserGeminiApiKey(uid: uB.uid), isNull);

    quota.clearSnapshot();
    expect(quota.cachedCustomApiKey, isNull);
  });

  test('P1-11: AiAdvisorService detects PNG and JPEG MIME types from magic bytes',
      () async {
    String? seenMime;
    final ai = AiAdvisorService(
      defaultApiKey: 'k',
      postHandler: (uri, headers, body) async {
        final req = jsonDecode(body) as Map<String, dynamic>;
        final parts = ((req['contents'] as List).first as Map)['parts'] as List;
        seenMime = (parts[1]['inlineData'] as Map)['mimeType'] as String;
        return (
          statusCode: 200,
          body: jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': '{"amount": 10.0, "currencyCode": "MYR"}'},
                  ],
                },
              },
            ],
          }),
        );
      },
    );

    await ai.extractReceiptFromImage(
      imageBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
      categoryNames: const ['Food'],
      baseCurrencyCode: 'MYR',
    );
    expect(seenMime, 'image/png');

    await ai.extractReceiptFromImage(
      imageBytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]),
      categoryNames: const ['Food'],
      baseCurrencyCode: 'MYR',
    );
    expect(seenMime, 'image/jpeg');
  });

  test('P1-6 & P1-10: bypassFreeQuota syncs >50 Free records & locale resets on account switch',
      () async {
    final repo = FakeSpendWiseRepository();
    final cloud = FakeCloudSyncBackend();
    final syncVm = SyncViewModel(
      repository: repo,
      backend: cloud,
      prefsService: PrefsService(),
    );
    addTearDown(syncVm.dispose);
    const freeUser = UserProfile(
      uid: 'uid_over_50',
      name: 'Free',
      email: 'f@upm.edu.my',
      planTier: PlanTier.free,
      updatedAt: 1,
    );
    await repo.seedDefaultCategories(freeUser.uid);
    final foodId = CategoryItem.defaultIdFor(freeUser.uid, 'food');
    for (int i = 0; i < 55; i++) {
      await repo.upsertTransaction(
        TransactionItem(
          id: 't_$i',
          uid: freeUser.uid,
          type: TransactionType.expense,
          amount: 5,
          categoryId: foodId,
          date: DateTime(2026, 12, 1),
          updatedAt: 0,
        ),
      );
    }
    expect(await syncVm.syncNow(user: freeUser), isFalse);
    expect(await syncVm.syncNow(user: freeUser, bypassFreeQuota: true), isTrue);

    final settings = SettingsViewModel(prefsService: PrefsService());
    addTearDown(settings.dispose);
    const userA = UserProfile(
      uid: 'uid_switch_a',
      name: 'User A',
      email: 'a@upm.edu.my',
      localeCode: 'zh',
      updatedAt: 1,
    );
    await settings.syncFromUserProfile(userA);
    expect(settings.localeCode, 'zh');
    await settings.syncFromUserProfile(freeUser);
    expect(settings.localeCode, isNull);
  });

  testWidgets('P0-2: AiAssistantScreen does NOT burn quota on Offline Smart Mode fallback',
      (tester) async {
    final repo = FakeSpendWiseRepository();
    final financeVm = FinanceViewModel(repository: repo);
    final settingsVm = SettingsViewModel(
      prefsService: PrefsService(),
      exchangeRateService: ExchangeRateService(remoteFetcher: () async => {'MYR': 1.0}),
    );
    final quota = QuotaService(prefsService: PrefsService());
    final tts = TtsSummaryService();
    addTearDown(financeVm.dispose);
    addTearDown(settingsVm.dispose);
    addTearDown(quota.dispose);
    addTearDown(tts.dispose);

    const user = UserProfile(
      uid: 'u_no_burn',
      name: 'Test',
      email: 't@upm.edu.my',
      planTier: PlanTier.free,
      updatedAt: 1,
    );
    await financeVm.bindUser(user.uid);
    await quota.loadForUser(user);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: financeVm),
          ChangeNotifierProvider.value(value: settingsVm),
          ChangeNotifierProvider.value(value: quota),
          ChangeNotifierProvider.value(value: tts),
        ],
        child: MaterialApp(
          theme: SpendWiseTheme.light(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: AiAssistantScreen(
            user: user,
            aiService: AiAdvisorService(defaultApiKey: ''),
            onOpenPlans: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('How much did I spend this month?'));
    await tester.pumpAndSettle();
    // Offline fallback must keep remaining quota at 3/3 left (0 used).
    expect(quota.currentSnapshot?.aiChatsUsed, 0);
    expect(find.text('3/3 left'), findsOneWidget);
  });

  for (final lang in ['en', 'zh']) {
    testWidgets(
        'P1-10: DashboardScreen 2x2 Student Hub & RecurringBillsScreen have no overflow ($lang @ 360x780 @ 1.3x)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final repo = FakeSpendWiseRepository();
      final financeVm = FinanceViewModel(repository: repo);
      addTearDown(financeVm.dispose);
      await financeVm.bindUser('u_hub');

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: financeVm,
          child: MaterialApp(
            theme: SpendWiseTheme.light(),
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: DashboardScreen(
              onOpenAdd: () {},
              onOpenAddWithReceipt: () {},
              onOpenBudgets: () {},
              onOpenExport: () {},
              onOpenAiAssistant: () {},
              onOpenFinancialHealth: () {},
              onOpenBillSplitter: () {},
              onOpenRecurringBills: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: financeVm,
          child: MaterialApp(
            theme: SpendWiseTheme.light(),
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const RecurringBillsScreen(planTier: PlanTier.free),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('v3.0.1: TTS stops automatically on bottom tab switch and route push',
      (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final tts = _FakeTtsSummaryService();
    addTearDown(tts.dispose);

    await tester.pumpWidget(
      SpendWiseApp(
        firebaseReady: false,
        repository: FakeSpendWiseRepository(),
        authService: LocalPreviewAuthService(),
        syncBackend: FakeCloudSyncBackend(),
        prefsService: PrefsService(),
        ttsService: tts,
      ),
    );
    await tester.pumpAndSettle();
    final localBtn = find.text('Continue in Local Preview');
    await tester.ensureVisible(localBtn);
    await tester.tap(localBtn);
    await tester.pumpAndSettle();

    // Start speaking from Dashboard -> switch to History -> must stop!
    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pumpAndSettle();
    expect(tts.isSpeaking, isTrue);

    await tester.tap(find.text('History').last);
    await tester.pumpAndSettle();
    expect(tts.isSpeaking, isFalse);
    expect(tts.stopCalls, greaterThanOrEqualTo(1));

    // Switch back to Home, start speaking, push Family Groups route -> must stop!
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pumpAndSettle();
    expect(tts.isSpeaking, isTrue);

    await tester.tap(find.byIcon(Icons.group_rounded).first);
    await tester.pumpAndSettle();
    expect(tts.isSpeaking, isFalse);
  });

  testWidgets('v3.0.1: FinancialHealthScreen passes user.uid when reading BYOK key',
      (tester) async {
    String? capturedOverrideKey;
    final fakeAi = _CapturingAiAdvisorService(
      onAsk: (overrideKey) => capturedOverrideKey = overrideKey,
    );
    final repo = FakeSpendWiseRepository();
    final financeVm = FinanceViewModel(repository: repo);
    final settingsVm = SettingsViewModel(
      prefsService: PrefsService(),
      exchangeRateService: ExchangeRateService(remoteFetcher: () async => {'MYR': 1.0}),
    );
    final quota = QuotaService(prefsService: PrefsService());
    final tts = _FakeTtsSummaryService();
    addTearDown(financeVm.dispose);
    addTearDown(settingsVm.dispose);
    addTearDown(quota.dispose);
    addTearDown(tts.dispose);

    const ultraUser = UserProfile(
      uid: 'uid_health_byok',
      name: 'Ultra Student',
      email: 'u@upm.edu.my',
      planTier: PlanTier.ultra,
      updatedAt: 1,
    );
    await financeVm.bindUser(ultraUser.uid);
    await quota.setUserGeminiApiKey('custom-health-key', uid: ultraUser.uid);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: financeVm),
          ChangeNotifierProvider.value(value: settingsVm),
          ChangeNotifierProvider.value(value: quota),
          ChangeNotifierProvider<TtsSummaryService>.value(value: tts),
        ],
        child: MaterialApp(
          theme: SpendWiseTheme.light(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: FinancialHealthScreen(
            user: ultraUser,
            aiService: fakeAi,
            onOpenPlans: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final btn = find.text('Run AI Diagnosis');
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    await tester.pumpAndSettle();

    expect(capturedOverrideKey, 'custom-health-key');
    expect(tester.takeException(), isNull);
  });

  testWidgets('v3.0.2: SpendWiseBrandMark paints Option A cleanly in Light & Dark themes',
      (tester) async {
    for (final isDark in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: isDark ? SpendWiseTheme.dark() : SpendWiseTheme.light(),
          home: const Scaffold(
            body: Center(
              child: SpendWiseBrandMark(size: 48),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SpendWiseBrandMark), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('v3.0.2: AiAssistantScreen offline pill opens BYOK dialog & reply bubble shows Copy',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = FakeSpendWiseRepository();
    final financeVm = FinanceViewModel(repository: repo);
    final settingsVm = SettingsViewModel(
      prefsService: PrefsService(),
      exchangeRateService: ExchangeRateService(remoteFetcher: () async => {'MYR': 1.0}),
    );
    final quota = QuotaService(prefsService: PrefsService());
    final tts = _FakeTtsSummaryService();
    addTearDown(financeVm.dispose);
    addTearDown(settingsVm.dispose);
    addTearDown(quota.dispose);
    addTearDown(tts.dispose);

    const ultraUser = UserProfile(
      uid: 'uid_ai_v302',
      name: 'Ultra',
      email: 'u@upm.edu.my',
      planTier: PlanTier.ultra,
      updatedAt: 1,
    );
    await financeVm.bindUser(ultraUser.uid);
    await quota.loadForUser(ultraUser);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: financeVm),
          ChangeNotifierProvider.value(value: settingsVm),
          ChangeNotifierProvider.value(value: quota),
          ChangeNotifierProvider<TtsSummaryService>.value(value: tts),
        ],
        child: MaterialApp(
          theme: SpendWiseTheme.light(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: AiAssistantScreen(
            user: ultraUser,
            aiService: AiAdvisorService(defaultApiKey: ''),
            onOpenPlans: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('不限次'), findsOneWidget);
    expect(find.text('对话：不限次'), findsOneWidget);
    expect(find.text('识图：不限次'), findsOneWidget);

    // Tapping the offline pill opens the BYOK key dialog directly.
    await tester.tap(find.text('离线模式 · 点此配置 Key'));
    await tester.pumpAndSettle();
    expect(find.text('Gemini API Key（选填）'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    // Send a quick prompt -> offline reply bubble displays Copy button.
    await tester.tap(find.text('这个月一共花了多少？'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.copy_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v3.0.2: FinancialHealthScreen Mint Aura hero renders cleanly (EN & ZH)',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = FakeSpendWiseRepository();
    final financeVm = FinanceViewModel(repository: repo);
    final settingsVm = SettingsViewModel(
      prefsService: PrefsService(),
      exchangeRateService: ExchangeRateService(remoteFetcher: () async => {'MYR': 1.0}),
    );
    final quota = QuotaService(prefsService: PrefsService());
    final tts = _FakeTtsSummaryService();
    addTearDown(financeVm.dispose);
    addTearDown(settingsVm.dispose);
    addTearDown(quota.dispose);
    addTearDown(tts.dispose);

    const user = UserProfile(
      uid: 'uid_health_v302',
      name: 'Ping',
      email: 'p@upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    await financeVm.bindUser(user.uid);

    for (final lang in ['en', 'zh']) {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: financeVm),
            ChangeNotifierProvider.value(value: settingsVm),
            ChangeNotifierProvider.value(value: quota),
            ChangeNotifierProvider<TtsSummaryService>.value(value: tts),
          ],
          child: MaterialApp(
            theme: SpendWiseTheme.light(),
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: FinancialHealthScreen(
              user: user,
              aiService: AiAdvisorService(defaultApiKey: ''),
              onOpenPlans: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('/100'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('v3.0.2: RecurringBillsScreen Ultra shows count instead of Unlimited',
      (tester) async {
    final repo = FakeSpendWiseRepository();
    final financeVm = FinanceViewModel(repository: repo);
    addTearDown(financeVm.dispose);
    await financeVm.bindUser('uid_rec_ultra');

    for (final (lang, expected) in [('en', '0 rules'), ('zh', '共 0 条')]) {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: financeVm,
          child: MaterialApp(
            theme: SpendWiseTheme.light(),
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const RecurringBillsScreen(planTier: PlanTier.ultra),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(expected), findsOneWidget);
      expect(find.text('Unlimited'), findsNothing);
      expect(find.text('无限制'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('v3.0.2: ProfileSyncScreen plan badge tap invokes onOpenProUpgrade',
      (tester) async {
    int opened = 0;
    const user = UserProfile(
      uid: 'uid_prof_tap',
      name: 'Ping',
      email: 'p@upm.edu.my',
      planTier: PlanTier.ultra,
      updatedAt: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: SpendWiseTheme.light(),
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ProfileSyncScreen(
          user: user,
          isFirebaseBacked: true,
          isOnline: true,
          formattedLastSynced: '刚刚',
          selectedMonthLabel: '2026年12月',
          monthEntryCount: 5,
          isDarkMode: false,
          onUpdateName: (_) async {},
          onSendEmailVerification: () async {},
          onReloadVerification: () async {},
          onToggleDarkMode: (_) {},
          onTogglePro: (_) {},
          onToggleSyncThumbnails: (_) {},
          onOpenProUpgrade: () => opened++,
          onManageCategories: () {},
          onSyncNow: () async {},
          onExportPdf: () async {},
          onExportCsv: () async {},
          onSignOut: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ULTRA'));
    await tester.pumpAndSettle();
    expect(opened, 1);
  });

  testWidgets(
      'v3.0.3: BillSplitterScreen uses AppleSegmentedControl and ManageCategoriesScreen renders cleanly (EN & ZH @ 360x780 @ 1.3x)',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = FakeSpendWiseRepository();
    final financeVm = FinanceViewModel(repository: repo);
    final settingsVm = SettingsViewModel(prefsService: PrefsService());
    addTearDown(financeVm.dispose);
    addTearDown(settingsVm.dispose);
    await financeVm.bindUser('u_v303_ui');

    for (final lang in ['en', 'zh']) {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: financeVm),
            ChangeNotifierProvider.value(value: settingsVm),
          ],
          child: MaterialApp(
            theme: SpendWiseTheme.light(),
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const BillSplitterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppleSegmentedControl<SplitMode>), findsOneWidget);
      expect(find.byType(SegmentedButton<SplitMode>), findsNothing);
      await tester.tap(find.text(lang == 'zh' ? '按人自定义' : 'Custom'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: financeVm,
          child: MaterialApp(
            theme: SpendWiseTheme.light(),
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const ManageCategoriesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(AppleHeaderIconButton),
        ),
        findsOneWidget,
      );
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'v3.0.3: GroupDetailScreen catches backend errors on delete cleanly with SnackBar',
      (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const user = UserProfile(
      uid: 'u_gd_err',
      name: 'Ping',
      email: 'ping@upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    final backend = _FailingDeleteGroupSyncBackend();
    final groupVm = GroupViewModel(
      backend: backend,
      cache: InMemoryGroupCacheStore(),
    );
    final financeVm = FinanceViewModel(repository: FakeSpendWiseRepository());
    final settingsVm = SettingsViewModel(prefsService: PrefsService());
    addTearDown(groupVm.dispose);
    addTearDown(financeVm.dispose);
    addTearDown(settingsVm.dispose);

    await financeVm.bindUser(user.uid);
    await groupVm.bindUser(user);
    final g = await groupVm.createGroup(
      user: user,
      name: 'Error Test Circle',
      type: GroupType.friends,
      currencyCode: 'MYR',
    );
    await groupVm.addSharedExpense(
      group: g,
      paidBy: user,
      title: 'Test Dinner',
      totalAmount: 50.0,
      currencyCode: 'MYR',
      shareAmountsByUid: {user.uid: 50.0},
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: groupVm),
          ChangeNotifierProvider.value(value: financeVm),
          ChangeNotifierProvider.value(value: settingsVm),
        ],
        child: MaterialApp(
          theme: SpendWiseTheme.light(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: GroupDetailScreen(groupId: g.id, user: user),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(AppleHeaderIconButton),
      ),
      findsOneWidget,
    );

    final deleteBtn = find.byIcon(Icons.delete_outline_rounded);
    await tester.dragUntilVisible(
      deleteBtn,
      find.byType(ListView),
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Something went wrong. Please try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'v3.0.5: RecurringBillsScreen has single AppBar add button + AppleSegmentedControl dialog & FamilyGroupsScreen uses AppleHeaderIconButton (EN & ZH @ 360x780 @ 1.3x)',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = FakeSpendWiseRepository();
    final financeVm = FinanceViewModel(repository: repo);
    final groupVm = GroupViewModel(
      backend: FakeGroupSyncBackend(),
      cache: InMemoryGroupCacheStore(),
    );
    final settingsVm = SettingsViewModel(prefsService: PrefsService());
    addTearDown(financeVm.dispose);
    addTearDown(groupVm.dispose);
    addTearDown(settingsVm.dispose);
    const user = UserProfile(
      uid: 'u_v305_ui',
      name: 'Ping',
      email: 'p@upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    await financeVm.bindUser(user.uid);
    await groupVm.bindUser(user);

    for (final lang in ['en', 'zh']) {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: financeVm,
          child: MaterialApp(
            theme: SpendWiseTheme.light(),
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const RecurringBillsScreen(planTier: PlanTier.pro),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FloatingActionButton), findsNothing);
      final appBarAdd = find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(AppleHeaderIconButton),
      );
      expect(appBarAdd, findsOneWidget);
      await tester.tap(appBarAdd);
      await tester.pumpAndSettle();
      expect(find.byType(AppleSegmentedControl<TransactionType>), findsOneWidget);
      expect(find.byType(SegmentedButton<TransactionType>), findsNothing);
      await tester.tap(find.text(lang == 'zh' ? '取消' : 'Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: groupVm),
            ChangeNotifierProvider.value(value: financeVm),
            ChangeNotifierProvider.value(value: settingsVm),
          ],
          child: MaterialApp(
            theme: SpendWiseTheme.light(),
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const FamilyGroupsScreen(user: user),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(AppleHeaderIconButton),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'v3.0.5: AuthScreen password reset dialog is fully localized in Chinese',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SpendWiseTheme.light(),
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: AuthScreen(
          isFirebaseBacked: true,
          onSignIn: (_, _) async => false,
          onRegister: (_, _, _) async => false,
          onSendPasswordReset: (_) async => false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final forgotBtn = find.text('忘记密码？');
    await tester.ensureVisible(forgotBtn);
    await tester.tap(forgotBtn);
    await tester.pumpAndSettle();

    expect(find.text('取消'), findsOneWidget);
    expect(find.text('发送链接'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
    expect(find.text('Send Link'), findsNothing);

    final dialogField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(dialogField, 'ping@upm.edu.my');
    await tester.tap(find.text('发送链接'));
    await tester.pumpAndSettle();

    expect(find.text('无法发送重置邮件，请检查邮箱地址与网络连接后重试。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FailingDeleteGroupSyncBackend extends FakeGroupSyncBackend {
  @override
  Future<void> softDeleteSharedExpense({
    required String groupId,
    required String expenseId,
  }) async {
    throw Exception('network error');
  }
}

class _FakeTtsSummaryService extends TtsSummaryService {
  bool _speaking = false;
  int stopCalls = 0;

  @override
  bool get isSpeaking => _speaking;

  @override
  Future<bool> speakSummary(String text, {String languageCode = 'en'}) async {
    _speaking = true;
    notifyListeners();
    return true;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    if (!_speaking) return;
    _speaking = false;
    notifyListeners();
  }
}

class _CapturingAiAdvisorService extends AiAdvisorService {
  final void Function(String? overrideKey) onAsk;

  _CapturingAiAdvisorService({required this.onAsk}) : super(defaultApiKey: '');

  @override
  Future<AiChatReply> askLedgerQuestion({
    required String question,
    required LedgerSummaryContext context,
    required List<AiChatMessage> history,
    required String languageCode,
    String? overrideApiKey,
  }) async {
    onAsk(overrideApiKey);
    return const AiChatReply(
      text: 'Great job managing your budget!',
      usedCloudAi: true,
    );
  }
}
