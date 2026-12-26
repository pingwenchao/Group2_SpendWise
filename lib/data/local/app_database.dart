import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Singleton SQLite helper for SpendWise local offline-first storage.
///
/// Manages 5 normalized tables (`users`, `categories`, `transactions`,
/// `budgets`, `savings_goals`) with schema migrations (`onUpgrade`),
/// per-UID isolation, dirty-row tracking (`needsSync`), and composite indexes.
class AppDatabase {
  AppDatabase._internal();

  static final AppDatabase instance = AppDatabase._internal();

  factory AppDatabase() => instance;

  /// Creates an isolated instance backed by a pre-opened [Database] (e.g., via
  /// `sqflite_common_ffi` during automated tests).
  AppDatabase.forTest(Database db)
      : _database = db,
        _isTestInstance = true;

  bool _isTestInstance = false;

  static const String databaseName = 'spendwise.db';
  static const int databaseVersion = 6;

  static const String tableUsers = 'users';
  static const String tableCategories = 'categories';
  static const String tableTransactions = 'transactions';
  static const String tableBudgets = 'budgets';
  static const String tableSavingsGoals = 'savings_goals';
  static const String tableRecurringRules = 'recurring_rules';
  static const String tableCachedGroups = 'cached_groups';
  static const String tableCachedSharedExpenses = 'cached_shared_expenses';

