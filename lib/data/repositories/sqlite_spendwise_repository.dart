import 'package:sqflite/sqflite.dart';

import '../../models/budget_item.dart';
import '../../models/category_item.dart';
import '../../models/recurring_rule.dart';
import '../../models/savings_goal.dart';
import '../../models/transaction_item.dart';
import '../../models/user_profile.dart';
import '../local/app_database.dart';
import 'spendwise_repository.dart';

/// Offline-first SQLite implementation of [SpendWiseRepository].
///
/// Enforces per-UID data isolation (`WHERE uid = ? AND isDeleted = 0`),
/// persistent logical clock seeding, dirty-row sync tracking (`needsSync`),
/// atomic custom-category deletion, NULL-safe overall budget upserts,
/// receipt-thumbnail preservation, and Last-Write-Wins conflict resolution.
class SqliteSpendWiseRepository implements SpendWiseRepository {
  final AppDatabase _db;
  int _lastTs = 0;
  bool _clockSeeded = false;

  SqliteSpendWiseRepository({AppDatabase? db})
      : _db = db ?? AppDatabase.instance;

  Future<Database> _database() async {
    final db = await _db.database;
    if (!_clockSeeded) {
      await _seedClock(db);
      _clockSeeded = true;
    }
    return db;
  }

  Future<void> _seedClock(Database db) async {
    int maxTs = _lastTs;
    for (final table in const [
      AppDatabase.tableUsers,
      AppDatabase.tableCategories,
      AppDatabase.tableTransactions,
      AppDatabase.tableBudgets,
      AppDatabase.tableSavingsGoals,
      AppDatabase.tableRecurringRules,
    ]) {
      final rows = await db.rawQuery('SELECT MAX(updatedAt) AS maxTs FROM $table');
      if (rows.isNotEmpty) {
        final v = (rows.first['maxTs'] as num?)?.toInt() ?? 0;
        if (v > maxTs) maxTs = v;
      }
    }
    _lastTs = maxTs;
  }

