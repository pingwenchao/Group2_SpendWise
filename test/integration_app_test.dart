import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/data/local/prefs_service.dart';
import 'package:spendwise/data/remote/auth_service.dart';
import 'package:spendwise/data/remote/cloud_sync_backend.dart';
import 'package:spendwise/data/repositories/fake_spendwise_repository.dart';
import 'package:spendwise/data/repositories/spendwise_repository.dart';
import 'package:spendwise/models/budget_item.dart';
import 'package:spendwise/models/category_item.dart';
import 'package:spendwise/models/savings_goal.dart';
import 'package:spendwise/models/transaction_item.dart';
import 'package:spendwise/models/user_profile.dart';
import 'package:spendwise/services/budget_alert_service.dart';
import 'package:spendwise/services/exchange_rate_service.dart';
import 'package:spendwise/theme/spendwise_theme.dart';
import 'package:spendwise/utils/formatters.dart';
import 'package:spendwise/viewmodels/auth_viewmodel.dart';
import 'package:spendwise/viewmodels/finance_viewmodel.dart';
import 'package:spendwise/viewmodels/settings_viewmodel.dart';
import 'package:spendwise/viewmodels/sync_viewmodel.dart';
import 'package:spendwise/viewmodels/theme_viewmodel.dart';

Future<void> _signInLocalPreview(WidgetTester tester) async {
  final btn = find.text('Continue in Local Preview');
  await tester.ensureVisible(btn);
  await tester.tap(btn);
  await tester.pumpAndSettle();
}

SpendWiseApp _buildTestApp({
  FakeSpendWiseRepository? repo,
  FakeCloudSyncBackend? cloud,
  ThemeViewModel? themeVm,
  SettingsViewModel? settingsVm,
}) {
  return SpendWiseApp(
    firebaseReady: false,
    repository: repo ?? FakeSpendWiseRepository(),
    authService: LocalPreviewAuthService(),
    syncBackend: cloud ?? FakeCloudSyncBackend(),
    prefsService: PrefsService(),
    themeViewModel: themeVm ?? ThemeViewModel(),
    settingsViewModel: settingsVm,
  );
}

class _FailingPushCloudBackend extends FakeCloudSyncBackend {
  bool shouldFailPush = false;

  @override
  Future<void> pushUserProfile(UserProfile user) async {
    if (shouldFailPush) {
      throw Exception('PERMISSION_DENIED');
    }
    await super.pushUserProfile(user);
  }

  @override
  Future<void> pushChanges({
    required UserProfile user,
    required SyncBundle bundle,
    bool includeThumbnails = false,
  }) async {
    if (shouldFailPush) {
      throw Exception('PERMISSION_DENIED');
    }
    await super.pushChanges(
      user: user,
      bundle: bundle,
      includeThumbnails: includeThumbnails,
    );
  }
}

class _VerifiableFakeAuthService extends LocalPreviewAuthService {
  bool nextReloadVerified = false;
  AuthSessionUser? _seededUser;

  _VerifiableFakeAuthService({AuthSessionUser? initialUser})
      : _seededUser = initialUser;

  @override
  bool get isFirebaseBacked => true;

  @override
  AuthSessionUser? get currentUser => _seededUser ?? super.currentUser;

