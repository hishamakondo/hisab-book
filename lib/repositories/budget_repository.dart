// lib/repositories/budget_repository.dart
import 'package:sqflite/sqflite.dart';
import '../core/database/database_helper.dart';
import '../models/budget.dart';

class BudgetProgress {
  final Budget budget;
  final double spent;
  final double remaining;
  final double percentage; // 0.0 to >1.0
  final bool isOverspent;
  final bool isNearLimit; // >= 80% and <= 100%

  const BudgetProgress({
    required this.budget,
    required this.spent,
    required this.remaining,
    required this.percentage,
    required this.isOverspent,
    required this.isNearLimit,
  });
}

class BudgetRepository {
  Future<List<Budget>> getAllBudgets() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('budgets', orderBy: 'start_date DESC');
    return result.map((e) => Budget.fromMap(e)).toList();
  }

  Future<void> insertBudget(Budget budget) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('budgets', budget.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateBudget(Budget budget) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('budgets', budget.toMap(), where: 'id = ?', whereArgs: [budget.id]);
  }

  Future<void> deleteBudget(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<BudgetProgress> getBudgetProgress(Budget budget) async {
    final db = await DatabaseHelper.instance.database;

    final whereClauses = [
      "type = 'expense'",
      'date_time >= ?',
      'date_time <= ?',
    ];
    final whereArgs = <dynamic>[
      budget.startDate.toIso8601String(),
      budget.endDate.toIso8601String(),
    ];

    if (budget.categoryId != null && budget.categoryId!.isNotEmpty) {
      whereClauses.add('category_id = ?');
      whereArgs.add(budget.categoryId);
    }

    final query = '''
      SELECT SUM(amount) as spent
      FROM transactions
      WHERE ${whereClauses.join(' AND ')}
    ''';

    final result = await db.rawQuery(query, whereArgs);
    final spent = (result.first['spent'] as num?)?.toDouble() ?? 0.0;
    final remaining = budget.amount - spent;
    final percentage = budget.amount > 0 ? spent / budget.amount : 0.0;
    final isOverspent = spent > budget.amount;
    final isNearLimit = percentage >= 0.8 && !isOverspent;

    return BudgetProgress(
      budget: budget,
      spent: spent,
      remaining: remaining,
      percentage: percentage,
      isOverspent: isOverspent,
      isNearLimit: isNearLimit,
    );
  }

  Future<List<BudgetProgress>> getAllBudgetsProgress() async {
    final budgets = await getAllBudgets();
    final list = <BudgetProgress>[];
    for (final b in budgets) {
      list.add(await getBudgetProgress(b));
    }
    return list;
  }
}
