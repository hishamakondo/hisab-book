// lib/providers/accounts_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/account.dart';
import '../repositories/account_repository.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepository();
});

class AccountsNotifier extends StateNotifier<AsyncValue<List<Account>>> {
  final AccountRepository _repository;

  AccountsNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadAccounts();
  }

  Future<void> loadAccounts() async {
    try {
      final accounts = await _repository.getAllAccounts();
      state = AsyncValue.data(accounts);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addAccount(Account account) async {
    await _repository.insertAccount(account);
    await loadAccounts();
  }

  Future<void> updateAccount(Account account) async {
    await _repository.updateAccount(account);
    await loadAccounts();
  }

  Future<bool> deleteAccount(String id) async {
    final success = await _repository.deleteAccount(id);
    if (success) {
      await loadAccounts();
    }
    return success;
  }
}

final accountsProvider = StateNotifierProvider<AccountsNotifier, AsyncValue<List<Account>>>((ref) {
  final repo = ref.watch(accountRepositoryProvider);
  return AccountsNotifier(repo);
});

final totalNetWorthProvider = FutureProvider<double>((ref) async {
  // Watch accounts so net worth refreshes when accounts change
  ref.watch(accountsProvider);
  final repo = ref.watch(accountRepositoryProvider);
  return await repo.getTotalNetWorth();
});
