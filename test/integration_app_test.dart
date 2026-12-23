import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/data/local/prefs_service.dart';
import 'package:spendwise/data/remote/auth_service.dart';
import 'package:spendwise/data/remote/cloud_sync_backend.dart';
import 'package:spendwise/data/repositories/fake_spendwise_repository.dart';
import 'package:spendwise/models/budget_item.dart';
import 'package:spendwise/models/category_item.dart';
import 'package:spendwise/models/transaction_item.dart';
import 'package:spendwise/models/user_profile.dart';
import 'package:spendwise/services/budget_alert_service.dart';
import 'package:spendwise/theme/spendwise_theme.dart';
import 'package:spendwise/viewmodels/finance_viewmodel.dart';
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
}) {
  return SpendWiseApp(
    firebaseReady: false,
    repository: repo ?? FakeSpendWiseRepository(),
    authService: LocalPreviewAuthService(),
    syncBackend: cloud ?? FakeCloudSyncBackend(),
    prefsService: PrefsService(),
    themeViewModel: themeVm ?? ThemeViewModel(),
  );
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
    for (final label in ['History', 'Add', 'Budgets', 'Profile', 'Home']) {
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

    for (final label in ['Home', 'History', 'Add', 'Budgets', 'Profile']) {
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
}
