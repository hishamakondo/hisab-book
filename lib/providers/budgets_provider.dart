// lib/providers/budgets_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/budget.dart';
import '../repositories/budget_repository.dart';
import 'transactions_provider.dart';

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepository();
});

class BudgetsNotifier extends StateNotifier<AsyncValue<List<BudgetProgress>>> {
  final BudgetRepository _repository;

  BudgetsNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadBudgets();
  }

  Future<void> loadBudgets() async {
    try {
      final list = await _repository.getAllBudgetsProgress();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addBudget(Budget budget) async {
    await _repository.insertBudget(budget);
    await loadBudgets();
  }

  Future<void> updateBudget(Budget budget) async {
    await _repository.updateBudget(budget);
    await loadBudgets();
  }

  Future<void> deleteBudget(String id) async {
    await _repository.deleteBudget(id);
    await loadBudgets();
  }
}

final budgetsProvider = StateNotifierProvider<BudgetsNotifier, AsyncValue<List<BudgetProgress>>>((ref) {
  // Re-fetch budgets when transactions change (since spending changes)
  ref.watch(transactionsProvider);
  final repo = ref.watch(budgetRepositoryProvider);
  return BudgetsNotifier(repo);
});
