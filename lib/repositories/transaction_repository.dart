// lib/repositories/transaction_repository.dart
import 'package:sqflite/sqflite.dart';
import '../core/database/database_helper.dart';
import '../models/transaction.dart';
import 'account_repository.dart';

class TransactionRepository {
  final AccountRepository _accountRepo = AccountRepository();

  Future<List<TransactionItem>> getTransactions({
    String? type,
    String? accountId,
    String? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
    bool? isStarred,
    String sortBy = 'date_time',
    bool ascending = false,
    int limit = 100,
    int offset = 0,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (type != null && type.isNotEmpty) {
      whereClauses.add('type = ?');
      whereArgs.add(type);
    }
    if (accountId != null && accountId.isNotEmpty) {
      whereClauses.add('(account_id = ? OR to_account_id = ?)');
      whereArgs.add(accountId);
      whereArgs.add(accountId);
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      whereClauses.add('category_id = ?');
      whereArgs.add(categoryId);
    }
    if (startDate != null) {
      whereClauses.add('date_time >= ?');
      whereArgs.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      whereClauses.add('date_time <= ?');
      whereArgs.add(endDate.toIso8601String());
    }
    if (isStarred != null) {
      whereClauses.add('is_starred = ?');
      whereArgs.add(isStarred ? 1 : 0);
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      whereClauses.add('(description LIKE ? OR notes LIKE ? OR tags LIKE ?)');
      final term = '%${searchQuery.trim()}%';
      whereArgs.add(term);
      whereArgs.add(term);
      whereArgs.add(term);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    final order = '$sortBy ${ascending ? 'ASC' : 'DESC'}';

    final result = await db.query(
      'transactions',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: order,
      limit: limit,
      offset: offset,
    );

    return result.map((e) => TransactionItem.fromMap(e)).toList();
  }

  Future<TransactionItem?> getTransactionById(String id) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('transactions', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return TransactionItem.fromMap(result.first);
    }
    return null;
  }

  Future<void> insertTransaction(TransactionItem item) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      await txn.insert('transactions', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    });

    // Update account balances
    await _accountRepo.recalculateAccountBalance(item.accountId);
    if (item.toAccountId != null && item.toAccountId!.isNotEmpty) {
      await _accountRepo.recalculateAccountBalance(item.toAccountId!);
    }
  }

  Future<void> updateTransaction(TransactionItem oldItem, TransactionItem newItem) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      await txn.update('transactions', newItem.toMap(), where: 'id = ?', whereArgs: [newItem.id]);
    });

    // Recalculate affected accounts
    final accountsToUpdate = {
      oldItem.accountId,
      newItem.accountId,
      if (oldItem.toAccountId != null) oldItem.toAccountId!,
      if (newItem.toAccountId != null) newItem.toAccountId!,
    };

    for (final accId in accountsToUpdate) {
      await _accountRepo.recalculateAccountBalance(accId);
    }
  }

  Future<void> deleteTransaction(TransactionItem item) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      await txn.delete('transactions', where: 'id = ?', whereArgs: [item.id]);
    });

    await _accountRepo.recalculateAccountBalance(item.accountId);
    if (item.toAccountId != null) {
      await _accountRepo.recalculateAccountBalance(item.toAccountId!);
    }
  }

  Future<void> toggleStarred(String id, bool isStarred) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'transactions',
      {'is_starred': isStarred ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<TransactionItem>> getRecentTransactions({int limit = 5}) async {
    return getTransactions(limit: limit, sortBy: 'date_time', ascending: false);
  }

  // Summary calculation: Income, Expense, Net Savings
  Future<Map<String, double>> getSummary({DateTime? startDate, DateTime? endDate}) async {
    final db = await DatabaseHelper.instance.database;

    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (startDate != null) {
      whereClauses.add('date_time >= ?');
      whereArgs.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      whereClauses.add('date_time <= ?');
      whereArgs.add(endDate.toIso8601String());
    }

    final where = whereClauses.isNotEmpty ? ' AND ${whereClauses.join(' AND ')}' : '';

    // Operating Income (income + refund)
    final incRes = await db.rawQuery(
      "SELECT SUM(amount) as s FROM transactions WHERE type IN ('income', 'refund') $where",
      whereArgs,
    );
    final totalIncome = (incRes.first['s'] as num?)?.toDouble() ?? 0.0;

    // Operating Expense
    final expRes = await db.rawQuery(
      "SELECT SUM(amount) as s FROM transactions WHERE type = 'expense' $where",
      whereArgs,
    );
    final totalExpense = (expRes.first['s'] as num?)?.toDouble() ?? 0.0;

    return {
      'income': totalIncome,
      'expense': totalExpense,
      'savings': totalIncome - totalExpense,
    };
  }

  // Category breakdown for expenses
  Future<List<Map<String, dynamic>>> getExpenseCategoryBreakdown({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await DatabaseHelper.instance.database;

    final whereClauses = ["t.type = 'expense'"];
    final whereArgs = <dynamic>[];

    if (startDate != null) {
      whereClauses.add('t.date_time >= ?');
      whereArgs.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      whereClauses.add('t.date_time <= ?');
      whereArgs.add(endDate.toIso8601String());
    }

    final where = whereClauses.join(' AND ');

    final query = '''
      SELECT c.name as name, c.icon_name as icon, c.color_hex as color, SUM(t.amount) as amount
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE $where
      GROUP BY c.name
      ORDER BY amount DESC
    ''';

    final result = await db.rawQuery(query, whereArgs);
    return result.map((r) => {
      'name': (r['name'] as String?) ?? 'Uncategorized',
      'icon': (r['icon'] as String?) ?? 'more_horiz',
      'color': (r['color'] as String?) ?? '0xFF94A3B8',
      'amount': (r['amount'] as num?)?.toDouble() ?? 0.0,
    }).toList();
  }

  // Spending trend by day for line charts
  Future<List<Map<String, dynamic>>> getDailySpendingTrend({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await DatabaseHelper.instance.database;

    final query = '''
      SELECT SUBSTR(date_time, 1, 10) as day, SUM(amount) as total
      FROM transactions
      WHERE type = 'expense' AND date_time >= ? AND date_time <= ?
      GROUP BY day
      ORDER BY day ASC
    ''';

    final result = await db.rawQuery(query, [
      startDate.toIso8601String(),
      endDate.toIso8601String(),
    ]);

    return result.map((r) => {
      'day': r['day'] as String,
      'total': (r['total'] as num?)?.toDouble() ?? 0.0,
    }).toList();
  }
}
