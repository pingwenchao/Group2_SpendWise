import 'package:sqflite/sqflite.dart';

import '../../models/budget_item.dart';
import '../../models/category_item.dart';
import '../../models/savings_goal.dart';
import '../../models/transaction_item.dart';
import '../../models/user_profile.dart';
import '../local/app_database.dart';
import 'spendwise_repository.dart';

/// Offline-first SQLite implementation of [SpendWiseRepository].
///
/// Enforces per-UID data isolation (`WHERE uid = ? AND isDeleted = 0`),
/// monotonic timestamps, atomic custom-category deletion, NULL-safe overall
/// budget upserts, and Last-Write-Wins delta merging for cloud sync.
class SqliteSpendWiseRepository implements SpendWiseRepository {
  final AppDatabase _db;
  int _lastTs = 0;

  SqliteSpendWiseRepository({AppDatabase? db})
      : _db = db ?? AppDatabase.instance;

  int _nextTimestamp() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastTs = now > _lastTs ? now : _lastTs + 1;
    return _lastTs;
  }

  // ---------------------------------------------------------------------------
  // User Profile
  // ---------------------------------------------------------------------------

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    final db = await _db.database;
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
    final db = await _db.database;
    final stamped = profile.copyWith(updatedAt: _nextTimestamp());
    await db.insert(
      AppDatabase.tableUsers,
      stamped.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------

  @override
  Future<void> seedDefaultCategories(String uid) async {
    final db = await _db.database;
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
        category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<CategoryItem>> getCategories(String uid) async {
    final db = await _db.database;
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
    final db = await _db.database;
    final stamped = category.copyWith(updatedAt: _nextTimestamp());
    await db.insert(
      AppDatabase.tableCategories,
      stamped.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteCustomCategory({
    required String uid,
    required String categoryId,
  }) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      // 1. Verify category belongs to uid and is a custom category.
      final rows = await txn.query(
        AppDatabase.tableCategories,
        where: 'id = ? AND uid = ? AND isCustom = 1 AND isDeleted = 0',
        whereArgs: [categoryId, uid],
        limit: 1,
      );
      if (rows.isEmpty) return;

      // Ensure built-in defaults (including Other) exist before reassignment.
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
            cat.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }

      final ts = _nextTimestamp();
      final otherId = CategoryItem.otherCategoryIdFor(uid);

      // 2. Soft-delete the custom category.
      await txn.update(
        AppDatabase.tableCategories,
        {'isDeleted': 1, 'updatedAt': ts},
        where: 'id = ? AND uid = ?',
        whereArgs: [categoryId, uid],
      );

      // 3. Atomically reassign linked transactions to Other.
      await txn.update(
        AppDatabase.tableTransactions,
        {'categoryId': otherId, 'updatedAt': ts},
        where: 'uid = ? AND categoryId = ? AND isDeleted = 0',
        whereArgs: [uid, categoryId],
      );

      // 4. Soft-delete linked budgets (never reassign budgets to Other).
      await txn.update(
        AppDatabase.tableBudgets,
        {'isDeleted': 1, 'updatedAt': ts},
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
    final db = await _db.database;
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
    final db = await _db.database;
    final stamped = transaction.copyWith(updatedAt: _nextTimestamp());
    await db.insert(
      AppDatabase.tableTransactions,
      stamped.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTransaction({
    required String uid,
    required String transactionId,
  }) async {
    final db = await _db.database;
    await db.update(
      AppDatabase.tableTransactions,
      {'isDeleted': 1, 'updatedAt': _nextTimestamp()},
      where: 'id = ? AND uid = ?',
      whereArgs: [transactionId, uid],
    );
  }

  // ---------------------------------------------------------------------------
  // Budgets (nullable categoryId = overall monthly budget)
  // ---------------------------------------------------------------------------

  @override
  Future<List<BudgetItem>> getBudgets(String uid, {String? month}) async {
    final db = await _db.database;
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
    final db = await _db.database;
    final String? normalizedCategoryId =
        (budget.categoryId == null || budget.categoryId!.isEmpty)
            ? null
            : budget.categoryId;

    await db.transaction((txn) async {
      final List<Map<String, Object?>> existingRows;
      if (normalizedCategoryId == null) {
        existingRows = await txn.query(
          AppDatabase.tableBudgets,
          where:
              'uid = ? AND month = ? AND categoryId IS NULL AND isDeleted = 0',
          whereArgs: [budget.uid, budget.month],
          limit: 1,
        );
      } else {
        existingRows = await txn.query(
          AppDatabase.tableBudgets,
          where: 'uid = ? AND month = ? AND categoryId = ? AND isDeleted = 0',
          whereArgs: [budget.uid, budget.month, normalizedCategoryId],
          limit: 1,
        );
      }

      final ts = _nextTimestamp();
      if (existingRows.isNotEmpty) {
        final existingId = existingRows.first['id'] as String;
        if (existingId != budget.id) {
          await txn.update(
            AppDatabase.tableBudgets,
            {
              'limitAmount': budget.limitAmount,
              'updatedAt': ts,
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
        stamped.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  @override
  Future<void> deleteBudget({
    required String uid,
    required String budgetId,
  }) async {
    final db = await _db.database;
    await db.update(
      AppDatabase.tableBudgets,
      {'isDeleted': 1, 'updatedAt': _nextTimestamp()},
      where: 'id = ? AND uid = ?',
      whereArgs: [budgetId, uid],
    );
  }

  // ---------------------------------------------------------------------------
  // Savings Goals (SpendWise Pro)
  // ---------------------------------------------------------------------------

  @override
  Future<List<SavingsGoal>> getSavingsGoals(String uid) async {
    final db = await _db.database;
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
    final db = await _db.database;
    final stamped = goal.copyWith(updatedAt: _nextTimestamp());
    await db.insert(
      AppDatabase.tableSavingsGoals,
      stamped.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteSavingsGoal({
    required String uid,
    required String goalId,
  }) async {
    final db = await _db.database;
    await db.update(
      AppDatabase.tableSavingsGoals,
      {'isDeleted': 1, 'updatedAt': _nextTimestamp()},
      where: 'id = ? AND uid = ?',
      whereArgs: [goalId, uid],
    );
  }

  // ---------------------------------------------------------------------------
  // Incremental Sync (includes soft-deleted tombstones)
  // ---------------------------------------------------------------------------

  @override
  Future<SyncBundle> getModifiedSince({
    required String uid,
    required int sinceMs,
  }) async {
    final db = await _db.database;

    final categoryRows = await db.query(
      AppDatabase.tableCategories,
      where: 'uid = ? AND updatedAt > ?',
      whereArgs: [uid, sinceMs],
    );
    final txRows = await db.query(
      AppDatabase.tableTransactions,
      where: 'uid = ? AND updatedAt > ?',
      whereArgs: [uid, sinceMs],
    );
    final budgetRows = await db.query(
      AppDatabase.tableBudgets,
      where: 'uid = ? AND updatedAt > ?',
      whereArgs: [uid, sinceMs],
    );
    final goalRows = await db.query(
      AppDatabase.tableSavingsGoals,
      where: 'uid = ? AND updatedAt > ?',
      whereArgs: [uid, sinceMs],
    );

    return SyncBundle(
      categories: categoryRows.map(CategoryItem.fromMap).toList(),
      transactions: txRows.map(TransactionItem.fromMap).toList(),
      budgets: budgetRows.map(BudgetItem.fromMap).toList(),
      goals: goalRows.map(SavingsGoal.fromMap).toList(),
    );
  }

  @override
  Future<void> mergeRemoteChanges({
    required String uid,
    required SyncBundle bundle,
  }) async {
    if (bundle.isEmpty) return;

    final db = await _db.database;
    await db.transaction((txn) async {
      for (final category in bundle.categories) {
        if (category.uid != uid) continue;
        await _mergeLwwRow(
          txn,
          table: AppDatabase.tableCategories,
          uid: uid,
          id: category.id,
          remoteUpdatedAt: category.updatedAt,
          values: category.toMap(),
        );
      }

      for (final tx in bundle.transactions) {
        if (tx.uid != uid) continue;
        await _mergeLwwRow(
          txn,
          table: AppDatabase.tableTransactions,
          uid: uid,
          id: tx.id,
          remoteUpdatedAt: tx.updatedAt,
          values: tx.toMap(),
        );
      }

      for (final budget in bundle.budgets) {
        if (budget.uid != uid) continue;
        await _mergeBudgetLwwWithDedup(txn, uid: uid, budget: budget);
      }

      for (final goal in bundle.goals) {
        if (goal.uid != uid) continue;
        await _mergeLwwRow(
          txn,
          table: AppDatabase.tableSavingsGoals,
          uid: uid,
          id: goal.id,
          remoteUpdatedAt: goal.updatedAt,
          values: goal.toMap(),
        );
      }
    });
  }

  Future<void> _mergeBudgetLwwWithDedup(
    Transaction txn, {
    required String uid,
    required BudgetItem budget,
  }) async {
    final existing = await txn.query(
      AppDatabase.tableBudgets,
      columns: ['uid', 'updatedAt'],
      where: 'id = ?',
      whereArgs: [budget.id],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final existingUid = existing.first['uid'] as String?;
      if (existingUid != null && existingUid != uid) return;
      final localUpdatedAt = (existing.first['updatedAt'] as num?)?.toInt() ?? 0;
      if (budget.updatedAt < localUpdatedAt) return;
    }

    final normalizedCat =
        (budget.categoryId == null || budget.categoryId!.isEmpty)
            ? null
            : budget.categoryId;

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
        final tombstoned = budget.copyWith(
          clearCategoryId: normalizedCat == null,
          categoryId: normalizedCat,
          isDeleted: true,
        );
        await txn.insert(
          AppDatabase.tableBudgets,
          tombstoned.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        if (budget.updatedAt > _lastTs) {
          _lastTs = budget.updatedAt;
        }
        return;
      }

      for (final dupId in olderIds) {
        await txn.update(
          AppDatabase.tableBudgets,
          {'isDeleted': 1},
          where: 'id = ? AND uid = ?',
          whereArgs: [dupId, uid],
        );
      }
    }

    final normalized = normalizedCat == null
        ? budget.copyWith(clearCategoryId: true)
        : budget.copyWith(categoryId: normalizedCat);
    await txn.insert(
      AppDatabase.tableBudgets,
      normalized.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (budget.updatedAt > _lastTs) {
      _lastTs = budget.updatedAt;
    }
  }

  Future<void> _mergeLwwRow(
    Transaction txn, {
    required String table,
    required String uid,
    required String id,
    required int remoteUpdatedAt,
    required Map<String, dynamic> values,
  }) async {
    final existing = await txn.query(
      table,
      columns: ['uid', 'updatedAt'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final existingUid = existing.first['uid'] as String?;
      if (existingUid != null && existingUid != uid) {
        // Ignore mismatched UID records to preserve strict account isolation.
        return;
      }
      final localUpdatedAt = (existing.first['updatedAt'] as num?)?.toInt() ?? 0;
      if (remoteUpdatedAt < localUpdatedAt) {
        return;
      }
    }

    await txn.insert(
      table,
      values,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (remoteUpdatedAt > _lastTs) {
      _lastTs = remoteUpdatedAt;
    }
  }
}
