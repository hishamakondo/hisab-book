// lib/providers/savings_goals_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/savings_goal.dart';
import '../repositories/savings_goal_repository.dart';
import 'accounts_provider.dart';
import 'transactions_provider.dart';

final savingsGoalRepositoryProvider = Provider<SavingsGoalRepository>((ref) {
  return SavingsGoalRepository();
});

class SavingsGoalsNotifier extends StateNotifier<AsyncValue<List<SavingsGoal>>> {
  final SavingsGoalRepository _repository;
  final Ref _ref;

  SavingsGoalsNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    loadGoals();
  }

  Future<void> loadGoals() async {
    try {
      final list = await _repository.getAllGoals();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addGoal(SavingsGoal goal) async {
    await _repository.insertGoal(goal);
    await loadGoals();
  }

  Future<void> updateGoal(SavingsGoal goal) async {
    await _repository.updateGoal(goal);
    await loadGoals();
  }

  Future<void> addContribution({
    required String goalId,
    required double amount,
    required String accountId,
  }) async {
    await _repository.addContribution(goalId: goalId, amount: amount, accountId: accountId);
    await loadGoals();
    _ref.read(accountsProvider.notifier).loadAccounts();
    _ref.read(transactionsProvider.notifier).loadTransactions();
  }

  Future<void> deleteGoal(String id) async {
    await _repository.deleteGoal(id);
    await loadGoals();
  }
}

final savingsGoalsProvider = StateNotifierProvider<SavingsGoalsNotifier, AsyncValue<List<SavingsGoal>>>((ref) {
  final repo = ref.watch(savingsGoalRepositoryProvider);
  return SavingsGoalsNotifier(repo, ref);
});