  Database? _database;
  Future<Database>? _opening;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    if (_isTestInstance) {
      throw StateError('Test AppDatabase instance has been closed.');
    }
    _opening ??= _open();
    try {
      _database = await _opening;
      return _database!;
    } finally {
      _opening = null;
    }
  }

  Future<Database> _open() async {
    final databasesPath = await getDatabasesPath();
    final fullPath = p.join(databasesPath, databaseName);
    return openDatabase(
      fullPath,
      version: databaseVersion,
      onCreate: onCreateSchema,
      onUpgrade: onUpgradeSchema,
    );
  }

  /// Creates the full SpendWise schema for version [version]. Exposed for
  /// deterministic migration testing with `sqflite_common_ffi`.
  static Future<void> onCreateSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableUsers (
        uid TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        planTier TEXT NOT NULL DEFAULT 'free',
        emailVerified INTEGER NOT NULL DEFAULT 0,
        syncReceiptThumbnails INTEGER NOT NULL DEFAULT 0,
        currencyCode TEXT NOT NULL DEFAULT 'MYR',
        localeCode TEXT,
        bio TEXT,
        avatarPreset TEXT,
        avatarBase64 TEXT,
        updatedAt INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableCategories (
        id TEXT PRIMARY KEY,
        uid TEXT NOT NULL,
        name TEXT NOT NULL,
        iconCode INTEGER NOT NULL,
        colorValue INTEGER NOT NULL,
        isCustom INTEGER NOT NULL DEFAULT 0,
        updatedAt INTEGER NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0,
        needsSync INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableTransactions (
        id TEXT PRIMARY KEY,
        uid TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        categoryId TEXT NOT NULL,
        date INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        receiptFile TEXT,
        receiptThumbBase64 TEXT,
        originalAmount REAL,
        originalCurrency TEXT,
        updatedAt INTEGER NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0,
        needsSync INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableBudgets (
        id TEXT PRIMARY KEY,
        uid TEXT NOT NULL,
        categoryId TEXT,
        month TEXT NOT NULL,
        limitAmount REAL NOT NULL,
        updatedAt INTEGER NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0,
        needsSync INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableSavingsGoals (
        id TEXT PRIMARY KEY,
        uid TEXT NOT NULL,
        title TEXT NOT NULL,
        targetAmount REAL NOT NULL,
        currentAmount REAL NOT NULL DEFAULT 0,
        deadline INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0,
        needsSync INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await _createRecurringRulesTable(db);
    await _createGroupCacheTables(db);

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cat_uid_sync ON $tableCategories (uid, isDeleted, updatedAt)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_uid_date ON $tableTransactions (uid, isDeleted, date DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_bud_uid_month ON $tableBudgets (uid, isDeleted, month)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_goal_uid_sync ON $tableSavingsGoals (uid, isDeleted, updatedAt)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_rec_uid_due ON $tableRecurringRules (uid, isDeleted, nextDueDate ASC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_rec_uid_dirty ON $tableRecurringRules (uid, needsSync, updatedAt)',
    );
    await _createDirtySyncIndexes(db);
  }

  static Future<void> _createRecurringRulesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableRecurringRules (
        id TEXT PRIMARY KEY,
        uid TEXT NOT NULL,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        categoryId TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'expense',
        frequency TEXT NOT NULL DEFAULT 'monthly',
        nextDueDate INTEGER NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 1,
        updatedAt INTEGER NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0,
        needsSync INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  static Future<void> _createGroupCacheTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableCachedGroups (
        uid TEXT NOT NULL,
        groupId TEXT NOT NULL,
        payloadJson TEXT NOT NULL,
        updatedAt INTEGER NOT NULL,
        PRIMARY KEY (uid, groupId)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableCachedSharedExpenses (
        uid TEXT NOT NULL,
        groupId TEXT NOT NULL,
        expenseId TEXT NOT NULL,
        payloadJson TEXT NOT NULL,
        updatedAt INTEGER NOT NULL,
        PRIMARY KEY (uid, expenseId)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cg_exp_uid_group ON $tableCachedSharedExpenses (uid, groupId, updatedAt DESC)',
    );
  }

  /// Migrates legacy SpendWise SQLite databases forward cleanly without data loss.
  static Future<void> onUpgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      for (final table in const [
        tableCategories,
        tableTransactions,
        tableBudgets,
        tableSavingsGoals,
      ]) {
        final hasCol = await _tableHasColumn(db, table, 'needsSync');
        if (!hasCol) {
          await db.execute(
            'ALTER TABLE $table ADD COLUMN needsSync INTEGER NOT NULL DEFAULT 1',
          );
        }
      }
      await _createDirtySyncIndexes(db);
    }
    if (oldVersion < 3) {
      if (!await _tableHasColumn(db, tableUsers, 'currencyCode')) {
        await db.execute(
          "ALTER TABLE $tableUsers ADD COLUMN currencyCode TEXT NOT NULL DEFAULT 'MYR'",
        );
      }
      if (!await _tableHasColumn(db, tableUsers, 'localeCode')) {
        await db.execute(
          'ALTER TABLE $tableUsers ADD COLUMN localeCode TEXT',
        );
      }
      if (!await _tableHasColumn(db, tableTransactions, 'originalAmount')) {
        await db.execute(
          'ALTER TABLE $tableTransactions ADD COLUMN originalAmount REAL',
        );
      }
      if (!await _tableHasColumn(db, tableTransactions, 'originalCurrency')) {
        await db.execute(
          'ALTER TABLE $tableTransactions ADD COLUMN originalCurrency TEXT',
        );
      }
    }
    if (oldVersion < 4) {
      await _createRecurringRulesTable(db);
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_rec_uid_due ON $tableRecurringRules (uid, isDeleted, nextDueDate ASC)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_rec_uid_dirty ON $tableRecurringRules (uid, needsSync, updatedAt)',
      );
    }
    if (oldVersion < 5) {
      await _createGroupCacheTables(db);
    }
    if (oldVersion < 6) {
      for (final col in const ['bio', 'avatarPreset', 'avatarBase64']) {
        if (!await _tableHasColumn(db, tableUsers, col)) {
          await db.execute('ALTER TABLE $tableUsers ADD COLUMN $col TEXT');
        }
      }
    }
  }

  static Future<void> _createDirtySyncIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cat_uid_dirty ON $tableCategories (uid, needsSync, updatedAt)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_uid_dirty ON $tableTransactions (uid, needsSync, updatedAt)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_bud_uid_dirty ON $tableBudgets (uid, needsSync, updatedAt)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_goal_uid_dirty ON $tableSavingsGoals (uid, needsSync, updatedAt)',
    );
  }

  static Future<bool> _tableHasColumn(
    Database db,
    String table,
    String column,
  ) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    for (final row in rows) {
      if (row['name'] == column) return true;
    }
    return false;
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    _opening = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
