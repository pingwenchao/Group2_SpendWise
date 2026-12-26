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
import 'package:spendwise/models/recurring_rule.dart';
import 'package:spendwise/models/transaction_item.dart';
import 'package:spendwise/models/user_profile.dart';
import 'package:spendwise/screens/bill_splitter_screen.dart';
import 'package:spendwise/screens/financial_health_screen.dart';
import 'package:spendwise/screens/recurring_bills_screen.dart';
import 'package:spendwise/services/ai_advisor_service.dart';
import 'package:spendwise/services/bill_splitter_service.dart';
import 'package:spendwise/services/exchange_rate_service.dart';
import 'package:spendwise/services/financial_health_service.dart';
import 'package:spendwise/services/quota_service.dart';
import 'package:spendwise/services/tts_summary_service.dart';
import 'package:spendwise/theme/spendwise_theme.dart';
import 'package:spendwise/viewmodels/finance_viewmodel.dart';
import 'package:spendwise/viewmodels/settings_viewmodel.dart';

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

  group('BillSplitterService', () {
    test('reconciles equal split remainders (100/3) and applies SC 10% + SST 6%',
        () {
      final calcNoTax = BillSplitterService.calculate(
        mode: SplitMode.equal,
        equalSubtotal: 100.0,
        participants: const [
          BillParticipant(id: 'a', name: 'Me'),
          BillParticipant(id: 'b', name: 'Ali'),
          BillParticipant(id: 'c', name: 'Mei'),
        ],
        includeServiceCharge10: false,
        includeSst6: false,
      );
      final sumSen = calcNoTax.shares
          .fold<int>(0, (acc, s) => acc + (s.total * 100).round());
      expect(sumSen, 10000);
      expect(calcNoTax.shares.first.total, 33.34);
      expect(calcNoTax.shares[1].total, 33.33);
      expect(calcNoTax.shares[2].total, 33.33);

      final calcTaxed = BillSplitterService.calculate(
        mode: SplitMode.equal,
        equalSubtotal: 100.0,
        participants: const [
          BillParticipant(id: 'a', name: 'Me'),
          BillParticipant(id: 'b', name: 'Ali'),
        ],
        includeServiceCharge10: true,
        includeSst6: true,
      );
      expect(calcTaxed.serviceCharge, 10.0);
      expect(calcTaxed.sst, 6.0);
      expect(calcTaxed.grandTotal, 116.0);
      expect(calcTaxed.shares.first.total, 58.0);
      expect(calcTaxed.shares.last.total, 58.0);

      final zhSummary = BillSplitterService.formatShareSummary(
        calc: calcTaxed,
        title: 'Mamak',
        currencyCode: 'MYR',
        languageCode: 'zh',
        includeServiceCharge10: true,
        includeSst6: true,
      );
      expect(zhSummary, contains('服务费 10%'));
      expect(zhSummary, contains('SST (6%)'));
      expect(zhSummary, contains('RM 116.00'));
    });

    test('computes custom per-person shares with taxes accurately', () {
      final calc = BillSplitterService.calculate(
        mode: SplitMode.custom,
        equalSubtotal: 0,
        participants: const [
          BillParticipant(id: 'a', name: 'Me', customSubtotal: 20.0),
          BillParticipant(id: 'b', name: 'Friend', customSubtotal: 30.0),
        ],
        includeServiceCharge10: true,
        includeSst6: true,
      );
      expect(calc.subtotal, 50.0);
      expect(calc.serviceCharge, 5.0);
      expect(calc.sst, 3.0);
      expect(calc.grandTotal, 58.0);
      expect(calc.shares[0].total, 23.20);
      expect(calc.shares[1].total, 34.80);
    });
  });

  group('RecurringRule & FinanceViewModel quick-pay + cloud sync', () {
    test('advances weekly (+7d) and monthly (Jan 31 -> Feb 28) and syncs tombstones',
        () async {
      final weeklyNext =
          RecurringFrequency.weekly.nextDueDateAfter(DateTime(2027, 1, 10));
      expect(weeklyNext.day, 17);

      final monthlyClamped =
          RecurringFrequency.monthly.nextDueDateAfter(DateTime(2027, 1, 31));
      expect(monthlyClamped.year, 2027);
      expect(monthlyClamped.month, 2);
      expect(monthlyClamped.day, 28);

      final repoA = FakeSpendWiseRepository();
      final repoB = FakeSpendWiseRepository();
      final cloud = FakeCloudSyncBackend();
      const user = UserProfile(
        uid: 'uid_rec_sync',
        name: 'Rec Student',
        email: 'rec@upm.edu.my',
        planTier: PlanTier.pro,
        updatedAt: 1,
      );

      final vm = FinanceViewModel(
        repository: repoA,
        nowProvider: () => DateTime(2027, 1, 31, 10, 0),
      );
      addTearDown(vm.dispose);
      await vm.bindUser(user.uid);
      final billsId = CategoryItem.defaultIdFor(user.uid, 'bills');

      final rule = await vm.saveRecurringRule(
        title: 'Hostel WiFi',
        amount: 50.0,
        categoryId: billsId,
        frequency: RecurringFrequency.monthly,
        nextDueDate: DateTime(2027, 1, 31),
      );
      expect(vm.upcomingDueRules.map((r) => r.id), [rule.id]);

      // Mark paid logs a real transaction and advances due date to Feb 28.
      final tx = await vm.markRecurringRulePaid(rule.id);
      expect(tx.amount, 50.0);
      expect(tx.note, 'Hostel WiFi');
      expect(vm.recurringRules.single.nextDueDate.month, 2);
      expect(vm.recurringRules.single.nextDueDate.day, 28);

      // Sync A -> Cloud -> B.
      final deltaA = await repoA.getModifiedSince(uid: user.uid, sinceMs: 0);
      await cloud.pushChanges(user: user, bundle: deltaA);
      final remoteForB = await cloud.pullChanges(uid: user.uid, sinceMs: 0);
      await repoB.mergeRemoteChanges(uid: user.uid, bundle: remoteForB);
      expect((await repoB.getRecurringRules(user.uid)).single.title, 'Hostel WiFi');

      // Delete on A -> tombstone syncs to B without resurrection.
      await vm.deleteRecurringRule(rule.id);
      final delDelta = await repoA.getModifiedSince(uid: user.uid, sinceMs: 0);
      await cloud.pushChanges(user: user, bundle: delDelta);
      final delPull = await cloud.pullChanges(uid: user.uid, sinceMs: 0);
      await repoB.mergeRemoteChanges(uid: user.uid, bundle: delPull);
      expect(await repoB.getRecurringRules(user.uid), isEmpty);
    });

    test('QuotaService enforces Free 2 recurring rules limit', () {
      final freeLimits = QuotaService.limitsFor(PlanTier.free);
      final proLimits = QuotaService.limitsFor(PlanTier.pro);
      final ultraLimits = QuotaService.limitsFor(PlanTier.ultra);

      expect(freeLimits.canCreateRecurringRule(0), isTrue);
      expect(freeLimits.canCreateRecurringRule(1), isTrue);
      expect(freeLimits.canCreateRecurringRule(2), isFalse);
      expect(proLimits.canCreateRecurringRule(10), isTrue);
      expect(ultraLimits.canCreateRecurringRule(50), isTrue);
      expect(freeLimits.allowUltraAnomalyDiagnosis, isFalse);
      expect(proLimits.allowUltraAnomalyDiagnosis, isFalse);
      expect(ultraLimits.allowUltraAnomalyDiagnosis, isTrue);
    });
  });

  group('FinancialHealthService', () {
    test('separates healthy vs overspending scores and detects outlier/category spikes',
        () {
      const uid = 'u_health';
      final cats = CategoryItem.defaultCategoriesForUser(uid);
      final foodId = CategoryItem.defaultIdFor(uid, 'food');
      final allowId = CategoryItem.defaultIdFor(uid, 'allowance');

      final healthy = FinancialHealthService.evaluate(
        monthKey: '2026-12',
        currencyCode: 'MYR',
        categories: cats,
        allTransactions: [
          TransactionItem(
            id: 'i1',
            uid: uid,
            type: TransactionType.income,
            amount: 1500,
            categoryId: allowId,
            date: DateTime(2026, 12, 1),
            updatedAt: 1,
          ),
          for (int d = 2; d <= 6; d++)
            TransactionItem(
              id: 'e$d',
              uid: uid,
              type: TransactionType.expense,
              amount: 20,
              categoryId: foodId,
              date: DateTime(2026, 12, d),
              updatedAt: d,
            ),
        ],
        monthBudgets: const [
          BudgetItem(
            id: 'b1',
            uid: uid,
            categoryId: null,
            month: '2026-12',
            limitAmount: 1000,
            updatedAt: 1,
          ),
        ],
        goalsCount: 1,
        recurringCount: 1,
        now: DateTime(2026, 12, 15),
      );

      final overspending = FinancialHealthService.evaluate(
        monthKey: '2026-12',
        currencyCode: 'MYR',
        categories: cats,
        allTransactions: [
          TransactionItem(
            id: 'p_prev',
            uid: uid,
            type: TransactionType.expense,
            amount: 50,
            categoryId: foodId,
            date: DateTime(2026, 11, 10),
            updatedAt: 1,
          ),
          TransactionItem(
            id: 'i1',
            uid: uid,
            type: TransactionType.income,
            amount: 400,
            categoryId: allowId,
            date: DateTime(2026, 12, 1),
            updatedAt: 2,
          ),
          TransactionItem(
            id: 'e1',
            uid: uid,
            type: TransactionType.expense,
            amount: 20,
            categoryId: foodId,
            date: DateTime(2026, 12, 2),
            updatedAt: 3,
          ),
          TransactionItem(
            id: 'e2',
            uid: uid,
            type: TransactionType.expense,
            amount: 25,
            categoryId: foodId,
            date: DateTime(2026, 12, 3),
            updatedAt: 4,
          ),
          TransactionItem(
            id: 'e3',
            uid: uid,
            type: TransactionType.expense,
            amount: 500,
            categoryId: foodId,
            date: DateTime(2026, 12, 4),
            note: 'Concert ticket',
            updatedAt: 5,
          ),
        ],
        monthBudgets: const [
          BudgetItem(
            id: 'b1',
            uid: uid,
            categoryId: null,
            month: '2026-12',
            limitAmount: 300,
            updatedAt: 1,
          ),
        ],
        goalsCount: 0,
        recurringCount: 0,
        now: DateTime(2026, 12, 15),
      );

      expect(healthy.totalScore, greaterThan(overspending.totalScore + 40));
      expect(healthy.totalScore, inInclusiveRange(0, 100));
      expect(healthy.grade, 'A');
      expect(overspending.forecast.isProjectedOverLimit, isTrue);
      expect(overspending.anomaliesEn.length, greaterThanOrEqualTo(2));
    });
  });

  group('Phase 3 Widget Overflow Tests (360x780 @ 1.3x EN & ZH)', () {
    for (final lang in ['en', 'zh']) {
      testWidgets('BillSplitterScreen renders without overflow ($lang)',
          (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(
          _wrapLocalized(
            localeCode: lang,
            child: BillSplitterScreen(onLogMyShare: (_, _) {}),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('RecurringBillsScreen renders Free 2-rule quota ($lang)',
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
        await financeVm.bindUser('u_rec_ui');
        await financeVm.saveRecurringRule(
          title: 'Mobile Plan',
          amount: 35.0,
          categoryId: CategoryItem.defaultIdFor('u_rec_ui', 'bills'),
          frequency: RecurringFrequency.monthly,
          nextDueDate: DateTime.now(),
        );

        await tester.pumpWidget(
          _wrapLocalized(
            localeCode: lang,
            financeVm: financeVm,
            child: const RecurringBillsScreen(planTier: PlanTier.free),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text(lang == 'zh' ? '1/2 条' : '1/2 rules'),
          findsOneWidget,
        );
      });

      testWidgets('FinancialHealthScreen renders Free & Ultra views ($lang)',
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
        final quota = QuotaService(prefsService: PrefsService());
        final tts = TtsSummaryService();
        addTearDown(financeVm.dispose);
        addTearDown(settingsVm.dispose);
        addTearDown(quota.dispose);
        addTearDown(tts.dispose);
        await financeVm.bindUser('u_health_ui');

        const ultraUser = UserProfile(
          uid: 'u_health_ui',
          name: 'Ultra',
          email: 'u@upm.edu.my',
          planTier: PlanTier.ultra,
          updatedAt: 1,
        );

        await tester.pumpWidget(
          _wrapLocalized(
            localeCode: lang,
            financeVm: financeVm,
            settingsVm: settingsVm,
            quotaService: quota,
            ttsService: tts,
            child: FinancialHealthScreen(
              user: ultraUser,
              aiService: AiAdvisorService(defaultApiKey: ''),
              onOpenPlans: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
