// lib/providers/recurring_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/recurring_transaction.dart';
import '../repositories/recurring_repository.dart';
import 'accounts_provider.dart';
import 'transactions_provider.dart';

final recurringRepositoryProvider = Provider<RecurringRepository>((ref) {
  return RecurringRepository();
});

class RecurringNotifier extends StateNotifier<AsyncValue<List<RecurringTransaction>>> {
  final RecurringRepository _repository;
  final Ref _ref;

  RecurringNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    loadRecurring();
  }

  Future<void> loadRecurring() async {
    try {
      final list = await _repository.getAllRecurring();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addRecurring(RecurringTransaction item) async {
    await _repository.insertRecurring(item);
    await loadRecurring();
  }

  Future<void> updateRecurring(RecurringTransaction item) async {
    await _repository.updateRecurring(item);
    await loadRecurring();
  }

  Future<void> toggleActive(String id, bool isActive) async {
    await _repository.toggleActive(id, isActive);
    await loadRecurring();
  }

  Future<void> deleteRecurring(String id) async {
    await _repository.deleteRecurring(id);
    await loadRecurring();
  }

  Future<int> processDueTransactions() async {
    final count = await _repository.processDueTransactions();
    if (count > 0) {
      await loadRecurring();
      _ref.read(accountsProvider.notifier).loadAccounts();
      _ref.read(transactionsProvider.notifier).loadTransactions();
    }
    return count;
  }
}

final recurringProvider = StateNotifierProvider<RecurringNotifier, AsyncValue<List<RecurringTransaction>>>((ref) {
  final repo = ref.watch(recurringRepositoryProvider);
  return RecurringNotifier(repo, ref);
});
