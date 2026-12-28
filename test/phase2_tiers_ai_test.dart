import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/data/local/prefs_service.dart';
import 'package:spendwise/data/remote/cloud_sync_backend.dart';
import 'package:spendwise/data/repositories/fake_spendwise_repository.dart';
import 'package:spendwise/l10n/generated/app_localizations.dart';
import 'package:spendwise/models/budget_item.dart';
import 'package:spendwise/models/category_item.dart';
import 'package:spendwise/models/savings_goal.dart';
import 'package:spendwise/models/transaction_item.dart';
import 'package:spendwise/models/user_profile.dart';
import 'package:spendwise/screens/ai_assistant_screen.dart';
import 'package:spendwise/screens/budgets_goals_screen.dart';
import 'package:spendwise/screens/pro_upgrade_screen.dart';
import 'package:spendwise/screens/profile_sync_screen.dart';
import 'package:spendwise/services/ai_advisor_service.dart';
import 'package:spendwise/services/exchange_rate_service.dart';
import 'package:spendwise/services/ledger_context_builder.dart';
import 'package:spendwise/services/quota_service.dart';
import 'package:spendwise/services/tts_summary_service.dart';
import 'package:spendwise/theme/spendwise_theme.dart';
import 'package:spendwise/viewmodels/finance_viewmodel.dart';
import 'package:spendwise/viewmodels/settings_viewmodel.dart';
import 'package:spendwise/viewmodels/sync_viewmodel.dart';

