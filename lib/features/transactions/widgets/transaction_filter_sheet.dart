// lib/features/transactions/widgets/transaction_filter_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/categories_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/transactions_provider.dart';

class TransactionFilterSheet extends ConsumerStatefulWidget {
  const TransactionFilterSheet({super.key});

  @override
  ConsumerState<TransactionFilterSheet> createState() => _TransactionFilterSheetState();
}

class _TransactionFilterSheetState extends ConsumerState<TransactionFilterSheet> {
  String? _selectedType;
  String? _selectedAccountId;
  String? _selectedCategoryId;
  String _sortBy = 'date_time';
  bool _ascending = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(transactionFilterProvider);
    _selectedType = current.type;
    _selectedAccountId = current.accountId;
    _selectedCategoryId = current.categoryId;
    _sortBy = current.sortBy;
    _ascending = current.ascending;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final accounts = ref.watch(accountsProvider).value ?? [];
    final categories = ref.watch(categoriesProvider).value ?? [];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: ListView(
        shrinkWrap: true,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.get('filter', lang),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  ref.read(transactionFilterProvider.notifier).state = const TransactionFilterState();
                  ref.read(transactionsProvider.notifier).loadTransactions();
                  Navigator.pop(context);
                },
                child: Text(lang == 'bn' ? 'রিসেট' : 'Reset'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Transaction Type
          Text(
            lang == 'bn' ? 'লেনদেনের ধরণ' : 'Transaction Type',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _buildTypeChip(null, lang == 'bn' ? 'সকল' : 'All'),
              _buildTypeChip('expense', AppStrings.get('expense', lang)),
              _buildTypeChip('income', AppStrings.get('income', lang)),
              _buildTypeChip('transfer', AppStrings.get('transferType', lang)),
              _buildTypeChip('refund', AppStrings.get('refund', lang)),
            ],
          ),
          const SizedBox(height: 20),

          // Account Filter
          DropdownButtonFormField<String?>(
            value: _selectedAccountId,
            decoration: InputDecoration(
              labelText: AppStrings.get('account', lang),
              prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
            ),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(lang == 'bn' ? 'সকল একাউন্ট' : 'All Accounts'),
              ),
              ...accounts.map((a) => DropdownMenuItem<String?>(value: a.id, child: Text(a.name))),
            ],
            onChanged: (val) => setState(() => _selectedAccountId = val),
          ),
          const SizedBox(height: 16),

          // Category Filter
          DropdownButtonFormField<String?>(
            value: _selectedCategoryId,
            decoration: InputDecoration(
              labelText: AppStrings.get('category', lang),
              prefixIcon: const Icon(Icons.category_outlined),
            ),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(lang == 'bn' ? 'সকল ক্যাটাগরি' : 'All Categories'),
              ),
              ...categories.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name))),
            ],
            onChanged: (val) => setState(() => _selectedCategoryId = val),
          ),
          const SizedBox(height: 20),

          // Sort By
          Text(
            AppStrings.get('sort', lang),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'date_time', label: Text(AppStrings.get('date', lang))),
                    ButtonSegment(value: 'amount', label: Text(AppStrings.get('amount', lang))),
                  ],
                  selected: {_sortBy},
                  onSelectionChanged: (val) => setState(() => _sortBy = val.first),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                icon: Icon(_ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded),
                onPressed: () => setState(() => _ascending = !_ascending),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Apply Button
          ElevatedButton(
            onPressed: () {
              ref.read(transactionFilterProvider.notifier).state = ref.read(transactionFilterProvider).copyWith(
                    type: _selectedType,
                    accountId: _selectedAccountId,
                    categoryId: _selectedCategoryId,
                    sortBy: _sortBy,
                    ascending: _ascending,
                    clearType: _selectedType == null,
                    clearAccount: _selectedAccountId == null,
                    clearCategory: _selectedCategoryId == null,
                  );
              ref.read(transactionsProvider.notifier).loadTransactions();
              Navigator.pop(context);
            },
            child: Text(AppStrings.get('save', lang)),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(String? type, String label) {
    final isSelected = _selectedType == type;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) => setState(() => _selectedType = val ? type : null),
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : null,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
    );
  }
}
