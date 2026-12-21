// lib/features/recurring/screens/recurring_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/recurring_transaction.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/categories_provider.dart';
import '../../../providers/recurring_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../repositories/recurring_repository.dart';

class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  void _showAddRecurringDialog(BuildContext context, WidgetRef ref) {
    final descController = TextEditingController();
    final amountController = TextEditingController();
    String type = 'expense';
    String interval = 'monthly';
    DateTime startDate = DateTime.now();

    final accounts = ref.read(accountsProvider).value ?? [];
    final categories = ref.read(categoriesProvider).value ?? [];
    String? accountId = accounts.isNotEmpty ? accounts.first.id : null;
    String? categoryId = categories.isNotEmpty ? categories.first.id : null;

    final settings = ref.read(settingsProvider);
    final lang = settings.languageCode;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final filteredCats = categories.where((c) => c.type == type).toList();
          if (categoryId == null || !filteredCats.any((c) => c.id == categoryId)) {
            categoryId = filteredCats.isNotEmpty ? filteredCats.first.id : null;
          }

          return AlertDialog(
            title: Text(AppStrings.get('addRecurring', lang)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'expense', label: Text(AppStrings.get('expense', lang))),
                      ButtonSegment(value: 'income', label: Text(AppStrings.get('income', lang))),
                    ],
                    selected: {type},
                    onSelectionChanged: (val) => setDialogState(() => type = val.first),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: descController,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('description', lang),
                      hintText: lang == 'bn' ? 'যেমন: বাসা ভাড়া, ওয়াইফাই বিল, বেতন' : 'e.g. House Rent, WiFi, Salary',
                      prefixIcon: const Icon(Icons.edit_note_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: AppStrings.get('amount', lang),
                      prefixIcon: const Icon(Icons.attach_money_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: interval,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('period', lang),
                      prefixIcon: const Icon(Icons.repeat_rounded),
                    ),
                    items: [
                      DropdownMenuItem(value: 'daily', child: Text(AppStrings.get('daily', lang))),
                      DropdownMenuItem(value: 'weekly', child: Text(AppStrings.get('weekly', lang))),
                      DropdownMenuItem(value: 'monthly', child: Text(AppStrings.get('monthly', lang))),
                      DropdownMenuItem(value: 'yearly', child: Text(AppStrings.get('yearly', lang))),
                    ],
                    onChanged: (val) => setDialogState(() => interval = val ?? 'monthly'),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: accountId,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('account', lang),
                      prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                    onChanged: (val) => setDialogState(() => accountId = val),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: categoryId,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('category', lang),
                      prefixIcon: const Icon(Icons.category_outlined),
                    ),
                    items: filteredCats.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                    onChanged: (val) => setDialogState(() => categoryId = val),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(AppStrings.get('cancel', lang)),
              ),
              ElevatedButton(
                onPressed: () async {
                  final desc = descController.text.trim();
                  final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
                  if (desc.isEmpty || amount <= 0 || accountId == null) return;

                  final nextDue = RecurringRepository.calculateNextDueDate(startDate, interval);

                  final item = RecurringTransaction(
                    id: const Uuid().v4(),
                    type: type,
                    amount: amount,
                    categoryId: categoryId,
                    accountId: accountId!,
                    interval: interval,
                    startDate: startDate,
                    nextDueDate: nextDue,
                    description: desc,
                    createdAt: DateTime.now(),
                  );

                  await ref.read(recurringProvider.notifier).addRecurring(item);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(AppStrings.get('save', lang)),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final symbol = settings.currencySymbol;
    final isPrivacy = settings.isPrivacyHidden;

    final recurringAsync = ref.watch(recurringProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('recurring', lang)),
      ),
      body: recurringAsync.when(
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.repeat_rounded, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    lang == 'bn' ? 'কোনো নিয়মিত লেনদেন নেই' : 'No recurring transactions set',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showAddRecurringDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: Text(AppStrings.get('addRecurring', lang)),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final item = list[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: item.type == 'income'
                              ? AppColors.income.withOpacity(0.12)
                              : AppColors.expense.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          item.type == 'income' ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                          color: item.type == 'income' ? AppColors.income : AppColors.expense,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.description,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.interval.toUpperCase()} • ${AppStrings.get('nextDue', lang)}: ${DateFormat('dd MMM').format(item.nextDueDate)}',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(
                              item.amount,
                              symbol: symbol,
                              isPrivacyEnabled: isPrivacy,
                              languageCode: lang,
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: item.type == 'income' ? AppColors.income : AppColors.expense,
                            ),
                          ),
                          Switch(
                            value: item.isActive,
                            onChanged: (val) {
                              ref.read(recurringProvider.notifier).toggleActive(item.id, val);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddRecurringDialog(context, ref),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }
}
