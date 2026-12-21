// lib/repositories/savings_goal_repository.dart
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../core/database/database_helper.dart';
import '../models/savings_goal.dart';
import '../models/transaction.dart';
import 'transaction_repository.dart';

class SavingsGoalRepository {
  final TransactionRepository _txRepo = TransactionRepository();

  Future<List<SavingsGoal>> getAllGoals({bool includeArchived = false}) async {
    final db = await DatabaseHelper.instance.database;
    final where = includeArchived ? null : 'is_archived = 0';
    final result = await db.query('savings_goals', where: where, orderBy: 'target_date ASC');
    return result.map((e) => SavingsGoal.fromMap(e)).toList();
  }

  Future<SavingsGoal?> getGoalById(String id) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('savings_goals', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return SavingsGoal.fromMap(result.first);
    }
    return null;
  }

  Future<void> insertGoal(SavingsGoal goal) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('savings_goals', goal.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateGoal(SavingsGoal goal) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('savings_goals', goal.toMap(), where: 'id = ?', whereArgs: [goal.id]);
  }

  Future<void> deleteGoal(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> addContribution({
    required String goalId,
    required double amount,
    required String accountId,
  }) async {
    final db = await DatabaseHelper.instance.database;

    final goal = await getGoalById(goalId);
    if (goal == null) return;

    final updatedCurrent = goal.currentAmount + amount;

    await db.update(
      'savings_goals',
      {'current_amount': updatedCurrent},
      where: 'id = ?',
      whereArgs: [goalId],
    );

    // Record an expense transaction for the savings contribution
    final tx = TransactionItem(
      id: const Uuid().v4(),
      type: 'expense',
      amount: amount,
      accountId: accountId,
      dateTime: DateTime.now(),
      description: 'Savings Goal: ${goal.title}',
      notes: 'Added savings contribution',
      createdAt: DateTime.now(),
    );
    await _txRepo.insertTransaction(tx);
  }
}
