// lib/repositories/debt_repository.dart
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../core/database/database_helper.dart';
import '../models/debt.dart';
import '../models/transaction.dart';
import 'transaction_repository.dart';

class DebtRepository {
  final TransactionRepository _txRepo = TransactionRepository();

  Future<List<Debt>> getDebts({String? type}) async {
    final db = await DatabaseHelper.instance.database;
    final where = type != null ? 'type = ?' : null;
    final whereArgs = type != null ? [type] : null;

    final result = await db.query(
      'debts',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'status ASC, date DESC',
    );
    return result.map((e) => Debt.fromMap(e)).toList();
  }

  Future<Debt?> getDebtById(String id) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('debts', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return Debt.fromMap(result.first);
    }
    return null;
  }

  Future<void> insertDebt(Debt debt) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('debts', debt.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);

    // If an account is linked, record the initial balance impact transaction
    if (debt.accountId != null && debt.accountId!.isNotEmpty) {
      final txType = debt.type == 'borrowed' ? 'debt_borrowed' : 'debt_lent';
      final desc = debt.type == 'borrowed'
          ? 'Borrowed from ${debt.personName}'
          : 'Lent to ${debt.personName}';

      final tx = TransactionItem(
        id: const Uuid().v4(),
        type: txType,
        amount: debt.amount,
        accountId: debt.accountId!,
        dateTime: debt.date,
        description: desc,
        notes: debt.notes,
        createdAt: DateTime.now(),
      );
      await _txRepo.insertTransaction(tx);
    }
  }

  Future<void> addRepayment(DebtPayment payment) async {
    final db = await DatabaseHelper.instance.database;

    final debt = await getDebtById(payment.debtId);
    if (debt == null) return;

    final newRemaining = (debt.remainingAmount - payment.amount).clamp(0.0, double.infinity);
    final newStatus = newRemaining <= 0 ? 'paid' : 'partially_paid';

    await db.transaction((txn) async {
      await txn.insert('debt_payments', payment.toMap());
      await txn.update(
        'debts',
        {
          'remaining_amount': newRemaining,
          'status': newStatus,
        },
        where: 'id = ?',
        whereArgs: [debt.id],
      );
    });

    // Record repayment transaction in account
    // If I had borrowed, repaying is an outflow (expense/repayment)
    // If I had lent, receiving repayment is an inflow (income/repayment)
    final txType = debt.type == 'borrowed' ? 'expense' : 'income';
    final desc = debt.type == 'borrowed'
        ? 'Debt repayment to ${debt.personName}'
        : 'Received debt repayment from ${debt.personName}';

    final tx = TransactionItem(
      id: const Uuid().v4(),
      type: txType,
      amount: payment.amount,
      accountId: payment.accountId,
      dateTime: payment.date,
      description: desc,
      notes: payment.notes,
      createdAt: DateTime.now(),
    );
    await _txRepo.insertTransaction(tx);
  }

  Future<List<DebtPayment>> getPayments(String debtId) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'debt_payments',
      where: 'debt_id = ?',
      whereArgs: [debtId],
      orderBy: 'date DESC',
    );
    return result.map((e) => DebtPayment.fromMap(e)).toList();
  }

  Future<void> deleteDebt(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('debts', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, double>> getDebtSummary() async {
    final db = await DatabaseHelper.instance.database;

    final lentRes = await db.rawQuery(
      "SELECT SUM(remaining_amount) as s FROM debts WHERE type = 'lent' AND status != 'paid'",
    );
    final totalLent = (lentRes.first['s'] as num?)?.toDouble() ?? 0.0;

    final borrowedRes = await db.rawQuery(
      "SELECT SUM(remaining_amount) as s FROM debts WHERE type = 'borrowed' AND status != 'paid'",
    );
    final totalBorrowed = (borrowedRes.first['s'] as num?)?.toDouble() ?? 0.0;

    return {
      'totalLent': totalLent,
      'totalBorrowed': totalBorrowed,
    };
  }
}
