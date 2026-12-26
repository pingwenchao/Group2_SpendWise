import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/data/local/app_database.dart';
import 'package:spendwise/data/local/group_cache_store.dart';
import 'package:spendwise/data/local/prefs_service.dart';
import 'package:spendwise/data/remote/group_sync_backend.dart';
import 'package:spendwise/data/repositories/fake_spendwise_repository.dart';
import 'package:spendwise/l10n/generated/app_localizations.dart';
import 'package:spendwise/models/group_models.dart';
import 'package:spendwise/models/user_profile.dart';
import 'package:spendwise/screens/bill_splitter_screen.dart';
import 'package:spendwise/screens/family_groups_screen.dart';
import 'package:spendwise/screens/group_detail_screen.dart';
import 'package:spendwise/services/exchange_rate_service.dart';
import 'package:spendwise/services/quota_service.dart';
import 'package:spendwise/theme/spendwise_theme.dart';
import 'package:spendwise/viewmodels/finance_viewmodel.dart';
import 'package:spendwise/viewmodels/group_viewmodel.dart';
import 'package:spendwise/viewmodels/settings_viewmodel.dart';
import 'package:spendwise/widgets/hero_balance_card.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('SQLite v1 -> v5 and v4 -> v5 migrations create group cache tables',
      () async {
    final db1 = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(version: 1, singleInstance: false),
    );
    await db1.execute('''
      CREATE TABLE users (
        uid TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        planTier TEXT NOT NULL DEFAULT 'free',
        emailVerified INTEGER NOT NULL DEFAULT 0,
        syncReceiptThumbnails INTEGER NOT NULL DEFAULT 0,
        updatedAt INTEGER NOT NULL
      )
    ''');
    await db1.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY, uid TEXT NOT NULL, name TEXT NOT NULL,
        iconCode INTEGER NOT NULL, colorValue INTEGER NOT NULL,
        isCustom INTEGER NOT NULL DEFAULT 0, updatedAt INTEGER NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db1.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY, uid TEXT NOT NULL, type TEXT NOT NULL,
        amount REAL NOT NULL, categoryId TEXT NOT NULL, date INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '', receiptFile TEXT, receiptThumbBase64 TEXT,
        updatedAt INTEGER NOT NULL, isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db1.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY, uid TEXT NOT NULL, categoryId TEXT,
        month TEXT NOT NULL, limitAmount REAL NOT NULL,
        updatedAt INTEGER NOT NULL, isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db1.execute('''
      CREATE TABLE savings_goals (
        id TEXT PRIMARY KEY, uid TEXT NOT NULL, title TEXT NOT NULL,
        targetAmount REAL NOT NULL, currentAmount REAL NOT NULL DEFAULT 0,
        deadline INTEGER NOT NULL, updatedAt INTEGER NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await AppDatabase.onUpgradeSchema(db1, 1, 5);
    final tables1 = (await db1.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'",
    ))
        .map((r) => r['name'] as String)
        .toSet();
    expect(tables1, contains(AppDatabase.tableCachedGroups));
    expect(tables1, contains(AppDatabase.tableCachedSharedExpenses));

    final appDb = AppDatabase.forTest(db1);
    final cache = SqliteGroupCacheStore(db: appDb);
    final now = DateTime.now().millisecondsSinceEpoch;
    final sampleGroup = SpendGroup(
      id: 'g_cache_1',
      name: 'Dorm 302',
      type: GroupType.roommates,
      ownerUid: 'u1',
      currencyCode: 'MYR',
      inviteCode: 'ABC234',
      memberUids: ['u1'],
      members: {
        'u1': GroupMember(
          uid: 'u1',
          name: 'Ping',
          email: 'p@upm.edu.my',
          role: 'owner',
          joinedAt: now,
        ),
      },
      createdAt: now,
      updatedAt: now,
    );
    await cache.saveGroups('u1', [sampleGroup]);
    final loadedGroups = await cache.loadGroups('u1');
    expect(loadedGroups.length, 1);
    expect(loadedGroups.single.inviteCode, 'ABC234');

    final sampleExp = SharedExpense(
      id: 'e_cache_1',
      groupId: 'g_cache_1',
      title: 'Electricity',
      paidByUid: 'u1',
      paidByName: 'Ping',
      totalAmount: 90.0,
      date: DateTime(2026, 12, 20),
      shares: {
        'u1': const SharedExpenseShare(uid: 'u1', name: 'Ping', amount: 45.0),
      },
      createdAt: now,
      updatedAt: now,
    );
    await cache.saveGroupExpenses('u1', 'g_cache_1', [sampleExp]);
    final loadedExps = await cache.loadGroupExpenses('u1', 'g_cache_1');
    expect(loadedExps.length, 1);
    expect(loadedExps.single.totalAmount, 90.0);

    await cache.clearForUser('u1');
    expect(await cache.loadGroups('u1'), isEmpty);
    expect(await cache.loadGroupExpenses('u1', 'g_cache_1'), isEmpty);
    await db1.close();

    // v4 -> v5 migration check
    final db4 = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(version: 4, singleInstance: false),
    );
    await AppDatabase.onCreateSchema(db4, 4);
    await db4.execute('DROP TABLE IF EXISTS ${AppDatabase.tableCachedGroups}');
    await db4.execute(
      'DROP TABLE IF EXISTS ${AppDatabase.tableCachedSharedExpenses}',
    );
    await AppDatabase.onUpgradeSchema(db4, 4, 5);
    final tables4 = (await db4.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'",
    ))
        .map((r) => r['name'] as String)
        .toSet();
    expect(tables4, contains(AppDatabase.tableCachedGroups));
    expect(tables4, contains(AppDatabase.tableCachedSharedExpenses));
    await db4.close();
  });

  test('GroupSettlementCalculator computes minimal sen-exact transfers', () {
    const members = {
      'u_a': GroupMember(uid: 'u_a', name: 'A', email: 'a@x', joinedAt: 1),
      'u_b': GroupMember(uid: 'u_b', name: 'B', email: 'b@x', joinedAt: 1),
      'u_c': GroupMember(uid: 'u_c', name: 'C', email: 'c@x', joinedAt: 1),
    };
    final expenses = [
      SharedExpense(
        id: 'e1',
        groupId: 'g1',
        title: 'Dinner',
        paidByUid: 'u_a',
        paidByName: 'A',
        totalAmount: 90.0,
        date: DateTime(2026, 12, 1),
        shares: const {
          'u_a': SharedExpenseShare(
            uid: 'u_a',
            name: 'A',
            amount: 30.0,
            settled: true,
          ),
          'u_b': SharedExpenseShare(uid: 'u_b', name: 'B', amount: 30.0),
          'u_c': SharedExpenseShare(uid: 'u_c', name: 'C', amount: 30.0),
        },
        createdAt: 1,
        updatedAt: 1,
      ),
      SharedExpense(
        id: 'e2',
        groupId: 'g1',
        title: 'Coffee',
        paidByUid: 'u_b',
        paidByName: 'B',
        totalAmount: 20.0,
        date: DateTime(2026, 12, 2),
        shares: const {
          'u_a': SharedExpenseShare(uid: 'u_a', name: 'A', amount: 10.0),
          'u_b': SharedExpenseShare(
            uid: 'u_b',
            name: 'B',
            amount: 10.0,
            settled: true,
          ),
        },
        createdAt: 2,
        updatedAt: 2,
      ),
      // Already settled share must be excluded.
      SharedExpense(
        id: 'e3',
        groupId: 'g1',
        title: 'Settled snack',
        paidByUid: 'u_c',
        paidByName: 'C',
        totalAmount: 10.0,
        date: DateTime(2026, 12, 3),
        shares: const {
          'u_a': SharedExpenseShare(
            uid: 'u_a',
            name: 'A',
            amount: 10.0,
            settled: true,
          ),
        },
        createdAt: 3,
        updatedAt: 3,
      ),
    ];

    final transfers = GroupSettlementCalculator.computeTransfers(
      expenses,
      members,
    );
    // Net balances: A = +60 - 10 = +50; B = -30 + 10 = -20; C = -30.
    expect(transfers.length, 2);
    expect(transfers[0].fromUid, 'u_c');
    expect(transfers[0].toUid, 'u_a');
    expect(transfers[0].amount, 30.0);
    expect(transfers[1].fromUid, 'u_b');
    expect(transfers[1].toUid, 'u_a');
    expect(transfers[1].amount, 20.0);
  });

  test(
      'Multi-user email invite accept/decline and 6-char code join + regeneration',
      () async {
    final backend = FakeGroupSyncBackend(seedDemoDirectory: false);
    final cacheA = InMemoryGroupCacheStore();
    final cacheB = InMemoryGroupCacheStore();
    final vmA = GroupViewModel(backend: backend, cache: cacheA);
    final vmB = GroupViewModel(backend: backend, cache: cacheB);
    addTearDown(vmA.dispose);
    addTearDown(vmB.dispose);

    const alice = UserProfile(
      uid: 'uid_alice',
      name: 'Alice',
      email: 'alice@upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    const bob = UserProfile(
      uid: 'uid_bob',
      name: 'Bob',
      email: 'bob@upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );

    await vmA.bindUser(alice);
    await vmB.bindUser(bob);

    final group = await vmA.createGroup(
      user: alice,
      name: 'Family KL',
      type: GroupType.family,
      currencyCode: 'MYR',
    );
    final oldCode = group.inviteCode;

    // Lookup registered friend by email & send invite -> Bob declines first.
    final foundBob = await vmA.lookupRegisteredFriend('BOB@UPM.EDU.MY');
    expect(foundBob, isNotNull);
    expect(foundBob!.uid, 'uid_bob');

    await vmA.inviteFriendByEmail(
      group: group,
      fromUser: alice,
      toUser: foundBob,
    );
    await vmB.refresh();
    expect(vmB.incomingInvites.length, 1);

    await vmB.respondToInvite(
      invite: vmB.incomingInvites.single,
      user: bob,
      accept: false,
    );
    expect(vmB.groups, isEmpty);
    expect(backend.groups[group.id]!.memberUids, ['uid_alice']);

    // Send invite again -> Bob accepts -> atomically added.
    await vmA.inviteFriendByEmail(
      group: group,
      fromUser: alice,
      toUser: foundBob,
    );
    await vmB.refresh();
    await vmB.respondToInvite(
      invite: vmB.incomingInvites.single,
      user: bob,
      accept: true,
    );
    expect(vmB.groups.length, 1);
    expect(backend.groups[group.id]!.memberUids,
        containsAll(['uid_alice', 'uid_bob']));

    // Regenerate code invalidates old code.
    final newCode = await vmA.regenerateInviteCode(group);
    expect(newCode, isNot(oldCode));
    expect(await vmB.previewGroupByCode(oldCode), isNull);
    final preview = await vmB.previewGroupByCode(newCode);
    expect(preview, isNotNull);
    expect(preview!.groupName, 'Family KL');

    // Charlie joins via new 6-char code.
    const charlie = UserProfile(
      uid: 'uid_charlie',
      name: 'Charlie',
      email: 'charlie@upm.edu.my',
      planTier: PlanTier.free,
      updatedAt: 1,
    );
    final vmC = GroupViewModel(
      backend: backend,
      cache: InMemoryGroupCacheStore(),
    );
    addTearDown(vmC.dispose);
    await vmC.bindUser(charlie);
    final joined = await vmC.joinGroupByCode(user: charlie, code: newCode);
    expect(joined, isNotNull);
    expect(joined!.memberUids, contains('uid_charlie'));
  });

  test(
      '1-tap sync converts foreign currency (CNY -> MYR) idempotently & supports auto-sync',
      () async {
    final backend = FakeGroupSyncBackend(seedDemoDirectory: false);
    final groupVm = GroupViewModel(
      backend: backend,
      cache: InMemoryGroupCacheStore(),
    );
    final repo = FakeSpendWiseRepository();
    final financeVm = FinanceViewModel(repository: repo);
    final fx = ExchangeRateService(
      remoteFetcher: () async => {'MYR': 1.0, 'CNY': 1.60},
    );
    await fx.refreshRates();
    final settingsVm = SettingsViewModel(
      prefsService: PrefsService(),
      exchangeRateService: fx,
    );
    await settingsVm.setCurrencyCode('MYR');
    addTearDown(groupVm.dispose);
    addTearDown(financeVm.dispose);
    addTearDown(settingsVm.dispose);

    const me = UserProfile(
      uid: 'uid_sync_me',
      name: 'Me',
      email: 'me@upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    await financeVm.bindUser(me.uid);
    await groupVm.bindUser(me);

    final g = await groupVm.createGroup(
      user: me,
      name: 'China Trip',
      type: GroupType.friends,
      currencyCode: 'CNY',
    );
    final exp = await groupVm.addSharedExpense(
      group: g,
      paidBy: me,
      title: 'Hotpot',
      totalAmount: 200.0,
      currencyCode: 'CNY',
      shareAmountsByUid: {'uid_sync_me': 100.0},
    );

    expect(groupVm.pendingSyncCountForGroup(g.id, me.uid), 1);

    final synced1 = await groupVm.syncPendingSharesForGroup(
      groupId: g.id,
      user: me,
      financeVm: financeVm,
      settingsVm: settingsVm,
    );
    expect(synced1, 1);
    expect(financeVm.transactions.length, 1);
    final tx = financeVm.transactions.single;
    expect(tx.id, exp.personalTxIdFor(me.uid));
    expect(tx.amount, 62.50);
    expect(tx.originalAmount, 100.0);
    expect(tx.originalCurrency, 'CNY');

    // Second sync must produce 0 duplicates!
    final synced2 = await groupVm.syncPendingSharesForGroup(
      groupId: g.id,
      user: me,
      financeVm: financeVm,
      settingsVm: settingsVm,
    );
    expect(synced2, 0);
    expect(financeVm.transactions.length, 1);

    // Auto-sync all pending shares.
    await groupVm.addSharedExpense(
      group: g,
      paidBy: me,
      title: 'Taxi',
      totalAmount: 80.0,
      currencyCode: 'CNY',
      shareAmountsByUid: {'uid_sync_me': 40.0},
    );
    final autoSynced = await groupVm.syncAllPendingShares(
      user: me,
      financeVm: financeVm,
      settingsVm: settingsVm,
    );
    expect(autoSynced, 1);
    expect(financeVm.transactions.length, 2);
  });

  test('Free tier enforces maxGroups = 1 while Pro allows 3 and Ultra unlimited',
      () async {
    expect(QuotaService.limitsFor(PlanTier.free).maxGroups, 1);
    expect(QuotaService.limitsFor(PlanTier.pro).maxGroups, 3);
    expect(QuotaService.limitsFor(PlanTier.ultra).maxGroups, isNull);

    final backend = FakeGroupSyncBackend(seedDemoDirectory: false);
    final vm = GroupViewModel(
      backend: backend,
      cache: InMemoryGroupCacheStore(),
    );
    addTearDown(vm.dispose);

    const freeUser = UserProfile(
      uid: 'uid_free_grp',
      name: 'Free Student',
      email: 'free@upm.edu.my',
      planTier: PlanTier.free,
      updatedAt: 1,
    );
    await vm.bindUser(freeUser);
    await vm.createGroup(
      user: freeUser,
      name: 'First',
      type: GroupType.friends,
      currencyCode: 'MYR',
    );
    expect(
      () => vm.createGroup(
        user: freeUser,
        name: 'Second',
        type: GroupType.family,
        currencyCode: 'MYR',
      ),
      throwsA(isA<GroupActionException>()),
    );
  });

  for (final lang in ['en', 'zh']) {
    testWidgets(
        'FamilyGroupsScreen, GroupDetailScreen & linked BillSplitterScreen have no overflow ($lang @ 360x780 @ 1.3x)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      const user = UserProfile(
        uid: 'u_ui',
        name: 'Ping',
        email: 'ping@upm.edu.my',
        planTier: PlanTier.pro,
        updatedAt: 1,
      );
      final backend = FakeGroupSyncBackend(seedDemoDirectory: true);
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
      final group = await groupVm.createGroup(
        user: user,
        name: 'UPM Family',
        type: GroupType.family,
        currencyCode: 'MYR',
      );
      await groupVm.addSharedExpense(
        group: group,
        paidBy: user,
        title: 'Groceries',
        totalAmount: 120.0,
        currencyCode: 'MYR',
        shareAmountsByUid: {'u_ui': 60.0, 'demo_friend_aisyah': 60.0},
      );

      Widget wrap(Widget child) => MultiProvider(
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
              home: child,
            ),
          );

      await tester.pumpWidget(wrap(const FamilyGroupsScreen(user: user)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'FamilyGroupsScreen $lang');

      await tester.pumpWidget(
        wrap(GroupDetailScreen(groupId: group.id, user: user)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'GroupDetailScreen $lang');

      await tester.pumpWidget(
        wrap(
          BillSplitterScreen(
            groups: groupVm.groups,
            currentUser: user,
            onLogMyShare: (_, _) {},
            onPublishToGroup: ({
              required group,
              required title,
              required calculation,
              required currencyCode,
              required includeSc10,
              required includeSst6,
              required mode,
            }) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'BillSplitterScreen $lang',
      );
    });
  }

  test(
      'GroupCodePreview stores ownerUid, last-member leave deletes code, and syncDirectoryProfile refreshes name',
      () async {
    final backend = FakeGroupSyncBackend(seedDemoDirectory: false);
    final vm = GroupViewModel(
      backend: backend,
      cache: InMemoryGroupCacheStore(),
    );
    addTearDown(vm.dispose);

    const owner = UserProfile(
      uid: 'uid_owner_sec',
      name: 'Initial Name',
      email: 'owner@upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    await vm.bindUser(owner);
    final g = await vm.createGroup(
      user: owner,
      name: 'Solo Group',
      type: GroupType.friends,
      currencyCode: 'MYR',
    );
    final oldPreview = await vm.previewGroupByCode(g.inviteCode);
    expect(oldPreview?.ownerUid, owner.uid);

    final regenCode = await vm.regenerateInviteCode(g);
    final regenPreview = await vm.previewGroupByCode(regenCode);
    expect(regenPreview?.ownerUid, owner.uid);

    await vm.syncDirectoryProfile(owner.copyWith(name: 'Updated Name'));
    final lookedUp = await vm.lookupRegisteredFriend('owner@upm.edu.my');
    expect(lookedUp?.name, 'Updated Name');

    await vm.leaveGroup(groupId: g.id, uid: owner.uid);
    expect(await vm.previewGroupByCode(regenCode), isNull);
  });

  testWidgets(
      'Linked BillSplitterScreen filters unchecked members in Custom mode, hides Add Person, and catches publish error',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const user = UserProfile(
      uid: 'u_me',
      name: 'Ping',
      email: 'ping@upm.edu.my',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    final group = SpendGroup(
      id: 'g_custom_test',
      name: 'Makan Gang',
      type: GroupType.friends,
      ownerUid: user.uid,
      currencyCode: 'MYR',
      inviteCode: 'XYZ789',
      memberUids: [user.uid, 'u_ali'],
      members: {
        user.uid: GroupMember(
          uid: user.uid,
          name: 'Ping',
          email: user.email,
          role: 'owner',
          joinedAt: now,
        ),
        'u_ali': GroupMember(
          uid: 'u_ali',
          name: 'Ali',
          email: 'ali@upm.edu.my',
          joinedAt: now,
        ),
      },
      createdAt: now,
      updatedAt: now,
    );

    final settingsVm = SettingsViewModel(prefsService: PrefsService());
    addTearDown(settingsVm.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settingsVm,
        child: MaterialApp(
          theme: SpendWiseTheme.light(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: BillSplitterScreen(
            groups: [group],
            currentUser: user,
            onPublishToGroup: ({
              required group,
              required title,
              required calculation,
              required currencyCode,
              required includeSc10,
              required includeSst6,
              required mode,
            }) async {
              throw Exception('PERMISSION_DENIED');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Link group and switch to Custom mode.
    await tester.tap(find.text('Makan Gang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    // Add Person must be hidden when linked to a group.
    expect(find.text('Add Person'), findsNothing);

    // Uncheck Ali -> Ali disappears from custom participant inputs.
    await tester.tap(find.widgetWithText(FilterChip, 'Ali'));
    await tester.pumpAndSettle();
    expect(find.text('Ali'), findsOneWidget); // Only the FilterChip remains

    // Enter amount for Ping and attempt publish -> shows error snackbar cleanly.
    final amountField = find.widgetWithText(TextField, '0.00').first;
    await tester.enterText(amountField, '50');
    await tester.pumpAndSettle();
    final sendBtn = find.text('Send to Group (1-Tap Sync)');
    await tester.ensureVisible(sendBtn);
    await tester.tap(sendBtn);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Could not publish to group. Check your connection or Firestore rules.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test(
      'Real-time streams push invites and expenses without calling refresh()',
      () async {
    final backend = FakeGroupSyncBackend(seedDemoDirectory: false);
    final vmA = GroupViewModel(
      backend: backend,
      cache: InMemoryGroupCacheStore(),
    );
    final vmB = GroupViewModel(
      backend: backend,
      cache: InMemoryGroupCacheStore(),
    );
    addTearDown(vmA.dispose);
    addTearDown(vmB.dispose);

    const alice = UserProfile(
      uid: 'rt_a',
      name: 'Alice',
      email: 'alice@rt.upm',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    const bob = UserProfile(
      uid: 'rt_b',
      name: 'Bob',
      email: 'bob@rt.upm',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );

    await vmA.bindUser(alice);
    await vmB.bindUser(bob);

    final g = await vmA.createGroup(
      user: alice,
      name: 'Live House',
      type: GroupType.roommates,
      currencyCode: 'MYR',
    );
    final bobDir = await vmA.lookupRegisteredFriend('bob@rt.upm');
    expect(bobDir, isNotNull);

    await vmA.inviteFriendByEmail(
      group: g,
      fromUser: alice,
      toUser: bobDir!,
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(vmB.incomingInvites.length, 1);

    await vmB.respondToInvite(
      invite: vmB.incomingInvites.single,
      user: bob,
      accept: true,
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(vmB.groups.length, 1);

    await vmA.addSharedExpense(
      group: vmA.groups.single,
      paidBy: alice,
      title: 'Wi-Fi',
      totalAmount: 100.0,
      currencyCode: 'MYR',
      shareAmountsByUid: {'rt_a': 50.0, 'rt_b': 50.0},
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(vmB.expensesForGroup(g.id).length, 1);
    expect(vmB.expensesForGroup(g.id).single.title, 'Wi-Fi');
  });

  test(
      'Group management (edit/budget/remove/expense CRUD) and 1-tap settle work accurately',
      () async {
    final backend = FakeGroupSyncBackend(seedDemoDirectory: false);
    final vm = GroupViewModel(
      backend: backend,
      cache: InMemoryGroupCacheStore(),
    );
    addTearDown(vm.dispose);

    const owner = UserProfile(
      uid: 'gm_a',
      name: 'Owner',
      email: 'owner@gm.upm',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    const member = UserProfile(
      uid: 'gm_b',
      name: 'Member',
      email: 'member@gm.upm',
      planTier: PlanTier.pro,
      updatedAt: 1,
    );
    await vm.bindUser(owner);
    final g = await vm.createGroup(
      user: owner,
      name: 'Old Name',
      type: GroupType.family,
      currencyCode: 'MYR',
    );
    await backend.joinGroupByCode(user: member, code: g.inviteCode);
    await vm.refresh();
    expect(vm.groups.single.members.length, 2);

    // Update name + monthlyBudget.
    final updatedGroup = await vm.updateGroupDetails(
      group: vm.groups.single,
      name: 'Family 2027',
      currencyCode: 'MYR',
      monthlyBudget: 800.0,
    );
    expect(updatedGroup.name, 'Family 2027');
    expect(updatedGroup.monthlyBudget, 800.0);

    // Add -> Edit -> verify paid total -> Settle transfer -> verify 0 debt & no personal sync.
    final exp = await vm.addSharedExpense(
      group: updatedGroup,
      paidBy: owner,
      title: 'Water',
      totalAmount: 60.0,
      currencyCode: 'MYR',
      shareAmountsByUid: {'gm_a': 30.0, 'gm_b': 30.0},
    );
    final edited = await vm.editSharedExpense(
      existing: exp,
      group: updatedGroup,
      title: 'Water + Gas',
      totalAmount: 100.0,
      shareAmountsByUid: {'gm_a': 50.0, 'gm_b': 50.0},
    );
    expect(edited.title, 'Water + Gas');

    final transfersBefore = GroupSettlementCalculator.computeTransfers(
      vm.expensesForGroup(g.id),
      updatedGroup.members,
    );
    expect(transfersBefore.single.amount, 50.0);

    await vm.settleTransfer(
      group: updatedGroup,
      transfer: transfersBefore.single,
      label: 'Settlement: Member -> Owner',
    );
    final transfersAfter = GroupSettlementCalculator.computeTransfers(
      vm.expensesForGroup(g.id),
      updatedGroup.members,
    );
    expect(transfersAfter, isEmpty);

    // Settlement must not inflate paid totals or add pending personal sync items.
    final paidTotals = GroupSettlementCalculator.computeMemberPaidTotals(
      vm.expensesForGroup(g.id),
    );
    expect(paidTotals, {'gm_a': 100.0});
    expect(vm.pendingSyncCountForGroup(g.id, 'gm_b'), 1); // Only the normal expense, not the settlement
    expect(vm.pendingSyncCountForGroup(g.id, 'gm_a'), 1);

    // Delete shared expense and remove member.
    await vm.deleteSharedExpense(groupId: g.id, expenseId: edited.id);
    expect(
      vm.expensesForGroup(g.id).where((e) => e.id == edited.id),
      isEmpty,
    );
    await vm.removeMember(groupId: g.id, targetUid: 'gm_b');
    expect(vm.groups.single.members.length, 1);
  });

  testWidgets('HeroBalanceCard animates netBalanceValue smoothly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SpendWiseTheme.light(),
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: HeroBalanceCard(
            monthLabel: 'Dec 2026',
            netBalanceText: 'RM 1,250.50',
            netBalanceValue: 1250.50,
            currencyCode: 'MYR',
            incomeText: 'RM 2,000.00',
            expenseText: 'RM 749.50',
            status: SpendWiseStatus.onTrack,
            statusLabel: 'On Track',
            onPreviousMonth: () {},
            onNextMonth: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('RM 1,250.50'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final lang in ['en', 'zh']) {
    testWidgets(
        'Upgraded GroupDetailScreen (budget, breakdown, settle, CRUD) has no overflow ($lang @ 360x780 @ 1.3x)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      const user = UserProfile(
        uid: 'u_gd_v16',
        name: 'Ping',
        email: 'ping@upm.edu.my',
        planTier: PlanTier.pro,
        updatedAt: 1,
      );
      final backend = FakeGroupSyncBackend(seedDemoDirectory: true);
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
        name: 'Showcase House',
        type: GroupType.roommates,
        currencyCode: 'MYR',
      );
      final updated = await groupVm.updateGroupDetails(
        group: g,
        name: 'Showcase House',
        currencyCode: 'MYR',
        monthlyBudget: 500.0,
      );
      await groupVm.addSharedExpense(
        group: updated,
        paidBy: user,
        title: 'Groceries',
        totalAmount: 150.0,
        currencyCode: 'MYR',
        shareAmountsByUid: {'u_gd_v16': 75.0, 'demo_friend_aisyah': 75.0},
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
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: GroupDetailScreen(groupId: updated.id, user: user),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'GroupDetail v1.6 $lang');
    });
  }
}
