// lib/repositories/recurring_repository.dart
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../core/database/database_helper.dart';
import '../models/recurring_transaction.dart';
import '../models/transaction.dart';
import 'transaction_repository.dart';

class RecurringRepository {
  final TransactionRepository _txRepo = TransactionRepository();

  Future<List<RecurringTransaction>> getAllRecurring() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('recurring_transactions', orderBy: 'next_due_date ASC');
    return result.map((e) => RecurringTransaction.fromMap(e)).toList();
  }

  Future<void> insertRecurring(RecurringTransaction item) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('recurring_transactions', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateRecurring(RecurringTransaction item) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('recurring_transactions', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> toggleActive(String id, bool isActive) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'recurring_transactions',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteRecurring(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('recurring_transactions', where: 'id = ?', whereArgs: [id]);
  }

  static DateTime calculateNextDueDate(DateTime fromDate, String interval) {
    switch (interval.toLowerCase()) {
      case 'daily':
        return fromDate.add(const Duration(days: 1));
      case 'weekly':
        return fromDate.add(const Duration(days: 7));
      case 'monthly':
        final nextMonth = fromDate.month == 12 ? 1 : fromDate.month + 1;
        final nextYear = fromDate.month == 12 ? fromDate.year + 1 : fromDate.year;
        final daysInNextMonth = DateTime(nextYear, nextMonth + 1, 0).day;
        final day = fromDate.day > daysInNextMonth ? daysInNextMonth : fromDate.day;
        return DateTime(nextYear, nextMonth, day, fromDate.hour, fromDate.minute);
      case 'yearly':
        return DateTime(fromDate.year + 1, fromDate.month, fromDate.day, fromDate.hour, fromDate.minute);
      default:
        return fromDate.add(const Duration(days: 30));
    }
  }

  // Scan and automatically execute due recurring transactions
  Future<int> processDueTransactions() async {
    final db = await DatabaseHelper.instance.database;
    final now = DateTime.now();

    final result = await db.query(
      'recurring_transactions',
      where: 'is_active = 1 AND next_due_date <= ?',
      whereArgs: [now.toIso8601String()],
    );

    int count = 0;
    for (final row in result) {
      final recurring = RecurringTransaction.fromMap(row);

      // Create transaction
      final tx = TransactionItem(
        id: const Uuid().v4(),
        type: recurring.type,
        amount: recurring.amount,
        categoryId: recurring.categoryId,
        accountId: recurring.accountId,
        dateTime: recurring.nextDueDate,
        description: '(Auto) ${recurring.description}',
        notes: 'Recurring interval: ${recurring.interval}',
        createdAt: DateTime.now(),
      );
      await _txRepo.insertTransaction(tx);

      // Update next due date
      final nextDate = calculateNextDueDate(recurring.nextDueDate, recurring.interval);
      await db.update(
        'recurring_transactions',
        {'next_due_date': nextDate.toIso8601String()},
        where: 'id = ?',
        whereArgs: [recurring.id],
      );

      count++;
    }

    return count;
  }
}