  int _nextTimestamp() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastTs = now > _lastTs ? now : _lastTs + 1;
    return _lastTs;
  }

  Map<String, dynamic> _withDirty(Map<String, dynamic> map, {int dirty = 1}) {
    final copy = Map<String, dynamic>.from(map);
    copy['needsSync'] = dirty;
    return copy;
  }

  // ---------------------------------------------------------------------------
  // User Profile (preserves caller's updatedAt so passive hydration stays clean)
  // ---------------------------------------------------------------------------

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    final db = await _database();
    final rows = await db.query(
      AppDatabase.tableUsers,
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  @override
  Future<void> upsertUserProfile(UserProfile profile) async {
    final db = await _database();
    await db.insert(
      AppDatabase.tableUsers,
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (profile.updatedAt > _lastTs) {
      _lastTs = profile.updatedAt;
    }
  }

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------

  @override
  Future<void> seedDefaultCategories(String uid) async {
    final db = await _database();
    final existing = await db.query(
      AppDatabase.tableCategories,
      columns: ['id'],
      where: 'uid = ? AND isCustom = 0',
      whereArgs: [uid],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    final ts = _nextTimestamp();
    final defaults = CategoryItem.defaultCategoriesForUser(uid, updatedAt: ts);
    final batch = db.batch();
    for (final category in defaults) {
      batch.insert(
        AppDatabase.tableCategories,
        _withDirty(category.toMap()),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<CategoryItem>> getCategories(String uid) async {
    final db = await _database();
    final rows = await db.query(
      AppDatabase.tableCategories,
      where: 'uid = ? AND isDeleted = 0',
      whereArgs: [uid],
      orderBy: 'isCustom ASC, LOWER(name) ASC',
    );
    return rows.map(CategoryItem.fromMap).toList();
  }

  @override
  Future<void> upsertCategory(CategoryItem category) async {
    final db = await _database();
    final stamped = category.copyWith(updatedAt: _nextTimestamp());
    await db.insert(
      AppDatabase.tableCategories,
      _withDirty(stamped.toMap()),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteCustomCategory({
    required String uid,
    required String categoryId,
  }) async {
    final db = await _database();
    await db.transaction((txn) async {
      final rows = await txn.query(
        AppDatabase.tableCategories,
        where: 'id = ? AND uid = ? AND isCustom = 1 AND isDeleted = 0',
        whereArgs: [categoryId, uid],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final existingDefaults = await txn.query(
        AppDatabase.tableCategories,
        columns: ['id'],
        where: 'uid = ? AND isCustom = 0',
        whereArgs: [uid],
        limit: 1,
      );
      if (existingDefaults.isEmpty) {
        final seedTs = _nextTimestamp();
        for (final cat
            in CategoryItem.defaultCategoriesForUser(uid, updatedAt: seedTs)) {
          await txn.insert(
            AppDatabase.tableCategories,
            _withDirty(cat.toMap()),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }

      final ts = _nextTimestamp();
      final otherId = CategoryItem.otherCategoryIdFor(uid);

      await txn.update(
        AppDatabase.tableCategories,
        {'isDeleted': 1, 'updatedAt': ts, 'needsSync': 1},
        where: 'id = ? AND uid = ?',
        whereArgs: [categoryId, uid],
      );

      await txn.update(
        AppDatabase.tableTransactions,
        {'categoryId': otherId, 'updatedAt': ts, 'needsSync': 1},
        where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
        whereArgs: [uid, categoryId],
      );

      await txn.update(
        AppDatabase.tableBudgets,
        {'isDeleted': 1, 'updatedAt': ts, 'needsSync': 1},
        where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
        whereArgs: [uid, categoryId],
      );

      await txn.update(
        AppDatabase.tableRecurringRules,
        {'categoryId': otherId, 'updatedAt': ts, 'needsSync': 1},
        where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
        whereArgs: [uid, categoryId],
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Transactions
  // ---------------------------------------------------------------------------

  @override
  Future<List<TransactionItem>> getTransactions(String uid) async {
    final db = await _database();
    final rows = await db.query(
      AppDatabase.tableTransactions,
      where: 'uid = ? AND isDeleted = 0',
      whereArgs: [uid],
      orderBy: 'date DESC',
    );
    return rows.map(TransactionItem.fromMap).toList();
  }

  @override
  Future<void> upsertTransaction(TransactionItem transaction) async {
    final db = await _database();
    final stamped = transaction.copyWith(updatedAt: _nextTimestamp());
    await db.insert(
      AppDatabase.tableTransactions,
      _withDirty(stamped.toMap()),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTransaction({
    required String uid,
    required String transactionId,
  }) async {
    final db = await _database();
    await db.update(
      AppDatabase.tableTransactions,
      {'isDeleted': 1, 'updatedAt': _nextTimestamp(), 'needsSync': 1},
      where: 'id = ? AND uid = ?',
      whereArgs: [transactionId, uid],
    );
  }

  // ---------------------------------------------------------------------------
  // Budgets (nullable categoryId = overall monthly budget)
  // ---------------------------------------------------------------------------

  @override
  Future<List<BudgetItem>> getBudgets(String uid, {String? month}) async {
    final db = await _database();
    final String where = month != null
        ? 'uid = ? AND isDeleted = 0 AND month = ?'
        : 'uid = ? AND isDeleted = 0';
    final List<Object?> whereArgs = month != null ? [uid, month] : [uid];

    final rows = await db.query(
      AppDatabase.tableBudgets,
      where: where,
      whereArgs: whereArgs,
      orderBy:
          "CASE WHEN categoryId IS NULL OR categoryId = '' THEN 0 ELSE 1 END ASC, month ASC",
    );
    return rows.map(BudgetItem.fromMap).toList();
  }

  @override
  Future<void> upsertBudget(BudgetItem budget) async {
    final db = await _database();
    final String? normalizedCategoryId =
        (budget.categoryId == null || budget.categoryId!.isEmpty)
            ? null
            : budget.categoryId;

    await db.transaction((txn) async {
      final List<Map<String, Object?>> existingRows =
          normalizedCategoryId == null
              ? await txn.query(
                  AppDatabase.tableBudgets,
                  where:
                      'uid = ? AND month = ? AND categoryId IS NULL AND isDeleted = 0',
                  whereArgs: [budget.uid, budget.month],
                  limit: 1,
                )
              : await txn.query(
                  AppDatabase.tableBudgets,
                  where:
                      'uid = ? AND month = ? AND categoryId = ? AND isDeleted = 0',
                  whereArgs: [budget.uid, budget.month, normalizedCategoryId],
                  limit: 1,
                );

      final ts = _nextTimestamp();
      if (existingRows.isNotEmpty) {
        final existingId = existingRows.first['id'] as String;
        if (existingId != budget.id) {
          await txn.update(
            AppDatabase.tableBudgets,
            {
              'limitAmount': budget.limitAmount,
              'updatedAt': ts,
              'needsSync': 1,
            },
            where: 'id = ? AND uid = ?',
            whereArgs: [existingId, budget.uid],
          );
          return;
        }
      }

      final stamped = normalizedCategoryId == null
          ? budget.copyWith(clearCategoryId: true, updatedAt: ts)
          : budget.copyWith(categoryId: normalizedCategoryId, updatedAt: ts);
      await txn.insert(
        AppDatabase.tableBudgets,
        _withDirty(stamped.toMap()),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  @override
  Future<void> deleteBudget({
    required String uid,
    required String budgetId,
  }) async {
    final db = await _database();
    await db.update(
      AppDatabase.tableBudgets,
      {'isDeleted': 1, 'updatedAt': _nextTimestamp(), 'needsSync': 1},
      where: 'id = ? AND uid = ?',
      whereArgs: [budgetId, uid],
    );
  }

  // ---------------------------------------------------------------------------
  // Savings Goals (SpendWise Pro)
  // ---------------------------------------------------------------------------

  @override
  Future<List<SavingsGoal>> getSavingsGoals(String uid) async {
    final db = await _database();
    final rows = await db.query(
      AppDatabase.tableSavingsGoals,
      where: 'uid = ? AND isDeleted = 0',
      whereArgs: [uid],
      orderBy: 'deadline ASC',
    );
    return rows.map(SavingsGoal.fromMap).toList();
  }

  @override
  Future<void> upsertSavingsGoal(SavingsGoal goal) async {
    final db = await _database();
    final stamped = goal.copyWith(updatedAt: _nextTimestamp());
    await db.insert(
      AppDatabase.tableSavingsGoals,
      _withDirty(stamped.toMap()),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteSavingsGoal({
    required String uid,
    required String goalId,
  }) async {
    final db = await _database();
    await db.update(
      AppDatabase.tableSavingsGoals,
      {'isDeleted': 1, 'updatedAt': _nextTimestamp(), 'needsSync': 1},
      where: 'id = ? AND uid = ?',
      whereArgs: [goalId, uid],
    );
  }

  // ---------------------------------------------------------------------------
  // Recurring Rules
  // ---------------------------------------------------------------------------

  @override
  Future<List<RecurringRule>> getRecurringRules(String uid) async {
    final db = await _database();
    final rows = await db.query(
      AppDatabase.tableRecurringRules,
      where: 'uid = ? AND isDeleted = 0',
      whereArgs: [uid],
      orderBy: 'nextDueDate ASC',
    );
    return rows.map(RecurringRule.fromMap).toList();
  }

  @override
  Future<void> upsertRecurringRule(RecurringRule rule) async {
    final db = await _database();
    final stamped = rule.copyWith(updatedAt: _nextTimestamp());
    await db.insert(
      AppDatabase.tableRecurringRules,
      _withDirty(stamped.toMap()),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteRecurringRule({
    required String uid,
    required String ruleId,
  }) async {
    final db = await _database();
    await db.update(
      AppDatabase.tableRecurringRules,
      {'isDeleted': 1, 'updatedAt': _nextTimestamp(), 'needsSync': 1},
      where: 'id = ? AND uid = ?',
      whereArgs: [ruleId, uid],
    );
  }

  // ---------------------------------------------------------------------------
  // Incremental Sync (dirty-row tracking + tombstones)
  // ---------------------------------------------------------------------------

  @override
  Future<SyncBundle> getModifiedSince({
    required String uid,
    required int sinceMs,
  }) async {
    final db = await _database();

    final categoryRows = await db.query(
      AppDatabase.tableCategories,
      where: 'uid = ? AND (needsSync = 1 OR updatedAt > ?)',
      whereArgs: [uid, sinceMs],
    );
    final txRows = await db.query(
      AppDatabase.tableTransactions,
      where: 'uid = ? AND (needsSync = 1 OR updatedAt > ?)',
      whereArgs: [uid, sinceMs],
    );
    final budgetRows = await db.query(
      AppDatabase.tableBudgets,
      where: 'uid = ? AND (needsSync = 1 OR updatedAt > ?)',
      whereArgs: [uid, sinceMs],
    );
    final goalRows = await db.query(
      AppDatabase.tableSavingsGoals,
      where: 'uid = ? AND (needsSync = 1 OR updatedAt > ?)',
      whereArgs: [uid, sinceMs],
    );
    final recurringRows = await db.query(
      AppDatabase.tableRecurringRules,
      where: 'uid = ? AND (needsSync = 1 OR updatedAt > ?)',
      whereArgs: [uid, sinceMs],
    );

    return SyncBundle(
      categories: categoryRows.map(CategoryItem.fromMap).toList(),
      transactions: txRows.map(TransactionItem.fromMap).toList(),
      budgets: budgetRows.map(BudgetItem.fromMap).toList(),
      goals: goalRows.map(SavingsGoal.fromMap).toList(),
      recurringRules: recurringRows.map(RecurringRule.fromMap).toList(),
    );
  }

  @override
  Future<void> markSynced({
    required String uid,
    required SyncBundle bundle,
  }) async {
    if (bundle.isEmpty) return;
    final db = await _database();
    await db.transaction((txn) async {
      for (final c in bundle.categories) {
        if (c.uid != uid) continue;
        await txn.update(
          AppDatabase.tableCategories,
          {'needsSync': 0},
          where: 'id = ? AND uid = ? AND updatedAt <= ?',
          whereArgs: [c.id, uid, c.updatedAt],
        );
      }
      for (final t in bundle.transactions) {
        if (t.uid != uid) continue;
        await txn.update(
          AppDatabase.tableTransactions,
          {'needsSync': 0},
          where: 'id = ? AND uid = ? AND updatedAt <= ?',
          whereArgs: [t.id, uid, t.updatedAt],
        );
      }
      for (final b in bundle.budgets) {
        if (b.uid != uid) continue;
        await txn.update(
          AppDatabase.tableBudgets,
          {'needsSync': 0},
          where: 'id = ? AND uid = ? AND updatedAt <= ?',
          whereArgs: [b.id, uid, b.updatedAt],
        );
      }
      for (final g in bundle.goals) {
        if (g.uid != uid) continue;
        await txn.update(
          AppDatabase.tableSavingsGoals,
          {'needsSync': 0},
          where: 'id = ? AND uid = ? AND updatedAt <= ?',
          whereArgs: [g.id, uid, g.updatedAt],
        );
      }
      for (final r in bundle.recurringRules) {
        if (r.uid != uid) continue;
        await txn.update(
          AppDatabase.tableRecurringRules,
          {'needsSync': 0},
          where: 'id = ? AND uid = ? AND updatedAt <= ?',
          whereArgs: [r.id, uid, r.updatedAt],
        );
      }
    });
  }

  @override
  Future<int> mergeRemoteChanges({
    required String uid,
    required SyncBundle bundle,
  }) async {
    if (bundle.isEmpty) return 0;

    final db = await _database();
    int appliedCount = 0;

    await db.transaction((txn) async {
      for (final category in bundle.categories) {
        if (category.uid != uid) continue;
        if (await _mergeCategoryLwwWithDedup(txn, uid: uid, category: category)) {
          appliedCount++;
        }
      }

      for (final tx in bundle.transactions) {
        if (tx.uid != uid) continue;
        if (await _mergeTransactionLww(txn, uid: uid, tx: tx)) {
          appliedCount++;
        }
      }

      for (final budget in bundle.budgets) {
        if (budget.uid != uid) continue;
        if (await _mergeBudgetLwwWithDedup(txn, uid: uid, budget: budget)) {
          appliedCount++;
        }
      }

      for (final goal in bundle.goals) {
        if (goal.uid != uid) continue;
        if (await _mergeGoalLww(txn, uid: uid, goal: goal)) {
          appliedCount++;
        }
      }

      for (final rule in bundle.recurringRules) {
        if (rule.uid != uid) continue;
        if (await _mergeRecurringRuleLww(txn, uid: uid, rule: rule)) {
          appliedCount++;
        }
      }
    });

    return appliedCount;
  }

  Future<bool> _mergeCategoryLwwWithDedup(
    Transaction txn, {
    required String uid,
    required CategoryItem category,
  }) async {
    final existingRows = await txn.query(
      AppDatabase.tableCategories,
      where: 'id = ?',
      whereArgs: [category.id],
      limit: 1,
    );

    if (existingRows.isNotEmpty) {
      final existing = CategoryItem.fromMap(existingRows.first);
      if (existing.uid != uid) return false;
      if (category.updatedAt < existing.updatedAt) return false;
      if (category.updatedAt == existing.updatedAt &&
          existing.name == category.name &&
          existing.iconCode == category.iconCode &&
          existing.colorValue == category.colorValue &&
          existing.isCustom == category.isCustom &&
          existing.isDeleted == category.isDeleted) {
        return false;
      }
    }

    // Deduplicate offline-created custom categories sharing the same name.
    if (!category.isDeleted && category.isCustom) {
      final normalizedName = category.name.trim().toLowerCase();
      final dupRows = await txn.query(
        AppDatabase.tableCategories,
        where:
            'uid = ? AND isCustom = 1 AND isDeleted = 0 AND id != ? AND LOWER(TRIM(name)) = ?',
        whereArgs: [uid, category.id, normalizedName],
      );

      for (final row in dupRows) {
        final dup = CategoryItem.fromMap(row);
        if (category.updatedAt > _lastTs) {
          _lastTs = category.updatedAt;
        }
        if (dup.updatedAt > _lastTs) {
          _lastTs = dup.updatedAt;
        }
        final ts = _nextTimestamp();
        if (dup.updatedAt > category.updatedAt) {
          // Local category wins; reassign any incoming references & tombstone remote.
          await txn.insert(
            AppDatabase.tableCategories,
            _withDirty(category.copyWith(isDeleted: true, updatedAt: ts).toMap()),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          await txn.update(
            AppDatabase.tableTransactions,
            {'categoryId': dup.id, 'updatedAt': ts, 'needsSync': 1},
            where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
            whereArgs: [uid, category.id],
          );
          await txn.update(
            AppDatabase.tableBudgets,
            {'isDeleted': 1, 'updatedAt': ts, 'needsSync': 1},
            where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
            whereArgs: [uid, category.id],
          );
          await txn.update(
            AppDatabase.tableRecurringRules,
            {'categoryId': dup.id, 'updatedAt': ts, 'needsSync': 1},
            where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
            whereArgs: [uid, category.id],
          );
          return true;
        } else {
          // Incoming category wins; move transactions from duplicate local category.
          await txn.update(
            AppDatabase.tableCategories,
            {'isDeleted': 1, 'updatedAt': ts, 'needsSync': 1},
            where: 'id = ? AND uid = ?',
            whereArgs: [dup.id, uid],
          );
          await txn.update(
            AppDatabase.tableTransactions,
            {'categoryId': category.id, 'updatedAt': ts, 'needsSync': 1},
            where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
            whereArgs: [uid, dup.id],
          );
          await txn.update(
            AppDatabase.tableBudgets,
            {'isDeleted': 1, 'updatedAt': ts, 'needsSync': 1},
            where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
            whereArgs: [uid, dup.id],
          );
          await txn.update(
            AppDatabase.tableRecurringRules,
            {'categoryId': category.id, 'updatedAt': ts, 'needsSync': 1},
            where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
            whereArgs: [uid, dup.id],
          );
        }
      }
    }

    await txn.insert(
      AppDatabase.tableCategories,
      _withDirty(category.toMap(), dirty: 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (category.updatedAt > _lastTs) {
      _lastTs = category.updatedAt;
    }
    return true;
  }

  Future<bool> _mergeTransactionLww(
    Transaction txn, {
    required String uid,
    required TransactionItem tx,
  }) async {
    final existingRows = await txn.query(
      AppDatabase.tableTransactions,
      where: 'id = ?',
      whereArgs: [tx.id],
      limit: 1,
    );

    TransactionItem merged = tx;
    if (existingRows.isNotEmpty) {
      final existing = TransactionItem.fromMap(existingRows.first);
      if (existing.uid != uid) return false;
      if (tx.updatedAt < existing.updatedAt) return false;

      if (tx.updatedAt == existing.updatedAt) {
        final localMissingThumb =
            existing.receiptThumbBase64 == null && tx.receiptThumbBase64 != null;
        final deletedChanged = existing.isDeleted != tx.isDeleted;
        if (!localMissingThumb && !deletedChanged) {
          return false;
        }
      }

      // Preserve local thumbnail when cloud copy stripped it (syncReceiptThumbnails=false).
      if (tx.receiptThumbBase64 == null &&
          existing.receiptThumbBase64 != null &&
          tx.receiptFile == existing.receiptFile) {
        merged = tx.copyWith(receiptThumbBase64: existing.receiptThumbBase64);
      }
    }

    await txn.insert(
      AppDatabase.tableTransactions,
      _withDirty(merged.toMap(), dirty: 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (merged.updatedAt > _lastTs) {
      _lastTs = merged.updatedAt;
    }
    return true;
  }

  Future<bool> _mergeBudgetLwwWithDedup(
    Transaction txn, {
    required String uid,
    required BudgetItem budget,
  }) async {
    final normalizedCat =
        (budget.categoryId == null || budget.categoryId!.isEmpty)
            ? null
            : budget.categoryId;

    final existingRows = await txn.query(
      AppDatabase.tableBudgets,
      where: 'id = ?',
      whereArgs: [budget.id],
      limit: 1,
    );

    if (existingRows.isNotEmpty) {
      final existing = BudgetItem.fromMap(existingRows.first);
      if (existing.uid != uid) return false;
      if (budget.updatedAt < existing.updatedAt) return false;
      final existingCat =
          (existing.categoryId == null || existing.categoryId!.isEmpty)
              ? null
              : existing.categoryId;
      if (budget.updatedAt == existing.updatedAt &&
          existing.limitAmount == budget.limitAmount &&
          existing.isDeleted == budget.isDeleted &&
          existing.month == budget.month &&
          existingCat == normalizedCat) {
        return false;
      }
    }

    if (!budget.isDeleted) {
      final List<Map<String, Object?>> conflicts = normalizedCat == null
          ? await txn.query(
              AppDatabase.tableBudgets,
              columns: ['id', 'updatedAt'],
              where:
                  'uid = ? AND month = ? AND categoryId IS NULL AND isDeleted = 0 AND id != ?',
              whereArgs: [uid, budget.month, budget.id],
            )
          : await txn.query(
              AppDatabase.tableBudgets,
              columns: ['id', 'updatedAt'],
              where:
                  'uid = ? AND month = ? AND categoryId = ? AND isDeleted = 0 AND id != ?',
              whereArgs: [uid, budget.month, normalizedCat, budget.id],
            );

      bool newerLocalExists = false;
      final olderIds = <String>[];
      for (final row in conflicts) {
        final rowTs = (row['updatedAt'] as num?)?.toInt() ?? 0;
        if (rowTs > budget.updatedAt) {
          newerLocalExists = true;
        } else {
          olderIds.add(row['id'] as String);
        }
      }

      if (newerLocalExists) {
        if (budget.updatedAt > _lastTs) {
          _lastTs = budget.updatedAt;
        }
        final ts = _nextTimestamp();
        final tombstoned = budget.copyWith(
          clearCategoryId: normalizedCat == null,
          categoryId: normalizedCat,
          updatedAt: ts,
          isDeleted: true,
        );
        await txn.insert(
          AppDatabase.tableBudgets,
          _withDirty(tombstoned.toMap(), dirty: 1),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return true;
      }

      if (olderIds.isNotEmpty) {
        if (budget.updatedAt > _lastTs) {
          _lastTs = budget.updatedAt;
        }
        final ts = _nextTimestamp();
        for (final dupId in olderIds) {
          await txn.update(
            AppDatabase.tableBudgets,
            {'isDeleted': 1, 'updatedAt': ts, 'needsSync': 1},
            where: 'id = ? AND uid = ?',
            whereArgs: [dupId, uid],
          );
        }
      }
    }

    final normalized = normalizedCat == null
        ? budget.copyWith(clearCategoryId: true)
        : budget.copyWith(categoryId: normalizedCat);
    await txn.insert(
      AppDatabase.tableBudgets,
      _withDirty(normalized.toMap(), dirty: 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (normalized.updatedAt > _lastTs) {
      _lastTs = normalized.updatedAt;
    }
    return true;
  }

  Future<bool> _mergeGoalLww(
    Transaction txn, {
    required String uid,
    required SavingsGoal goal,
  }) async {
    final existingRows = await txn.query(
      AppDatabase.tableSavingsGoals,
      where: 'id = ?',
      whereArgs: [goal.id],
      limit: 1,
    );

    if (existingRows.isNotEmpty) {
      final existing = SavingsGoal.fromMap(existingRows.first);
      if (existing.uid != uid) return false;
      if (goal.updatedAt < existing.updatedAt) return false;
      if (goal.updatedAt == existing.updatedAt &&
          existing.title == goal.title &&
          existing.targetAmount == goal.targetAmount &&
          existing.currentAmount == goal.currentAmount &&
          existing.deadline.millisecondsSinceEpoch ==
              goal.deadline.millisecondsSinceEpoch &&
          existing.isDeleted == goal.isDeleted) {
        return false;
      }
    }

    await txn.insert(
      AppDatabase.tableSavingsGoals,
      _withDirty(goal.toMap(), dirty: 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (goal.updatedAt > _lastTs) {
      _lastTs = goal.updatedAt;
    }
    return true;
  }

  Future<bool> _mergeRecurringRuleLww(
    Transaction txn, {
    required String uid,
    required RecurringRule rule,
  }) async {
    final existingRows = await txn.query(
      AppDatabase.tableRecurringRules,
      where: 'id = ?',
      whereArgs: [rule.id],
      limit: 1,
    );

    if (existingRows.isNotEmpty) {
      final existing = RecurringRule.fromMap(existingRows.first);
      if (existing.uid != uid) return false;
      if (rule.updatedAt < existing.updatedAt) return false;
      if (rule.updatedAt == existing.updatedAt &&
          existing.title == rule.title &&
          existing.amount == rule.amount &&
          existing.categoryId == rule.categoryId &&
          existing.type == rule.type &&
          existing.frequency == rule.frequency &&
          existing.nextDueDate.millisecondsSinceEpoch ==
              rule.nextDueDate.millisecondsSinceEpoch &&
          existing.isActive == rule.isActive &&
          existing.isDeleted == rule.isDeleted) {
        return false;
      }
    }

    await txn.insert(
      AppDatabase.tableRecurringRules,
      _withDirty(rule.toMap(), dirty: 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (rule.updatedAt > _lastTs) {
      _lastTs = rule.updatedAt;
    }
    return true;
  }
}