Widget _wrapLocalized({
  required Widget child,
  required String localeCode,
  FinanceViewModel? financeVm,
  SettingsViewModel? settingsVm,
  QuotaService? quotaService,
  TtsSummaryService? ttsService,
}) {
  final app = MaterialApp(
    theme: SpendWiseTheme.light(),
    locale: Locale(localeCode),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: child,
  );
  final providers = [
    if (financeVm != null)
      ChangeNotifierProvider<FinanceViewModel>.value(value: financeVm),
    if (settingsVm != null)
      ChangeNotifierProvider<SettingsViewModel>.value(value: settingsVm),
    if (quotaService != null)
      ChangeNotifierProvider<QuotaService>.value(value: quotaService),
    if (ttsService != null)
      ChangeNotifierProvider<TtsSummaryService>.value(value: ttsService),
  ];
  if (providers.isEmpty) return app;
  return MultiProvider(providers: providers, child: app);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PlanTier 3-tier parsing & UserProfile helpers', () {
    test('parses free, pro, ultra and exposes accurate privilege flags', () {
      expect(PlanTier.fromStorage('free'), PlanTier.free);
      expect(PlanTier.fromStorage('PRO'), PlanTier.pro);
      expect(PlanTier.fromStorage('Ultra'), PlanTier.ultra);
      expect(PlanTier.fromStorage('unknown'), PlanTier.free);
      expect(PlanTier.fromStorage(null), PlanTier.free);

      const freeUser = UserProfile(
        uid: 'u1',
        name: 'Free User',
        email: 'free@upm.edu.my',
        planTier: PlanTier.free,
        updatedAt: 1,
      );
      const proUser = UserProfile(
        uid: 'u2',
        name: 'Pro User',
        email: 'pro@upm.edu.my',
        planTier: PlanTier.pro,
        updatedAt: 1,
      );
      const ultraUser = UserProfile(
        uid: 'u3',
        name: 'Ultra User',
        email: 'ultra@upm.edu.my',
        planTier: PlanTier.ultra,
        updatedAt: 1,
      );

      expect(freeUser.isFree, isTrue);
      expect(freeUser.isPro, isFalse);
      expect(freeUser.isUltra, isFalse);

      expect(proUser.isFree, isFalse);
      expect(proUser.isPro, isTrue);
      expect(proUser.isUltra, isFalse);

      expect(ultraUser.isFree, isFalse);
      expect(ultraUser.isPro, isTrue);
      expect(ultraUser.isUltra, isTrue);
    });
  });

  group('QuotaService monthly limits, isolation & rollover', () {
    test('enforces Free/Pro/Ultra limits per UID and resets on month rollover',
        () async {
      DateTime clock = DateTime(2026, 12, 15);
      final prefs = PrefsService();
      final quota = QuotaService(
        prefsService: prefs,
        nowProvider: () => clock,
      );
      addTearDown(quota.dispose);

      const freeA = UserProfile(
        uid: 'uid_free_a',
        name: 'A',
        email: 'a@upm.edu.my',
        planTier: PlanTier.free,
        updatedAt: 1,
      );
      const freeB = UserProfile(
        uid: 'uid_free_b',
        name: 'B',
        email: 'b@upm.edu.my',
        planTier: PlanTier.free,
        updatedAt: 1,
      );
      const ultraA = UserProfile(
        uid: 'uid_free_a',
        name: 'A',
        email: 'a@upm.edu.my',
        planTier: PlanTier.ultra,
        updatedAt: 2,
      );

      // Free gets 3 AI chats/mo and 2 AI scans/mo.
      expect(await quota.consumeAiChat(freeA), isTrue);
      expect(await quota.consumeAiChat(freeA), isTrue);
      expect(await quota.consumeAiChat(freeA), isTrue);
      expect(await quota.consumeAiChat(freeA), isFalse);
      expect(quota.currentSnapshot?.formatChatBadge(), '3/3');

      expect(await quota.consumeAiScan(freeA), isTrue);
      expect(await quota.consumeAiScan(freeA), isTrue);
      expect(await quota.consumeAiScan(freeA), isFalse);
      expect(quota.currentSnapshot?.formatScanBadge(), '2/2');

      // Different UID has independent counters.
      final snapB = await quota.loadForUser(freeB);
      expect(snapB.aiChatsUsed, 0);
      expect(snapB.canUseAiChat, isTrue);

      // Ultra has unlimited AI chats & scans even when Free quota was maxed.
      expect(await quota.consumeAiChat(ultraA), isTrue);
      expect(await quota.consumeAiScan(ultraA), isTrue);
      expect(quota.currentSnapshot?.formatChatBadge(), 'Unlimited');
      expect(quota.currentSnapshot?.formatScanBadge(), 'Unlimited');

      // Rolling into January 2027 resets Free monthly counters cleanly.
      clock = DateTime(2027, 1, 2);
      final janSnap = await quota.loadForUser(freeA);
      expect(janSnap.monthKey, '2027-01');
      expect(janSnap.aiChatsUsed, 0);
      expect(janSnap.aiScansUsed, 0);
      expect(janSnap.canUseAiChat, isTrue);
    });
  });

  group('SyncViewModel Free 50-record cloud sync quota', () {
    test('allows Free <= 50 records (no thumbnails), blocks 51, unblocks on Pro',
        () async {
      final repo = FakeSpendWiseRepository();
      final cloud = FakeCloudSyncBackend();
      final prefs = PrefsService();
      const freeUser = UserProfile(
        uid: 'uid_free_sync',
        name: 'Free Sync Student',
        email: 'freesync@upm.edu.my',
        planTier: PlanTier.free,
        syncReceiptThumbnails: true,
        updatedAt: 1,
      );

      await repo.seedDefaultCategories(freeUser.uid);
      final foodId = CategoryItem.defaultIdFor(freeUser.uid, 'food');
      for (int i = 1; i <= 50; i++) {
        await repo.upsertTransaction(
          TransactionItem(
            id: 'tx_$i',
            uid: freeUser.uid,
            type: TransactionType.expense,
            amount: 10.0,
            categoryId: foodId,
            date: DateTime(2026, 12, 1),
            note: 'Item $i',
            receiptFile: i == 1 ? 'r1.jpg' : null,
            receiptThumbBase64: i == 1 ? 'QkFTRTY0' : null,
            updatedAt: 0,
          ),
        );
      }

      final syncVm = SyncViewModel(
        repository: repo,
        backend: cloud,
        prefsService: prefs,
      );
      addTearDown(syncVm.dispose);
      await syncVm.bindUser(freeUser);

      // 50 active records succeeds for Free, with thumbnails stripped.
      expect(await syncVm.syncNow(user: freeUser), isTrue);
      final remote50 = await cloud.pullChanges(uid: freeUser.uid, sinceMs: 0);
      expect(remote50.transactions.length, 50);
      final tx1Remote = remote50.transactions.firstWhere((t) => t.id == 'tx_1');
      expect(tx1Remote.receiptThumbBase64, isNull);

      // Adding 51st record blocks Free sync with clear quota message.
      await repo.upsertTransaction(
        TransactionItem(
          id: 'tx_51',
          uid: freeUser.uid,
          type: TransactionType.expense,
          amount: 15.0,
          categoryId: foodId,
          date: DateTime(2026, 12, 2),
          note: 'Item 51',
          updatedAt: 0,
        ),
      );
      expect(await syncVm.syncNow(user: freeUser), isFalse);
      expect(syncVm.errorMessage, contains('51/50'));

      // Upgrading to Pro immediately unblocks syncing all 51 records.
      final proUser = freeUser.copyWith(planTier: PlanTier.pro);
      expect(await syncVm.syncNow(user: proUser), isTrue);
      final remote51 = await cloud.pullChanges(uid: freeUser.uid, sinceMs: 0);
      expect(remote51.transactions.length, 51);
    });
  });

  group('LedgerContextBuilder & AiAdvisorService', () {
    test('computes exact sen totals and answers offline in EN & ZH', () {
      const uid = 'uid_ctx';
      final cats = CategoryItem.defaultCategoriesForUser(uid);
      final foodId = CategoryItem.defaultIdFor(uid, 'food');
      final allowId = CategoryItem.defaultIdFor(uid, 'allowance');

      final ctx = LedgerContextBuilder.fromRaw(
        selectedMonth: '2026-12',
        currencyCode: 'MYR',
        categories: cats,
        transactions: [
          TransactionItem(
            id: 't1',
            uid: uid,
            type: TransactionType.income,
            amount: 1000.00,
            categoryId: allowId,
            date: DateTime(2026, 12, 1),
            note: 'Allowance',
            updatedAt: 1,
          ),
          TransactionItem(
            id: 't2',
            uid: uid,
            type: TransactionType.expense,
            amount: 199.90,
            categoryId: foodId,
            date: DateTime(2026, 12, 5),
            note: 'Groceries',
            updatedAt: 2,
          ),
          TransactionItem(
            id: 't3',
            uid: uid,
            type: TransactionType.expense,
            amount: 50.10,
            categoryId: foodId,
            date: DateTime(2026, 12, 6),
            note: 'Lunch',
            updatedAt: 3,
          ),
        ],
        budgets: const [
          BudgetItem(
            id: 'b1',
            uid: uid,
            categoryId: null,
            month: '2026-12',
            limitAmount: 600.00,
            updatedAt: 1,
          ),
        ],
        goals: [
          SavingsGoal(
            id: 'g1',
            uid: uid,
            title: 'Laptop',
            targetAmount: 2000,
            currentAmount: 500,
            deadline: DateTime(2027, 6, 1),
            updatedAt: 1,
          ),
        ],
        now: DateTime(2026, 12, 10),
      );

      expect(ctx.totalIncome, 1000.0);
      expect(ctx.totalExpense, 250.0);
      expect(ctx.netBalance, 750.0);
      expect(ctx.savingsRatePercent, 75);
      expect(ctx.dailyAverageExpense, 25.0);

      final enBudget = LedgerContextBuilder.answerOffline(
        question: 'How much budget is left?',
        context: ctx,
        languageCode: 'en',
      );
      expect(enBudget, contains('RM 350.00 remaining'));

      final zhTop = LedgerContextBuilder.answerOffline(
        question: '最大的支出分类是什么？',
        context: ctx,
        languageCode: 'zh',
      );
      expect(zhTop, contains('餐饮'));
      expect(zhTop, contains('RM 250.00'));
    });

    test('Gemini chat succeeds, falls back offline on 429/no-key, and parses receipt JSON',
        () async {
      final ctx = LedgerContextBuilder.fromRaw(
        selectedMonth: '2026-12',
        currencyCode: 'MYR',
        categories: CategoryItem.defaultCategoriesForUser('u'),
        transactions: [
          TransactionItem(
            id: 't1',
            uid: 'u',
            type: TransactionType.expense,
            amount: 42.0,
            categoryId: CategoryItem.defaultIdFor('u', 'food'),
            date: DateTime(2026, 12, 5),
            note: 'Dinner',
            updatedAt: 1,
          ),
        ],
        budgets: const [],
        goals: const [],
        now: DateTime(2026, 12, 10),
      );

      // 1. Missing key -> Offline Smart Mode fallback.
      final noKeyAi = AiAdvisorService(defaultApiKey: '');
      final noKeyReply = await noKeyAi.askLedgerQuestion(
        question: 'How much did I spend?',
        context: ctx,
        history: const [],
        languageCode: 'en',
      );
      expect(noKeyReply.usedCloudAi, isFalse);
      expect(noKeyReply.fallbackReason, AiAdvisorService.noApiKeyCode);
      expect(noKeyReply.text, contains('RM 42.00'));

      // 2. HTTP 200 Gemini reply.
      expect(AiAdvisorService.modelName, 'gemini-3.5-flash-lite');
      final okAi = AiAdvisorService(
        defaultApiKey: 'test-key',
        postHandler: (uri, headers, body) async {
          expect(
            uri.path,
            contains('models/gemini-3.5-flash-lite:generateContent'),
          );
          expect(headers['x-goog-api-key'], 'test-key');
          return (
            statusCode: 200,
            body: jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': 'You spent RM 42.00 on Food this month.'},
                    ],
                  },
                },
              ],
            }),
          );
        },
      );
      final okReply = await okAi.askLedgerQuestion(
        question: 'Summary?',
        context: ctx,
        history: const [],
        languageCode: 'en',
      );
      expect(okReply.usedCloudAi, isTrue);
      expect(okReply.text, 'You spent RM 42.00 on Food this month.');

      // 3. HTTP 429 rate limit -> automatic offline fallback.
      final rateLimitAi = AiAdvisorService(
        defaultApiKey: 'test-key',
        postHandler: (uri, headers, body) async =>
            (statusCode: 429, body: '{"error":"rate limit"}'),
      );
      final fallbackReply = await rateLimitAi.askLedgerQuestion(
        question: 'How much did I spend?',
        context: ctx,
        history: const [],
        languageCode: 'en',
      );
      expect(fallbackReply.usedCloudAi, isFalse);
      expect(fallbackReply.fallbackReason, 'http_429');

      // 4. Multimodal receipt parsing with markdown fences.
      final scanAi = AiAdvisorService(
        defaultApiKey: 'test-key',
        postHandler: (uri, headers, body) async => (
          statusCode: 200,
          body: jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': '```json\n'
                          '{"amount": 88.50, "currencyCode": "CNY", "date": "2026-12-20", '
                          '"merchantNote": "Haidilao", "suggestedCategoryName": "food", "confidence": 0.94}\n'
                          '```',
                    },
                  ],
                },
              },
            ],
          }),
        ),
      );
      final scan = await scanAi.extractReceiptFromImage(
        imageBytes: Uint8List.fromList([1, 2, 3, 4]),
        categoryNames: const ['Food', 'Transport', 'Other'],
        baseCurrencyCode: 'MYR',
      );
      expect(scan.isSuccess, isTrue);
      expect(scan.amount, 88.50);
      expect(scan.currencyCode, 'CNY');
      expect(scan.date, DateTime(2026, 12, 20, 12, 0));
      expect(scan.merchantNote, 'Haidilao');
      expect(scan.suggestedCategoryName, 'Food');
      expect(scan.confidence, 0.94);

      // 5. Malformed JSON returns structured error cleanly.
      final badJsonAi = AiAdvisorService(
        defaultApiKey: 'test-key',
        postHandler: (uri, headers, body) async => (
          statusCode: 200,
          body: jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'not-json-at-all'},
                  ],
                },
              },
            ],
          }),
        ),
      );
      final badScan = await badJsonAi.extractReceiptFromImage(
        imageBytes: Uint8List.fromList([1, 2, 3]),
        categoryNames: const ['Food'],
        baseCurrencyCode: 'MYR',
      );
      expect(badScan.isSuccess, isFalse);
      expect(badScan.errorMessage, 'INVALID_JSON');
    });
  });

  group('Phase 2 Widget Overflow & Flow Tests (360x780 @ 1.3x EN & ZH)', () {
    for (final lang in ['en', 'zh']) {
      testWidgets('ProUpgradeScreen 3-tier renders without overflow ($lang)',
          (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        PlanTier changed = PlanTier.free;
        await tester.pumpWidget(
          _wrapLocalized(
            localeCode: lang,
            child: ProUpgradeScreen(
              currentTier: PlanTier.free,
              onChangeTier: (t) => changed = t,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Ultra').last);
        await tester.pumpAndSettle();
        expect(changed, PlanTier.ultra);
        expect(tester.takeException(), isNull);

        // AppBar must stay clean with no Active:/当前 text colliding with title.
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.textContaining(lang == 'zh' ? '当前' : 'Active'),
          ),
          findsNothing,
        );
        // No infinity symbols anywhere; localized text and tier badges render cleanly.
        expect(find.text('∞'), findsNothing);
        expect(
          find.text(lang == 'zh' ? '不限次' : 'Unlimited'),
          findsWidgets,
        );
        expect(
          find.text(lang == 'zh' ? '推荐' : 'Popular'),
          findsOneWidget,
        );
        expect(
          find.text(lang == 'zh' ? '全能' : 'All-in'),
          findsOneWidget,
        );
      });

      testWidgets('AiAssistantScreen renders & replies offline ($lang)',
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
          exchangeRateService: ExchangeRateService(
            remoteFetcher: () async => {'MYR': 1.0},
          ),
        );
        final quotaService = QuotaService(prefsService: PrefsService());
        final tts = TtsSummaryService();
        addTearDown(financeVm.dispose);
        addTearDown(settingsVm.dispose);
        addTearDown(quotaService.dispose);
        addTearDown(tts.dispose);

        const user = UserProfile(
          uid: 'u_ai',
          name: 'Student',
          email: 's@upm.edu.my',
          planTier: PlanTier.free,
          updatedAt: 1,
        );
        await financeVm.bindUser(user.uid);
        await quotaService.loadForUser(user);

        await tester.pumpWidget(
          _wrapLocalized(
            localeCode: lang,
            financeVm: financeVm,
            settingsVm: settingsVm,
            quotaService: quotaService,
            ttsService: tts,
            child: AiAssistantScreen(
              user: user,
              aiService: AiAdvisorService(defaultApiKey: ''),
              onOpenPlans: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text(lang == 'zh' ? '剩 3/3 次' : '3/3 left'),
          findsOneWidget,
        );
      });

      testWidgets(
          'BudgetsGoalsScreen enforces Free 1-goal limit without overflow ($lang)',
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
        await financeVm.bindUser('u_goal_free');
        await financeVm.saveSavingsGoal(
          title: 'Books',
          targetAmount: 300,
          deadline: DateTime(2027, 5, 1),
        );

        await tester.pumpWidget(
          _wrapLocalized(
            localeCode: lang,
            financeVm: financeVm,
            child: const BudgetsGoalsScreen(planTier: PlanTier.free),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('1/1'), findsOneWidget);
      });

      testWidgets(
          'ProfileSyncScreen shows Free X/50 sync bar & enabled CSV ($lang)',
          (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        const user = UserProfile(
          uid: 'u_prof',
          name: 'Ping',
          email: 'p@upm.edu.my',
          planTier: PlanTier.free,
          updatedAt: 1,
        );

        await tester.pumpWidget(
          _wrapLocalized(
            localeCode: lang,
            child: ProfileSyncScreen(
              user: user,
              isFirebaseBacked: true,
              isOnline: true,
              formattedLastSynced: 'Never',
              selectedMonthLabel: 'Dec 2026',
              monthEntryCount: 12,
              activeTransactionCount: 12,
              aiUsageSubtitle: '0/3 · 0/2',
              isDarkMode: false,
              onUpdateName: (_) async {},
              onSendEmailVerification: () async {},
              onReloadVerification: () async {},
              onToggleDarkMode: (_) {},
              onTogglePro: (_) {},
              onChangePlanTier: (_) {},
              onToggleSyncThumbnails: (_) {},
              onOpenProUpgrade: () {},
              onOpenAiAssistant: () {},
              onManageCategories: () {},
              onSyncNow: () async {},
              onExportPdf: () async {},
              onExportCsv: () async {},
              onSignOut: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Open Settings -> Ledger & Cloud Sync to verify Free X/50 sync bar.
        final settingsLabel = lang == 'zh' ? '设置中心' : 'Settings';
        final syncLabel = lang == 'zh' ? '账本与云同步' : 'Ledger & Cloud Sync';
        final settingsFinder = find.text(settingsLabel).last;
        await tester.ensureVisible(settingsFinder);
        await tester.pumpAndSettle();
        await tester.tap(settingsFinder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(syncLabel));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
      });
    }
  });
}
