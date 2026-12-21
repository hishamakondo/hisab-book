// lib/providers/transactions_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction.dart';
import '../repositories/transaction_repository.dart';
import 'accounts_provider.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository();
});

class TransactionFilterState {
  final String? type;
  final String? accountId;
  final String? categoryId;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? searchQuery;
  final bool? isStarred;
  final String sortBy;
  final bool ascending;

  const TransactionFilterState({
    this.type,
    this.accountId,
    this.categoryId,
    this.startDate,
    this.endDate,
    this.searchQuery,
    this.isStarred,
    this.sortBy = 'date_time',
    this.ascending = false,
  });

  TransactionFilterState copyWith({
    String? type,
    String? accountId,
    String? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
    bool? isStarred,
    String? sortBy,
    bool? ascending,
    bool clearType = false,
    bool clearAccount = false,
    bool clearCategory = false,
    bool clearDate = false,
  }) {
    return TransactionFilterState(
      type: clearType ? null : (type ?? this.type),
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      startDate: clearDate ? null : (startDate ?? this.startDate),
      endDate: clearDate ? null : (endDate ?? this.endDate),
      searchQuery: searchQuery ?? this.searchQuery,
      isStarred: isStarred ?? this.isStarred,
      sortBy: sortBy ?? this.sortBy,
      ascending: ascending ?? this.ascending,
    );
  }
}

final transactionFilterProvider = StateProvider<TransactionFilterState>((ref) {
  return const TransactionFilterState();
});

class TransactionsNotifier extends StateNotifier<AsyncValue<List<TransactionItem>>> {
  final TransactionRepository _repository;
  final Ref _ref;

  TransactionsNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    try {
      final filter = _ref.read(transactionFilterProvider);
      final list = await _repository.getTransactions(
        type: filter.type,
        accountId: filter.accountId,
        categoryId: filter.categoryId,
        startDate: filter.startDate,
        endDate: filter.endDate,
        searchQuery: filter.searchQuery,
        isStarred: filter.isStarred,
        sortBy: filter.sortBy,
        ascending: filter.ascending,
      );
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addTransaction(TransactionItem item) async {
    await _repository.insertTransaction(item);
    await loadTransactions();
    _ref.read(accountsProvider.notifier).loadAccounts();
  }

  Future<void> updateTransaction(TransactionItem oldItem, TransactionItem newItem) async {
    await _repository.updateTransaction(oldItem, newItem);
    await loadTransactions();
    _ref.read(accountsProvider.notifier).loadAccounts();
  }

  Future<void> deleteTransaction(TransactionItem item) async {
    await _repository.deleteTransaction(item);
    await loadTransactions();
    _ref.read(accountsProvider.notifier).loadAccounts();
  }

  Future<void> toggleStarred(String id, bool isStarred) async {
    await _repository.toggleStarred(id, isStarred);
    await loadTransactions();
  }
}

final transactionsProvider = StateNotifierProvider<TransactionsNotifier, AsyncValue<List<TransactionItem>>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return TransactionsNotifier(repo, ref);
});

// Month summary provider for Dashboard
final currentMonthSummaryProvider = FutureProvider<Map<String, double>>((ref) async {
  ref.watch(transactionsProvider); // refresh when transactions change
  final repo = ref.watch(transactionRepositoryProvider);
  final now = DateTime.now();
  final startOfMonth = DateTime(now.year, now.month, 1);
  final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

  return await repo.getSummary(startDate: startOfMonth, endDate: endOfMonth);
});

// Recent 5 transactions for Dashboard
final recentTransactionsProvider = FutureProvider<List<TransactionItem>>((ref) async {
  ref.watch(transactionsProvider);
  final repo = ref.watch(transactionRepositoryProvider);
  return await repo.getRecentTransactions(limit: 5);
});
