import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../models/group_models.dart';
import 'app_database.dart';

/// Offline cache contract for Family Groups & Shared Expenses.
abstract class GroupCacheStore {
  Future<void> saveGroups(String uid, List<SpendGroup> groups);
  Future<List<SpendGroup>> loadGroups(String uid);
  Future<void> saveGroupExpenses(
    String uid,
    String groupId,
    List<SharedExpense> expenses,
  );
  Future<List<SharedExpense>> loadGroupExpenses(String uid, String groupId);
  Future<void> clearForUser(String uid);
}

/// SQLite v5 implementation backed by `cached_groups` and `cached_shared_expenses`.
class SqliteGroupCacheStore implements GroupCacheStore {
  final AppDatabase _db;

  SqliteGroupCacheStore({AppDatabase? db}) : _db = db ?? AppDatabase.instance;

  @override
  Future<void> saveGroups(String uid, List<SpendGroup> groups) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete(
        AppDatabase.tableCachedGroups,
        where: 'uid = ?',
        whereArgs: [uid],
      );
      final batch = txn.batch();
      for (final g in groups) {
        batch.insert(
          AppDatabase.tableCachedGroups,
          {
            'uid': uid,
            'groupId': g.id,
            'payloadJson': jsonEncode(g.toMap()),
            'updatedAt': g.updatedAt,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<List<SpendGroup>> loadGroups(String uid) async {
    final db = await _db.database;
    final rows = await db.query(
      AppDatabase.tableCachedGroups,
      where: 'uid = ?',
      whereArgs: [uid],
      orderBy: 'updatedAt DESC',
    );
    final result = <SpendGroup>[];
    for (final row in rows) {
      try {
        final raw = row['payloadJson'] as String?;
        if (raw == null || raw.isEmpty) continue;
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          result.add(SpendGroup.fromMap(decoded));
        }
      } catch (_) {}
    }
    return result;
  }

  @override
  Future<void> saveGroupExpenses(
    String uid,
    String groupId,
    List<SharedExpense> expenses,
  ) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete(
        AppDatabase.tableCachedSharedExpenses,
        where: 'uid = ? AND groupId = ?',
        whereArgs: [uid, groupId],
      );
      final batch = txn.batch();
      for (final e in expenses) {
        batch.insert(
          AppDatabase.tableCachedSharedExpenses,
          {
            'uid': uid,
            'groupId': groupId,
            'expenseId': e.id,
            'payloadJson': jsonEncode(e.toMap()),
            'updatedAt': e.updatedAt,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<List<SharedExpense>> loadGroupExpenses(
    String uid,
    String groupId,
  ) async {
    final db = await _db.database;
    final rows = await db.query(
      AppDatabase.tableCachedSharedExpenses,
      where: 'uid = ? AND groupId = ?',
      whereArgs: [uid, groupId],
      orderBy: 'updatedAt DESC',
    );
    final result = <SharedExpense>[];
    for (final row in rows) {
      try {
        final raw = row['payloadJson'] as String?;
        if (raw == null || raw.isEmpty) continue;
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          result.add(SharedExpense.fromMap(decoded));
        }
      } catch (_) {}
    }
    return result;
  }

  @override
  Future<void> clearForUser(String uid) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete(
        AppDatabase.tableCachedGroups,
        where: 'uid = ?',
        whereArgs: [uid],
      );
      await txn.delete(
        AppDatabase.tableCachedSharedExpenses,
        where: 'uid = ?',
        whereArgs: [uid],
      );
    });
  }
}

/// In-memory cache used in widget/unit tests and local preview mode.
class InMemoryGroupCacheStore implements GroupCacheStore {
  final Map<String, List<SpendGroup>> _groups = {};
  final Map<String, Map<String, List<SharedExpense>>> _expenses = {};

  @override
  Future<void> saveGroups(String uid, List<SpendGroup> groups) async {
    _groups[uid] = List<SpendGroup>.from(groups);
  }

  @override
  Future<List<SpendGroup>> loadGroups(String uid) async =>
      List<SpendGroup>.from(_groups[uid] ?? const []);

  @override
  Future<void> saveGroupExpenses(
    String uid,
    String groupId,
    List<SharedExpense> expenses,
  ) async {
    _expenses.putIfAbsent(uid, () => {})[groupId] =
        List<SharedExpense>.from(expenses);
  }

  @override
  Future<List<SharedExpense>> loadGroupExpenses(
    String uid,
    String groupId,
  ) async =>
      List<SharedExpense>.from(_expenses[uid]?[groupId] ?? const []);

  @override
  Future<void> clearForUser(String uid) async {
    _groups.remove(uid);
    _expenses.remove(uid);
  }
}
