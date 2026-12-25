import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/data/local/app_database.dart';
import 'package:spendwise/data/repositories/spendwise_repository.dart';
import 'package:spendwise/data/repositories/sqlite_spendwise_repository.dart';
import 'package:spendwise/models/budget_item.dart';
import 'package:spendwise/models/category_item.dart';
import 'package:spendwise/models/recurring_rule.dart';
import 'package:spendwise/models/transaction_item.dart';
import 'package:spendwise/models/user_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<({Database db, AppDatabase appDb, SqliteSpendWiseRepository repo})>
    _openTempDb() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: AppDatabase.databaseVersion,
      onCreate: AppDatabase.onCreateSchema,
      onUpgrade: AppDatabase.onUpgradeSchema,
    ),
  );
  final appDb = AppDatabase.forTest(db);
  final repo = SqliteSpendWiseRepository(db: appDb);
  return (db: db, appDb: appDb, repo: repo);
}

void main() {
  sqfliteFfiInit();

  test('Schema v1 -> v2 onUpgrade preserves data and adds needsSync column',
      () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableUsers} (
              uid TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              email TEXT NOT NULL,
              planTier TEXT NOT NULL DEFAULT 'free',
              emailVerified INTEGER NOT NULL DEFAULT 0,
              syncReceiptThumbnails INTEGER NOT NULL DEFAULT 0,
              updatedAt INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableCategories} (
              id TEXT PRIMARY KEY,
              uid TEXT NOT NULL,
              name TEXT NOT NULL,
              iconCode INTEGER NOT NULL,
              colorValue INTEGER NOT NULL,
              isCustom INTEGER NOT NULL DEFAULT 0,
              updatedAt INTEGER NOT NULL,
              isDeleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableTransactions} (
              id TEXT PRIMARY KEY,
              uid TEXT NOT NULL,
              type TEXT NOT NULL,
              amount REAL NOT NULL,
              categoryId TEXT NOT NULL,
              date INTEGER NOT NULL,
              note TEXT NOT NULL DEFAULT '',
              receiptFile TEXT,
              receiptThumbBase64 TEXT,
              updatedAt INTEGER NOT NULL,
              isDeleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableBudgets} (
              id TEXT PRIMARY KEY,
              uid TEXT NOT NULL,
              categoryId TEXT,
              month TEXT NOT NULL,
              limitAmount REAL NOT NULL,
              updatedAt INTEGER NOT NULL,
              isDeleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableSavingsGoals} (
              id TEXT PRIMARY KEY,
              uid TEXT NOT NULL,
              title TEXT NOT NULL,
              targetAmount REAL NOT NULL,
              currentAmount REAL NOT NULL DEFAULT 0,
              deadline INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL,
              isDeleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.insert(AppDatabase.tableTransactions, {
            'id': 'tx_legacy',
            'uid': 'uid_legacy',
            'type': 'expense',
            'amount': 18.5,
            'categoryId': 'cat_food',
            'date': DateTime(2026, 12, 1).millisecondsSinceEpoch,
            'note': 'Legacy nasi lemak',
            'updatedAt': 100,
            'isDeleted': 0,
          });
        },
      ),
    );

    await AppDatabase.onUpgradeSchema(db, 1, 2);

    final repo = SqliteSpendWiseRepository(db: AppDatabase.forTest(db));
    final txs = await repo.getTransactions('uid_legacy');
    expect(txs.single.id, 'tx_legacy');
    expect(txs.single.note, 'Legacy nasi lemak');

    final dirty = await repo.getModifiedSince(uid: 'uid_legacy', sinceMs: 999999);
    expect(dirty.transactions.map((t) => t.id), ['tx_legacy']);
    await db.close();
  });

  test('Schema v1 -> v3 migration & multi-currency columns round-trip cleanly',
      () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableUsers} (
              uid TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              email TEXT NOT NULL,
              planTier TEXT NOT NULL DEFAULT 'free',
              emailVerified INTEGER NOT NULL DEFAULT 0,
              syncReceiptThumbnails INTEGER NOT NULL DEFAULT 0,
              updatedAt INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableCategories} (
              id TEXT PRIMARY KEY,
              uid TEXT NOT NULL,
              name TEXT NOT NULL,
              iconCode INTEGER NOT NULL,
              colorValue INTEGER NOT NULL,
              isCustom INTEGER NOT NULL DEFAULT 0,
              updatedAt INTEGER NOT NULL,
              isDeleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableTransactions} (
              id TEXT PRIMARY KEY,
              uid TEXT NOT NULL,
              type TEXT NOT NULL,
              amount REAL NOT NULL,
              categoryId TEXT NOT NULL,
              date INTEGER NOT NULL,
              note TEXT NOT NULL DEFAULT '',
              receiptFile TEXT,
              receiptThumbBase64 TEXT,
              updatedAt INTEGER NOT NULL,
              isDeleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableBudgets} (
              id TEXT PRIMARY KEY,
              uid TEXT NOT NULL,
              categoryId TEXT,
              month TEXT NOT NULL,
              limitAmount REAL NOT NULL,
              updatedAt INTEGER NOT NULL,
              isDeleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE ${AppDatabase.tableSavingsGoals} (
              id TEXT PRIMARY KEY,
              uid TEXT NOT NULL,
              title TEXT NOT NULL,
              targetAmount REAL NOT NULL,
              currentAmount REAL NOT NULL DEFAULT 0,
              deadline INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL,
              isDeleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.insert(AppDatabase.tableUsers, {
            'uid': 'uid_v1_fx',
            'name': 'Legacy User',
            'email': 'legacy@student.upm.edu.my',
            'planTier': 'free',
            'emailVerified': 0,
            'syncReceiptThumbnails': 0,
            'updatedAt': 50,
          });
        },
      ),
    );

    await AppDatabase.onUpgradeSchema(db, 1, 3);
    // Calling upgrade again must remain idempotent.
    await AppDatabase.onUpgradeSchema(db, 2, 3);

    final repo = SqliteSpendWiseRepository(db: AppDatabase.forTest(db));
    final migratedUser = await repo.getUserProfile('uid_v1_fx');
    expect(migratedUser, isNotNull);
    expect(migratedUser!.currencyCode, 'MYR');
    expect(migratedUser.localeCode, isNull);

    await repo.upsertUserProfile(
      migratedUser.copyWith(currencyCode: 'CNY', localeCode: 'zh'),
    );
    final updatedUser = await repo.getUserProfile('uid_v1_fx');
    expect(updatedUser!.currencyCode, 'CNY');
    expect(updatedUser.localeCode, 'zh');

    await repo.upsertTransaction(
      TransactionItem(
        id: 'tx_fx_1',
        uid: 'uid_v1_fx',
        type: TransactionType.expense,
        amount: 61.35,
        categoryId: 'cat_food',
        date: DateTime(2026, 12, 23),
        note: 'Taobao textbook',
        originalAmount: 100.0,
        originalCurrency: 'CNY',
        updatedAt: 0,
      ),
    );
    final savedTx = (await repo.getTransactions('uid_v1_fx')).single;
    expect(savedTx.hasOriginalCurrency, isTrue);
    expect(savedTx.amount, 61.35);
    expect(savedTx.originalAmount, 100.0);
    expect(savedTx.originalCurrency, 'CNY');
    await db.close();
  });

  test(
      'Real SQLite handles NULL overall budget, atomic custom category delete, and UID isolation',
      () async {
    final env = await _openTempDb();
    addTearDown(() => env.db.close());

    await env.repo.seedDefaultCategories('uid_a');
    await env.repo.seedDefaultCategories('uid_b');

    await env.repo.upsertCategory(
      const CategoryItem(
        id: 'cat_coffee_a',
        uid: 'uid_a',
        name: 'Coffee',
        iconCode: CategoryIconCatalog.coffee,
        colorValue: CategoryColorPalette.amber,
        isCustom: true,
        updatedAt: 0,
      ),
    );

    await env.repo.upsertTransaction(
      TransactionItem(
        id: 'tx_a1',
        uid: 'uid_a',
        type: TransactionType.expense,
        amount: 12.50,
        categoryId: 'cat_coffee_a',
        date: DateTime(2026, 12, 10),
        note: 'Latte',
        updatedAt: 0,
      ),
    );

    await env.repo.upsertBudget(
      const BudgetItem(
        id: 'bud_overall_1',
        uid: 'uid_a',
        categoryId: null,
        month: '2026-12',
        limitAmount: 600,
        updatedAt: 0,
      ),
    );
    await env.repo.upsertBudget(
      const BudgetItem(
        id: 'bud_overall_2',
        uid: 'uid_a',
        categoryId: null,
        month: '2026-12',
        limitAmount: 750,
        updatedAt: 0,
      ),
    );
    await env.repo.upsertBudget(
      const BudgetItem(
        id: 'bud_coffee_a',
        uid: 'uid_a',
        categoryId: 'cat_coffee_a',
        month: '2026-12',
        limitAmount: 80,
        updatedAt: 0,
      ),
    );

    expect(await env.repo.getTransactions('uid_b'), isEmpty);

    await env.repo.deleteCustomCategory(uid: 'uid_a', categoryId: 'cat_coffee_a');

    final txsA = await env.repo.getTransactions('uid_a');
    expect(txsA.single.categoryId, CategoryItem.otherCategoryIdFor('uid_a'));

    final budgetsA = await env.repo.getBudgets('uid_a', month: '2026-12');
    expect(budgetsA.length, 1);
    expect(budgetsA.single.isOverall, isTrue);
    expect(budgetsA.single.limitAmount, 750);
  });

  test(
      'C-2 & C-3: mergeRemoteChanges preserves local thumbnail and reports 0 on unchanged pull',
      () async {
    final env = await _openTempDb();
    addTearDown(() => env.db.close());

    const uid = 'uid_thumb';
    await env.repo.seedDefaultCategories(uid);
    final foodId = CategoryItem.defaultIdFor(uid, 'food');

    await env.repo.upsertTransaction(
      TransactionItem(
        id: 'tx_1',
        uid: uid,
        type: TransactionType.expense,
        amount: 20,
        categoryId: foodId,
        date: DateTime(2026, 12, 20),
        note: 'Lunch',
        receiptFile: 'receipt_1.jpg',
        receiptThumbBase64: 'TE9DQUxfVEhVTUI=',
        updatedAt: 0,
      ),
    );

    final localTx = (await env.repo.getTransactions(uid)).single;
    await env.repo.markSynced(
      uid: uid,
      bundle: SyncBundle(transactions: [localTx]),
    );

    // Cloud copy has thumbnail stripped (syncReceiptThumbnails=false), same updatedAt.
    final strippedSameTs = localTx.copyWith(clearReceiptThumb: true);
    final appliedSame = await env.repo.mergeRemoteChanges(
      uid: uid,
      bundle: SyncBundle(transactions: [strippedSameTs]),
    );
    expect(appliedSame, 0);
    expect(
      (await env.repo.getTransactions(uid)).single.receiptThumbBase64,
      'TE9DQUxfVEhVTUI=',
    );

    // Newer remote edit without thumbnail still preserves local thumbnail for same receiptFile.
    final newerStripped = strippedSameTs.copyWith(
      note: 'Lunch edited on tablet',
      updatedAt: localTx.updatedAt + 100,
    );
    final appliedNewer = await env.repo.mergeRemoteChanges(
      uid: uid,
      bundle: SyncBundle(transactions: [newerStripped]),
    );
    expect(appliedNewer, 1);

    final after = (await env.repo.getTransactions(uid)).single;
    expect(after.note, 'Lunch edited on tablet');
    expect(after.receiptThumbBase64, 'TE9DQUxfVEhVTUI=');
  });

  test(
      'C-4 & B-1: budget dedup tombstones stay dirty with bumped updatedAt and clock skew never drops writes',
      () async {
    final env = await _openTempDb();
    addTearDown(() => env.db.close());

    const uid = 'uid_sync_sql';
    await env.repo.upsertBudget(
      const BudgetItem(
        id: 'b_local_older',
        uid: uid,
        categoryId: null,
        month: '2026-12',
        limitAmount: 500,
        updatedAt: 0,
      ),
    );
    final localOld = (await env.repo.getBudgets(uid, month: '2026-12')).single;
    await env.repo.markSynced(
      uid: uid,
      bundle: SyncBundle(budgets: [localOld]),
    );

    // Remote device has a newer clock (+1 hour) and a conflicting overall budget.
    final futureTs = localOld.updatedAt + 3600000;
    await env.repo.mergeRemoteChanges(
      uid: uid,
      bundle: SyncBundle(
        budgets: [
          BudgetItem(
            id: 'b_remote_newer',
            uid: uid,
            categoryId: null,
            month: '2026-12',
            limitAmount: 800,
            updatedAt: futureTs,
          ),
        ],
      ),
    );

    final active = await env.repo.getBudgets(uid, month: '2026-12');
    expect(active.map((b) => b.id), ['b_remote_newer']);

    // Older duplicate tombstone must be dirty (`needsSync = 1`) with bumped updatedAt!
    final dirtyAfterDedup = await env.repo.getModifiedSince(
      uid: uid,
      sinceMs: futureTs,
    );
    final tombstone =
        dirtyAfterDedup.budgets.firstWhere((b) => b.id == 'b_local_older');
    expect(tombstone.isDeleted, isTrue);
    expect(tombstone.updatedAt, greaterThan(futureTs));

    // UserProfile passive hydration keeps caller updatedAt (0) untouched.
    await env.repo.upsertUserProfile(
      const UserProfile(
        uid: uid,
        name: 'SQL Student',
        email: 'sql@student.upm.edu.my',
        updatedAt: 0,
      ),
    );
    expect((await env.repo.getUserProfile(uid))!.updatedAt, 0);
  });

  test('B-4: mergeRemoteChanges deduplicates same-name custom categories',
      () async {
    final env = await _openTempDb();
    addTearDown(() => env.db.close());

    const uid = 'uid_cat_dedup';
    await env.repo.seedDefaultCategories(uid);

    await env.repo.upsertCategory(
      const CategoryItem(
        id: 'cat_coffee_local',
        uid: uid,
        name: 'Coffee',
        iconCode: CategoryIconCatalog.coffee,
        colorValue: CategoryColorPalette.amber,
        isCustom: true,
        updatedAt: 0,
      ),
    );
    final localCoffee =
        (await env.repo.getCategories(uid)).firstWhere((c) => c.id == 'cat_coffee_local');

    await env.repo.upsertTransaction(
      TransactionItem(
        id: 'tx_c1',
        uid: uid,
        type: TransactionType.expense,
        amount: 8.50,
        categoryId: 'cat_coffee_local',
        date: DateTime(2026, 12, 22),
        note: 'Iced Americano',
        updatedAt: 0,
      ),
    );

    // Remote device created another custom "coffee" later.
    await env.repo.mergeRemoteChanges(
      uid: uid,
      bundle: SyncBundle(
        categories: [
          CategoryItem(
            id: 'cat_coffee_remote',
            uid: uid,
            name: ' coffee ',
            iconCode: CategoryIconCatalog.coffee,
            colorValue: CategoryColorPalette.emerald,
            isCustom: true,
            updatedAt: localCoffee.updatedAt + 500,
          ),
        ],
      ),
    );

    final activeCustom =
        (await env.repo.getCategories(uid)).where((c) => c.isCustom).toList();
    expect(activeCustom.map((c) => c.id), ['cat_coffee_remote']);

    final txAfter = (await env.repo.getTransactions(uid)).single;
    expect(txAfter.categoryId, 'cat_coffee_remote');
  });

  test(
      'Schema v3 -> v4 & v1 -> v4 migration adds recurring_rules with CRUD, category reassignment, dirty sync & LWW',
      () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, version) async {
          await AppDatabase.onCreateSchema(db, 3);
        },
      ),
    );
    await AppDatabase.onUpgradeSchema(db, 3, 4);
    // Idempotent upgrade check.
    await AppDatabase.onUpgradeSchema(db, 1, 4);

    final repo = SqliteSpendWiseRepository(db: AppDatabase.forTest(db));
    const uid = 'uid_rec_v4';
    await repo.seedDefaultCategories(uid);

    await repo.upsertCategory(
      const CategoryItem(
        id: 'cat_sub',
        uid: uid,
        name: 'Subscriptions',
        iconCode: CategoryIconCatalog.bills,
        colorValue: CategoryColorPalette.indigo,
        isCustom: true,
        updatedAt: 0,
      ),
    );

    await repo.upsertRecurringRule(
      RecurringRule(
        id: 'rec_spotify',
        uid: uid,
        title: 'Spotify Student',
        amount: 7.90,
        categoryId: 'cat_sub',
        frequency: RecurringFrequency.monthly,
        nextDueDate: DateTime(2027, 1, 31),
        updatedAt: 0,
      ),
    );

    final loaded = await repo.getRecurringRules(uid);
    expect(loaded.single.title, 'Spotify Student');

    final dirty = await repo.getModifiedSince(uid: uid, sinceMs: 0);
    expect(dirty.recurringRules.map((r) => r.id), ['rec_spotify']);
    await repo.markSynced(uid: uid, bundle: dirty);

    // Deleting custom category reassigns recurring rule to Other and marks dirty.
    await repo.deleteCustomCategory(uid: uid, categoryId: 'cat_sub');
    final reassigned = (await repo.getRecurringRules(uid)).single;
    expect(reassigned.categoryId, CategoryItem.otherCategoryIdFor(uid));

    // LWW merge updates amount when remote timestamp is newer.
    final applied = await repo.mergeRemoteChanges(
      uid: uid,
      bundle: SyncBundle(
        recurringRules: [
          reassigned.copyWith(
            amount: 8.50,
            updatedAt: reassigned.updatedAt + 500,
          ),
        ],
      ),
    );
    expect(applied, 1);
    expect((await repo.getRecurringRules(uid)).single.amount, 8.50);

    await db.close();
  });
}
