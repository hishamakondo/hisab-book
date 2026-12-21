// lib/providers/debts_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/debt.dart';
import '../repositories/debt_repository.dart';
import 'accounts_provider.dart';
import 'transactions_provider.dart';

final debtRepositoryProvider = Provider<DebtRepository>((ref) {
  return DebtRepository();
});

class DebtsNotifier extends StateNotifier<AsyncValue<List<Debt>>> {
  final DebtRepository _repository;
  final Ref _ref;

  DebtsNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    loadDebts();
  }

  Future<void> loadDebts({String? type}) async {
    try {
      final list = await _repository.getDebts(type: type);
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addDebt(Debt debt) async {
    await _repository.insertDebt(debt);
    await loadDebts();
    _ref.read(accountsProvider.notifier).loadAccounts();
    _ref.read(transactionsProvider.notifier).loadTransactions();
  }

  Future<void> addRepayment(DebtPayment payment) async {
    await _repository.addRepayment(payment);
    await loadDebts();
    _ref.read(accountsProvider.notifier).loadAccounts();
    _ref.read(transactionsProvider.notifier).loadTransactions();
  }

  Future<void> deleteDebt(String id) async {
    await _repository.deleteDebt(id);
    await loadDebts();
  }
}

final debtsProvider = StateNotifierProvider<DebtsNotifier, AsyncValue<List<Debt>>>((ref) {
  final repo = ref.watch(debtRepositoryProvider);
  return DebtsNotifier(repo, ref);
});

final debtSummaryProvider = FutureProvider<Map<String, double>>((ref) async {
  ref.watch(debtsProvider);
  final repo = ref.watch(debtRepositoryProvider);
  return await repo.getDebtSummary();
});
