import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Singleton SQLite helper for SpendWise local offline-first storage.
///
/// Manages 5 normalized tables (`users`, `categories`, `transactions`,
/// `budgets`, `savings_goals`) and 4 composite indexes supporting per-UID
/// isolation and incremental `updatedAt` delta sync.
class AppDatabase {
  AppDatabase._internal();

  static final AppDatabase instance = AppDatabase._internal();

  factory AppDatabase() => instance;

  static const String databaseName = 'spendwise.db';
  static const int databaseVersion = 1;

  static const String tableUsers = 'users';
  static const String tableCategories = 'categories';
  static const String tableTransactions = 'transactions';
  static const String tableBudgets = 'budgets';
  static const String tableSavingsGoals = 'savings_goals';

  Database? _database;
  Future<Database>? _opening;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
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
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableUsers (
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
      CREATE TABLE $tableCategories (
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
        updatedAt INTEGER NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0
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
        isDeleted INTEGER NOT NULL DEFAULT 0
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
        isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_cat_uid_sync ON $tableCategories (uid, isDeleted, updatedAt)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_uid_date ON $tableTransactions (uid, isDeleted, date DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_bud_uid_month ON $tableBudgets (uid, isDeleted, month)',
    );
    await db.execute(
      'CREATE INDEX idx_goal_uid_sync ON $tableSavingsGoals (uid, isDeleted, updatedAt)',
    );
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