  @override
  Future<AuthSessionUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await super.register(
      name: name,
      email: email,
      password: password,
    );
    _seededUser = user;
    return user;
  }

  @override
  Future<AuthSessionUser?> reloadUser() async {
    final base = currentUser;
    if (base == null) return null;
    _seededUser = base.copyWith(emailVerified: nextReloadVerified);
    return _seededUser;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Local Preview sign-in loads Dashboard cleanly at 400x840',
      (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await _signInLocalPreview(tester);

    expect(find.text('Net Balance'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'AdaptiveShell switches between NavigationBar and NavigationRail across 600dp',
      (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();
    await _signInLocalPreview(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    // Resize to tablet/landscape >= 600dp.
    tester.view.physicalSize = const Size(820, 900);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Switch through all 5 destinations without exceptions.
    for (final label in ['History', 'Add', 'Plan', 'Profile', 'Home']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'All 5 tabs render without overflow on narrow phone (360x780) at 1.3x text scale',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();
    await _signInLocalPreview(tester);

    for (final label in ['Home', 'History', 'Add', 'Plan', 'Profile']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Overflow on tab $label');
    }
  });

  test('FinanceViewModel.budgetsForMonth returns budgets for requested month',
      () async {
    final repo = FakeSpendWiseRepository();
    final vm = FinanceViewModel(
      repository: repo,
      nowProvider: () => DateTime(2026, 12, 15),
    );
    addTearDown(vm.dispose);

    await vm.bindUser('uid_cross_month');
    await repo.upsertBudget(
      const BudgetItem(
        id: 'b_nov',
        uid: 'uid_cross_month',
        categoryId: null,
        month: '2026-11',
        limitAmount: 400,
        updatedAt: 1,
      ),
    );
    await repo.upsertBudget(
      const BudgetItem(
        id: 'b_dec',
        uid: 'uid_cross_month',
        categoryId: null,
        month: '2026-12',
        limitAmount: 600,
        updatedAt: 2,
      ),
    );
    await vm.refreshAll();

    expect(vm.selectedMonth, '2026-12');
    expect(vm.budgets.map((b) => b.id), ['b_dec']);
    expect(vm.budgetsForMonth('2026-11').map((b) => b.id), ['b_nov']);
    expect(vm.budgetsForMonth('2026-10'), isEmpty);
  });

  test(
      'SyncViewModel updates formattedLastSynced on empty sync and fetches remote profile',
      () async {
    final repo = FakeSpendWiseRepository();
    final cloud = FakeCloudSyncBackend();
    final prefs = PrefsService();
    final syncVm = SyncViewModel(
      repository: repo,
      backend: cloud,
      prefsService: prefs,
    );
    addTearDown(syncVm.dispose);

    const proUser = UserProfile(
      uid: 'uid_empty_sync',
      name: 'Empty Sync Student',
      email: 'empty@student.upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 10,
    );

    await syncVm.bindUser(proUser);
    expect(syncVm.formattedLastSynced, 'Never synced');

    final ok = await syncVm.syncNow(user: proUser);
    expect(ok, isTrue);
    expect(syncVm.lastSyncedAtMs, 0);
    expect(syncVm.formattedLastSynced, isNot('Never synced'));
    expect(syncVm.statusMessage, 'Already up to date.');

    final remoteProfile = await syncVm.fetchRemoteUserProfile(proUser.uid);
    expect(remoteProfile, isNotNull);
    expect(remoteProfile!.isPro, isTrue);
    expect(remoteProfile.uid, proUser.uid);
  });

  test(
      'AuthViewModel mirrors emailVerified and Pro->Free downgrade to cloud backend',
      () async {
    final repo = FakeSpendWiseRepository();
    final cloud = FakeCloudSyncBackend();
    final auth = _VerifiableFakeAuthService();
    final vm = AuthViewModel(
      authService: auth,
      repository: repo,
      syncBackend: cloud,
    );
    addTearDown(vm.dispose);

    final registered = await vm.register(
      name: 'Verified Student',
      email: 'verified@student.upm.edu.my',
      password: 'Password123',
    );
    expect(registered, isTrue);
    final uid = vm.currentUser!.uid;
    expect(cloud.users[uid]?.emailVerified, isFalse);

    // Simulate clicking email verification link then reloading.
    auth.nextReloadVerified = true;
    final reloaded = await vm.reloadUser();
    expect(reloaded, isTrue);
    expect(vm.currentUser!.emailVerified, isTrue);
    expect(cloud.users[uid]?.emailVerified, isTrue);

    // Upgrade to Pro, then downgrade back to Free — cloud must match Free.
    await vm.setPlanTier(PlanTier.pro);
    await Future<void>.delayed(Duration.zero);
    expect(cloud.users[uid]?.planTier, PlanTier.pro);

    await vm.setPlanTier(PlanTier.free);
    await Future<void>.delayed(Duration.zero);
    expect(cloud.users[uid]?.planTier, PlanTier.free);

    // Reconciling with an older remote Pro snapshot must NOT revert Free -> Pro.
    final olderRemotePro = vm.currentUser!.copyWith(
      planTier: PlanTier.pro,
      emailVerified: false,
      updatedAt: vm.currentUser!.updatedAt - 5000,
    );
    final resolved = await vm.applyRemoteProfilePreferences(olderRemotePro);
    expect(resolved?.planTier, PlanTier.free);
    expect(cloud.users[uid]?.planTier, PlanTier.free);
    expect(cloud.users[uid]?.emailVerified, isTrue);
  });

  test('AuthViewModel sets isInitializing when restoring an existing session',
      () async {
    final repo = FakeSpendWiseRepository();
    final auth = _VerifiableFakeAuthService(
      initialUser: const AuthSessionUser(
        uid: 'uid_cached',
        name: 'Cached Student',
        email: 'cached@student.upm.edu.my',
        emailVerified: true,
      ),
    );
    final vm = AuthViewModel(
      authService: auth,
      repository: repo,
    );
    addTearDown(vm.dispose);

    expect(vm.isInitializing, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(vm.isInitializing, isFalse);
    expect(vm.currentUser?.uid, 'uid_cached');
    expect(vm.currentUser?.emailVerified, isTrue);
  });

  test(
      'FakeSpendWiseRepository.mergeRemoteChanges deduplicates same month/category budgets',
      () async {
    final repo = FakeSpendWiseRepository();
    const uid = 'uid_budget_dedup';
    await repo.seedDefaultCategories(uid);

    await repo.upsertBudget(
      const BudgetItem(
        id: 'b_local',
        uid: uid,
        categoryId: null,
        month: '2026-12',
        limitAmount: 500,
        updatedAt: 100,
      ),
    );
    final localBudget = (await repo.getBudgets(uid, month: '2026-12')).single;

    await repo.mergeRemoteChanges(
      uid: uid,
      bundle: SyncBundle(
        budgets: [
          BudgetItem(
            id: 'b_remote_newer',
            uid: uid,
            categoryId: null,
            month: '2026-12',
            limitAmount: 750,
            updatedAt: localBudget.updatedAt + 500,
          ),
        ],
      ),
    );

    final after = await repo.getBudgets(uid, month: '2026-12');
    expect(after.length, 1);
    expect(after.single.id, 'b_remote_newer');
    expect(after.single.limitAmount, 750);
  });

  test('FinanceViewModel.saveSavingsGoal allows updating currentAmount directly',
      () async {
    final repo = FakeSpendWiseRepository();
    final vm = FinanceViewModel(repository: repo);
    addTearDown(vm.dispose);

    await vm.bindUser('uid_goal_edit');
    await vm.saveSavingsGoal(
      title: 'Laptop',
      targetAmount: 2000,
      deadline: DateTime(2027, 6, 1),
    );
    final goal = vm.savingsGoals.single;
    await vm.topUpSavingsGoal(goal.id, 500);
    expect(vm.savingsGoals.single.currentAmount, 500);

    await vm.saveSavingsGoal(
      id: goal.id,
      title: 'Laptop',
      targetAmount: 2000,
      currentAmount: 250,
      deadline: DateTime(2027, 6, 1),
    );
    expect(vm.savingsGoals.single.currentAmount, 250);
  });

  test(
      'C-1 & E-3: reconcileWithCloud preserves remote Pro on fresh login, creates missing cloud doc, and tracks mirror failure',
      () async {
    final repo = FakeSpendWiseRepository();
    final cloud = _FailingPushCloudBackend();
    final auth = _VerifiableFakeAuthService();
    final vm = AuthViewModel(
      authService: auth,
      repository: repo,
      syncBackend: cloud,
    );
    addTearDown(vm.dispose);

    // 1. Fresh device signs in where remote already has Pro + emailVerified=true.
    final signedIn = await vm.signIn(
      email: 'pro@student.upm.edu.my',
      password: 'Password123',
    );
    expect(signedIn, isTrue);
    final uid = vm.currentUser!.uid;
    expect(vm.currentUser!.updatedAt, 0);

    final remotePro = UserProfile(
      uid: uid,
      name: 'Pro Student',
      email: 'pro@student.upm.edu.my',
      planTier: PlanTier.pro,
      emailVerified: true,
      syncReceiptThumbnails: true,
      updatedAt: 50000,
    );
    final reconciled = await vm.reconcileWithCloud(remotePro);
    expect(reconciled?.planTier, PlanTier.pro);
    expect(reconciled?.emailVerified, isTrue);
    expect(reconciled?.syncReceiptThumbnails, isTrue);

    // 2. When remote is null (legacy account without Firestore doc), push creates it.
    cloud.users.clear();
    await vm.reconcileWithCloud(null);
    expect(cloud.users[uid], isNotNull);
    expect(cloud.users[uid]!.emailVerified, isTrue);
    expect(vm.lastCloudMirrorSucceeded, isTrue);

    // 3. When cloud write fails, lastCloudMirrorSucceeded accurately turns false.
    cloud.shouldFailPush = true;
    await vm.reconcileWithCloud(
      remotePro.copyWith(emailVerified: false),
    );
    expect(vm.lastCloudMirrorSucceeded, isFalse);
    expect(vm.lastCloudMirrorError, contains('PERMISSION_DENIED'));
  });

  test('E-3: Defensive model fromMap handles null, string, and ISO dates safely',
      () {
    final tx = TransactionItem.fromMap({
      'id': 'tx_dirty',
      'uid': 'uid_1',
      'type': 'income',
      'amount': '42.50',
      'categoryId': null,
      'date': '2026-12-23T08:30:00Z',
      'note': null,
      'receiptFile': '',
      'updatedAt': 'bad_ts',
      'isDeleted': 'true',
    });
    expect(tx.amount, 42.5);
    expect(tx.type, TransactionType.income);
    expect(tx.receiptFile, isNull);
    expect(tx.isDeleted, isTrue);
    expect(tx.updatedAt, 0);

    final budget = BudgetItem.fromMap({
      'id': 'b_dirty',
      'uid': 'uid_1',
      'month': '2026-12',
      'limitAmount': 'not_a_number',
      'categoryId': '  ',
    });
    expect(budget.limitAmount, 0.0);
    expect(budget.isOverall, isTrue);

    final goal = SavingsGoal.fromMap({
      'id': 'g_dirty',
      'uid': 'uid_1',
      'title': null,
      'targetAmount': double.infinity,
      'currentAmount': '100',
      'deadline': null,
    });
    expect(goal.title, 'Savings Goal');
    expect(goal.targetAmount, 0.0);
    expect(goal.currentAmount, 100.0);
  });

  test('B-3: FinanceViewModel rejects amounts exceeding maximum safe bounds',
      () async {
    final repo = FakeSpendWiseRepository();
    final vm = FinanceViewModel(repository: repo);
    addTearDown(vm.dispose);

    await vm.bindUser('uid_bounds');
    expect(
      () => vm.saveTransaction(
        type: TransactionType.expense,
        amount: FinanceViewModel.maxTransactionAmount + 1,
        categoryId: CategoryItem.otherCategoryIdFor('uid_bounds'),
        date: DateTime(2026, 12, 23),
        note: 'Too big',
      ),
      throwsArgumentError,
    );
    expect(
      () => vm.saveBudget(limitAmount: FinanceViewModel.maxBudgetAmount + 1),
      throwsArgumentError,
    );
    expect(
      () => vm.saveSavingsGoal(
        title: 'Unrealistic',
        targetAmount: FinanceViewModel.maxSavingsGoalAmount + 1,
        deadline: DateTime(2027, 6, 1),
      ),
      throwsArgumentError,
    );

    await vm.saveSavingsGoal(
      title: 'Max Goal',
      targetAmount: 1000,
      currentAmount: FinanceViewModel.maxSavingsGoalAmount - 10,
      deadline: DateTime(2027, 6, 1),
    );
    expect(
      () => vm.topUpSavingsGoal(vm.savingsGoals.single.id, 50),
      throwsArgumentError,
    );
  });

  testWidgets('BudgetAlertService triggers combined Pro alert on 80%/100% cross',
      (tester) async {
    const uid = 'uid_alert';
    final foodId = CategoryItem.defaultIdFor(uid, 'food');
    final categories = {
      for (final c in CategoryItem.defaultCategoriesForUser(uid)) c.id: c,
    };
    const budgets = [
      BudgetItem(
        id: 'b_overall',
        uid: uid,
        categoryId: null,
        month: '2026-12',
        limitAmount: 100,
        updatedAt: 1,
      ),
      BudgetItem(
        id: 'b_food',
        uid: uid,
        categoryId: null,
        month: '2026-12',
        limitAmount: 100,
        updatedAt: 1,
      ),
    ];
    final foodBudgets = [
      budgets.first,
      BudgetItem(
        id: 'b_food_cat',
        uid: uid,
        categoryId: foodId,
        month: '2026-12',
        limitAmount: 100,
        updatedAt: 1,
      ),
    ];
    final beforeTxs = [
      TransactionItem(
        id: 't1',
        uid: uid,
        type: TransactionType.expense,
        amount: 79,
        categoryId: foodId,
        date: DateTime(2026, 12, 10),
        updatedAt: 1,
      ),
    ];
    final afterTxs = [
      ...beforeTxs,
      TransactionItem(
        id: 't2',
        uid: uid,
        type: TransactionType.expense,
        amount: 21,
        categoryId: foodId,
        date: DateTime(2026, 12, 12),
        updatedAt: 2,
      ),
    ];

    final before = BudgetAlertService.evaluateAll(
      budgets: foodBudgets,
      monthTransactions: beforeTxs,
      categoryById: categories,
    );
    final after = BudgetAlertService.evaluateAll(
      budgets: foodBudgets,
      monthTransactions: afterTxs,
      categoryById: categories,
    );
    final crossed = BudgetAlertService.detectNewlyCrossedAlerts(
      before: before,
      after: after,
    );
    expect(crossed.length, 2);
    expect(crossed.every((e) => e.status == SpendWiseStatus.overBudget), isTrue);

    await tester.pumpWidget(
      MaterialApp(
        theme: SpendWiseTheme.light(),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => BudgetAlertService.showNewlyCrossedAlerts(
                  context: ctx,
                  isPro: true,
                  before: before,
                  after: after,
                ),
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Trigger'));
    await tester.pumpAndSettle();

    expect(find.text('Budget alert'), findsOneWidget);
    expect(find.text('Overall Monthly Budget'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
  });

  test('SyncViewModel integrates Pro cloud sync end-to-end with FakeBackend',
      () async {
    final repo = FakeSpendWiseRepository();
    final cloud = FakeCloudSyncBackend();
    final prefs = PrefsService();
    final syncVm = SyncViewModel(
      repository: repo,
      backend: cloud,
      prefsService: prefs,
    );
    addTearDown(syncVm.dispose);

    const proUser = UserProfile(
      uid: 'uid_pro_sync',
      name: 'Ping Wenchao',
      email: '226969@student.upm.edu.my',
      planTier: PlanTier.pro,
      syncReceiptThumbnails: false,
      updatedAt: 1,
    );

    await repo.seedDefaultCategories(proUser.uid);
    await repo.upsertTransaction(
      TransactionItem(
        id: 'tx_sync_1',
        uid: proUser.uid,
        type: TransactionType.expense,
        amount: 12.00,
        categoryId: CategoryItem.defaultIdFor(proUser.uid, 'food'),
        date: DateTime(2026, 12, 22),
        note: 'Campus lunch',
        updatedAt: 0,
      ),
    );

    await syncVm.bindUser(proUser);
    final ok = await syncVm.syncNow(user: proUser);
    expect(ok, isTrue);
    expect(syncVm.lastSyncedAtMs, greaterThan(0));
    expect(syncVm.statusMessage, contains('Synced'));
  });

  testWidgets('Theme toggle and Sign Out flow return cleanly to AuthScreen',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final themeVm = ThemeViewModel();
    await tester.pumpWidget(_buildTestApp(themeVm: themeVm));
    await tester.pumpAndSettle();

    await _signInLocalPreview(tester);
    await themeVm.toggleTheme();
    await tester.pumpAndSettle();
    expect(themeVm.isDarkMode, isTrue);

    // Go to Profile tab and sign out.
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();

    final signOutBtn = find.text('Sign Out');
    await tester.ensureVisible(signOutBtn);
    await tester.tap(signOutBtn);
    await tester.pumpAndSettle();

    // Confirm sign-out dialog if shown.
    final dialogConfirm = find.widgetWithText(FilledButton, 'Sign Out');
    if (dialogConfirm.evaluate().isNotEmpty) {
      await tester.tap(dialogConfirm);
      await tester.pumpAndSettle();
    }

    expect(find.text('Continue in Local Preview'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Phase 1: All 5 tabs render in Chinese (zh) + CNY at 360x780 @ 1.3x scale without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() => SpendWiseFormatters.activeCurrencyCode = 'MYR');

    final settingsVm = SettingsViewModel(
      prefsService: PrefsService(),
      exchangeRateService: ExchangeRateService(
        remoteFetcher: () async => {'MYR': 1.0, 'CNY': 1.6},
      ),
    );
    await settingsVm.setLocaleCode('zh');
    await settingsVm.setCurrencyCode('CNY');

    await tester.pumpWidget(_buildTestApp(settingsVm: settingsVm));
    await tester.pumpAndSettle();

    final localBtn = find.text('以本地预览模式继续');
    await tester.ensureVisible(localBtn);
    await tester.tap(localBtn);
    await tester.pumpAndSettle();

    expect(find.text('本月结余'), findsOneWidget);
    for (final label in ['首页', '账单', '记账', '规划', '我的']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'ZH overflow on tab $label');
    }
  });

  testWidgets(
      'Phase 1: Quick Add converts foreign currency (100 CNY -> MYR) and stores original metadata',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => SpendWiseFormatters.activeCurrencyCode = 'MYR');

    final repo = FakeSpendWiseRepository();
    final fx = ExchangeRateService(
      remoteFetcher: () async => {'MYR': 1.0, 'CNY': 1.60},
    );
    await fx.refreshRates();
    final settingsVm = SettingsViewModel(
      prefsService: PrefsService(),
      exchangeRateService: fx,
    );
    await settingsVm.setLocaleCode('en');
    await settingsVm.setCurrencyCode('MYR');

    await tester.pumpWidget(_buildTestApp(repo: repo, settingsVm: settingsVm));
    await tester.pumpAndSettle();
    await _signInLocalPreview(tester);

    // Go to Quick Add tab and switch from AI Quick Log to Manual FX form.
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manual'));
    await tester.pumpAndSettle();

    // Switch entry currency to CNY.
    await tester.tap(find.text('RM').first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('CNY · Chinese Yuan'));
    await tester.pumpAndSettle();

    // Tap +¥100 quick chip and save.
    await tester.tap(find.text('+¥100'));
    await tester.pumpAndSettle();
    expect(find.text('Converted: RM 62.50'), findsOneWidget);

    final saveBtn = find.text('Save Expense');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    final txs = await repo.getTransactions(AuthViewModel.localDemoUid);
    expect(txs.length, 1);
    expect(txs.single.amount, 62.50);
    expect(txs.single.originalAmount, 100.0);
    expect(txs.single.originalCurrency, 'CNY');
    expect(tester.takeException(), isNull);
  });

  test(
      'Bugfix 1: Pro delete and undo automatically sync isDeleted to Cloud without manual Sync Now',
      () async {
    final repo = FakeSpendWiseRepository();
    final cloud = FakeCloudSyncBackend();
    final prefs = PrefsService();
    const proUser = UserProfile(
      uid: 'uid_autosync_del',
      name: 'Auto Sync Student',
      email: 'auto@student.upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );

    late FinanceViewModel financeVm;
    final syncVm = SyncViewModel(
      repository: repo,
      backend: cloud,
      prefsService: prefs,
      autoSyncDebounce: const Duration(milliseconds: 20),
    );
    financeVm = FinanceViewModel(
      repository: repo,
      onDataMutated: () => syncVm.scheduleAutoSync(proUser),
    );
    addTearDown(syncVm.dispose);
    addTearDown(financeVm.dispose);

    await syncVm.bindUser(proUser);
    await financeVm.bindUser(proUser.uid);

    // 1. Create a transaction -> auto-sync pushes isDeleted: false.
    final created = await financeVm.saveTransaction(
      type: TransactionType.expense,
      amount: 15.00,
      categoryId: CategoryItem.defaultIdFor(proUser.uid, 'food'),
      date: DateTime(2026, 12, 23),
      note: 'Auto-sync chicken rice',
    );
    await Future<void>.delayed(const Duration(milliseconds: 80));

    final afterCreate = await cloud.pullChanges(uid: proUser.uid, sinceMs: 0);
    final cloudCreated =
        afterCreate.transactions.firstWhere((t) => t.id == created.id);
    expect(cloudCreated.isDeleted, isFalse);

    // 2. Delete the transaction -> auto-sync MUST push isDeleted: true automatically.
    await financeVm.deleteTransaction(created.id);
    await Future<void>.delayed(const Duration(milliseconds: 80));

    final afterDelete = await cloud.pullChanges(uid: proUser.uid, sinceMs: 0);
    final cloudDeleted =
        afterDelete.transactions.firstWhere((t) => t.id == created.id);
    expect(cloudDeleted.isDeleted, isTrue);

    // 3. Undo delete -> auto-sync MUST push isDeleted: false back.
    await financeVm.restoreTransaction(created);
    await Future<void>.delayed(const Duration(milliseconds: 80));

    final afterRestore = await cloud.pullChanges(uid: proUser.uid, sinceMs: 0);
    final cloudRestored =
        afterRestore.transactions.firstWhere((t) => t.id == created.id);
    expect(cloudRestored.isDeleted, isFalse);
  });

  testWidgets(
      'Bugfix 2: Phone landscape (800x360) wraps NavigationRail in SingleChildScrollView with all 5 tabs reachable (EN & ZH @ 1.3x)',
      (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() => SpendWiseFormatters.activeCurrencyCode = 'MYR');

    // English landscape
    final enSettings = SettingsViewModel(prefsService: PrefsService());
    await enSettings.setLocaleCode('en');
    await tester.pumpWidget(_buildTestApp(settingsVm: enSettings));
    await tester.pumpAndSettle();
    await _signInLocalPreview(tester);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(NavigationRail),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    for (final label in ['Home', 'History', 'Add', 'Plan', 'Profile']) {
      final item = find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text(label),
      );
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Landscape EN overflow on $label');
    }

    // Chinese landscape
    await enSettings.setLocaleCode('zh');
    await tester.pumpAndSettle();
    for (final label in ['首页', '账单', '记账', '规划', '我的']) {
      final item = find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text(label),
      );
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Landscape ZH overflow on $label');
    }
  });

  test(
      'Sync hardening: auto-sync surfaces backend errors and clears them on recovery',
      () async {
    final repo = FakeSpendWiseRepository();
    final cloud = _FailingPushCloudBackend()..shouldFailPush = true;
    final prefs = PrefsService();
    const proUser = UserProfile(
      uid: 'uid_autosync_err',
      name: 'Error Visibility Student',
      email: 'err@student.upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );

    final syncVm = SyncViewModel(
      repository: repo,
      backend: cloud,
      prefsService: prefs,
      autoSyncDebounce: const Duration(milliseconds: 20),
    );
    addTearDown(syncVm.dispose);

    await syncVm.bindUser(proUser);
    syncVm.scheduleAutoSync(proUser);
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(syncVm.errorMessage, contains('PERMISSION_DENIED'));
    expect(syncVm.statusMessage, isNull);

    // Recover and ensure stale error clears automatically on silent sync success.
    cloud.shouldFailPush = false;
    syncVm.scheduleAutoSync(proUser);
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(syncVm.errorMessage, isNull);
  });

  test(
      'Sync hardening: Clear Data pulls cloud-only records first and pushes isDeleted tombstones immediately',
      () async {
    final repo = FakeSpendWiseRepository();
    final cloud = FakeCloudSyncBackend();
    final prefs = PrefsService();
    const proUser = UserProfile(
      uid: 'uid_clear_cloud',
      name: 'Clear Cloud Student',
      email: 'clear@student.upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );

    // Seed 7 transactions that live ONLY in the cloud (not yet in local SQLite).
    final cloudOnlyTxs = [
      for (int i = 1; i <= 7; i++)
        TransactionItem(
          id: 'tx_cloud_$i',
          uid: proUser.uid,
          type: TransactionType.expense,
          amount: 10.0 * i,
          categoryId: CategoryItem.defaultIdFor(proUser.uid, 'food'),
          date: DateTime(2026, 12, i),
          note: 'Cloud demo bill $i',
          updatedAt: 100 + i,
        ),
    ];
    await cloud.pushChanges(
      user: proUser,
      bundle: SyncBundle(transactions: cloudOnlyTxs),
    );

    final syncVm = SyncViewModel(
      repository: repo,
      backend: cloud,
      prefsService: prefs,
    );
    final financeVm = FinanceViewModel(
      repository: repo,
      onDataMutated: () => syncVm.scheduleAutoSync(proUser),
    );
    addTearDown(syncVm.dispose);
    addTearDown(financeVm.dispose);

    await syncVm.bindUser(proUser);
    await financeVm.bindUser(proUser.uid);
    expect(financeVm.transactions, isEmpty);

    // Execute the same pull -> clearAllUserData -> syncNow sequence as app.dart.
    await syncVm.syncNow(user: proUser, silent: true);
    await financeVm.refreshAll();
    expect(financeVm.transactions.length, 7);

    await financeVm.clearAllUserData();
    final pushed = await syncVm.syncNow(user: proUser);
    expect(pushed, isTrue);

    final remoteAfterClear = await cloud.pullChanges(uid: proUser.uid, sinceMs: 0);
    expect(remoteAfterClear.transactions.length, 7);
    expect(
      remoteAfterClear.transactions.every((t) => t.isDeleted),
      isTrue,
    );

    // Subsequent sync must NOT resurrect any deleted record.
    await syncVm.syncNow(user: proUser, silent: true);
    await financeVm.refreshAll();
    expect(financeVm.transactions, isEmpty);
  });
}
