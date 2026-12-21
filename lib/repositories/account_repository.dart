// lib/repositories/account_repository.dart
import 'package:sqflite/sqflite.dart';
import '../core/database/database_helper.dart';
import '../models/account.dart';

class AccountRepository {
  Future<List<Account>> getAllAccounts() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('accounts', orderBy: 'is_default DESC, name ASC');
    return result.map((e) => Account.fromMap(e)).toList();
  }

  Future<Account?> getAccountById(String id) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('accounts', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return Account.fromMap(result.first);
    }
    return null;
  }

  Future<void> insertAccount(Account account) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('accounts', account.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateAccount(Account account) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('accounts', account.toMap(), where: 'id = ?', whereArgs: [account.id]);
  }

  Future<bool> deleteAccount(String id) async {
    final db = await DatabaseHelper.instance.database;

    // Check if referenced by transactions
    final txCount = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM transactions WHERE account_id = ? OR to_account_id = ?',
      [id, id],
    ));

    if ((txCount ?? 0) > 0) {
      // Cannot delete account with transaction history
      return false;
    }

    await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
    return true;
  }

  Future<double> getTotalNetWorth() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery('SELECT SUM(current_balance) as total FROM accounts');
    final total = result.first['total'];
    return (total as num?)?.toDouble() ?? 0.0;
  }

  // Recalculate and update current balance based on transactions & initial balance
  Future<void> recalculateAccountBalance(String accountId) async {
    final db = await DatabaseHelper.instance.database;

    final accResult = await db.query('accounts', where: 'id = ?', whereArgs: [accountId]);
    if (accResult.isEmpty) return;
    final openingBalance = (accResult.first['opening_balance'] as num).toDouble();

    // 1. Income (+)
    final incRes = await db.rawQuery(
      "SELECT SUM(amount) as s FROM transactions WHERE account_id = ? AND type = 'income'",
      [accountId],
    );
    final totalIncome = (incRes.first['s'] as num?)?.toDouble() ?? 0.0;

    // 2. Expense (-)
    final expRes = await db.rawQuery(
      "SELECT SUM(amount) as s FROM transactions WHERE account_id = ? AND type = 'expense'",
      [accountId],
    );
    final totalExpense = (expRes.first['s'] as num?)?.toDouble() ?? 0.0;

    // 3. Transfers In (+)
    final tInRes = await db.rawQuery(
      "SELECT SUM(amount) as s FROM transactions WHERE to_account_id = ? AND type = 'transfer'",
      [accountId],
    );
    final totalTransfersIn = (tInRes.first['s'] as num?)?.toDouble() ?? 0.0;

    // 4. Transfers Out (-)
    final tOutRes = await db.rawQuery(
      "SELECT SUM(amount) as s FROM transactions WHERE account_id = ? AND type = 'transfer'",
      [accountId],
    );
    final totalTransfersOut = (tOutRes.first['s'] as num?)?.toDouble() ?? 0.0;

    // 5. Debt Borrowed (+) - Cash received into account
    final dBorrowedRes = await db.rawQuery(
      "SELECT SUM(amount) as s FROM transactions WHERE account_id = ? AND type = 'debt_borrowed'",
      [accountId],
    );
    final totalBorrowed = (dBorrowedRes.first['s'] as num?)?.toDouble() ?? 0.0;

    // 6. Debt Lent (-) - Cash given out from account
    final dLentRes = await db.rawQuery(
      "SELECT SUM(amount) as s FROM transactions WHERE account_id = ? AND type = 'debt_lent'",
      [accountId],
    );
    final totalLent = (dLentRes.first['s'] as num?)?.toDouble() ?? 0.0;

    // 7. Refund (+)
    final refRes = await db.rawQuery(
      "SELECT SUM(amount) as s FROM transactions WHERE account_id = ? AND type = 'refund'",
      [accountId],
    );
    final totalRefund = (refRes.first['s'] as num?)?.toDouble() ?? 0.0;

    final newBalance = openingBalance + totalIncome - totalExpense + totalTransfersIn - totalTransfersOut + totalBorrowed - totalLent + totalRefund;

    await db.update(
      'accounts',
      {'current_balance': newBalance},
      where: 'id = ?',
      whereArgs: [accountId],
    );
  }
}
