// lib/core/database/database_helper.dart
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../constants/app_constants.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('hisab_book.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // 1. Accounts Table
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        opening_balance REAL NOT NULL,
        current_balance REAL NOT NULL,
        color_hex TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        description TEXT,
        is_default INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // 2. Categories Table
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // 3. Transactions Table
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        category_id TEXT,
        account_id TEXT NOT NULL,
        to_account_id TEXT,
        date_time TEXT NOT NULL,
        payment_method TEXT NOT NULL,
        description TEXT NOT NULL,
        notes TEXT,
        tags TEXT,
        receipt_path TEXT,
        is_starred INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
      )
    ''');

    // 4. Budgets Table
    await db.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category_id TEXT,
        amount REAL NOT NULL,
        period TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // 5. Savings Goals Table
    await db.execute('''
      CREATE TABLE savings_goals (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        target_amount REAL NOT NULL,
        current_amount REAL NOT NULL,
        target_date TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 6. Debts Table
    await db.execute('''
      CREATE TABLE debts (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        person_name TEXT NOT NULL,
        amount REAL NOT NULL,
        remaining_amount REAL NOT NULL,
        date TEXT NOT NULL,
        due_date TEXT,
        status TEXT NOT NULL,
        account_id TEXT,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 7. Debt Payments Table
    await db.execute('''
      CREATE TABLE debt_payments (
        id TEXT PRIMARY KEY,
        debt_id TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        account_id TEXT NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (debt_id) REFERENCES debts(id) ON DELETE CASCADE
      )
    ''');

    // 8. Recurring Transactions Table
    await db.execute('''
      CREATE TABLE recurring_transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        category_id TEXT,
        account_id TEXT NOT NULL,
        interval TEXT NOT NULL,
        start_date TEXT NOT NULL,
        next_due_date TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        description TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // Indexes for fast querying
    await db.execute('CREATE INDEX idx_trans_date ON transactions(date_time);');
    await db.execute('CREATE INDEX idx_trans_account ON transactions(account_id);');
    await db.execute('CREATE INDEX idx_trans_category ON transactions(category_id);');
    await db.execute('CREATE INDEX idx_trans_type ON transactions(type);');

    // Seed default data
    await _seedDefaults(db);
  }

  Future<void> _seedDefaults(DatabaseExecutor db) async {
    final now = DateTime.now().toIso8601String();
    const uuid = Uuid();

    // Default Accounts
    for (final acc in AppConstants.defaultAccounts) {
      await db.insert('accounts', {
        'id': uuid.v4(),
        'name': acc['name'],
        'type': acc['type'],
        'opening_balance': acc['opening_balance'],
        'current_balance': acc['opening_balance'],
        'color_hex': acc['color_hex'],
        'icon_name': acc['icon_name'],
        'description': acc['description'],
        'is_default': acc['is_default'],
        'created_at': now,
      });
    }

    // Default Expense Categories
    for (final cat in AppConstants.defaultExpenseCategories) {
      await db.insert('categories', {
        'id': uuid.v4(),
        'name': cat['name'],
        'type': 'expense',
        'icon_name': cat['icon'],
        'color_hex': cat['color'],
        'is_default': 1,
        'created_at': now,
      });
    }

    // Default Income Categories
    for (final cat in AppConstants.defaultIncomeCategories) {
      await db.insert('categories', {
        'id': uuid.v4(),
        'name': cat['name'],
        'type': 'income',
        'icon_name': cat['icon'],
        'color_hex': cat['color'],
        'is_default': 1,
        'created_at': now,
      });
    }
  }

  Future<void> resetAllData() async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete('debt_payments');
      await txn.delete('debts');
      await txn.delete('recurring_transactions');
      await txn.delete('savings_goals');
      await txn.delete('budgets');
      await txn.delete('transactions');
      await txn.delete('accounts');
      await txn.delete('categories');
      await _seedDefaults(txn);
    });
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
