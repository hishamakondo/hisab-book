// lib/features/budgets/screens/budgets_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../providers/budgets_provider.dart';
import '../../../providers/settings_provider.dart';
import 'add_edit_budget_dialog.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final symbol = settings.currencySymbol;
    final isPrivacy = settings.isPrivacyHidden;

    final budgetsAsync = ref.watch(budgetsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('navBudgets', lang)),
      ),
      body: budgetsAsync.when(
        data: (budgets) {
          if (budgets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pie_chart_outline_rounded, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.get('noBudgets', lang),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => const AddEditBudgetDialog(),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: Text(AppStrings.get('addBudget', lang)),
                  ),
                ],
              ),
            );
          }

          final totalAllocated = budgets.fold<double>(0.0, (s, b) => s + b.budget.amount);
          final totalSpent = budgets.fold<double>(0.0, (s, b) => s + b.spent);
          final overallPercentage = totalAllocated > 0 ? (totalSpent / totalAllocated).clamp(0.0, 1.0) : 0.0;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Overall Budget Summary Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lang == 'bn' ? 'চলতি বাজেটের সার্বিক অবস্থা' : 'Overall Budget Status',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${(overallPercentage * 100).toStringAsFixed(0)}% ${AppStrings.get('spent', lang)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          '${CurrencyFormatter.format(totalSpent, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)} / ${CurrencyFormatter.format(totalAllocated, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: overallPercentage,
                        minHeight: 10,
                        backgroundColor: Colors.grey.shade200,
                        color: overallPercentage > 0.9 ? AppColors.error : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Text(
                AppStrings.get('budgets', lang),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // Individual Budget Cards
              ...budgets.map((b) {
                Color statusColor = AppColors.income;
                String statusText = AppStrings.get('safe', lang);

                if (b.isOverspent) {
                  statusColor = AppColors.error;
                  statusText = AppStrings.get('exceeded', lang);
                } else if (b.isNearLimit) {
                  statusColor = AppColors.warning;
                  statusText = AppStrings.get('warning', lang);
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                b.budget.name,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                statusText,
                                style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (val) {
                                if (val == 'edit') {
                                  showDialog(
                                    context: context,
                                    builder: (_) => AddEditBudgetDialog(budgetToEdit: b.budget),
                                  );
                                } else if (val == 'delete') {
                                  ref.read(budgetsProvider.notifier).deleteBudget(b.budget.id);
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(value: 'edit', child: Text(AppStrings.get('edit', lang))),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(AppStrings.get('delete', lang), style: const TextStyle(color: AppColors.error)),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${AppStrings.get('spent', lang)}: ${CurrencyFormatter.format(b.spent, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)}',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                            ),
                            Text(
                              '${AppStrings.get('budgetAmount', lang)}: ${CurrencyFormatter.format(b.budget.amount, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)}',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: b.percentage.clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: Colors.grey.shade200,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          b.isOverspent
                              ? '${AppStrings.get('overspent', lang)} ${CurrencyFormatter.format(b.spent - b.budget.amount, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)}'
                              : '${AppStrings.get('remaining', lang)}: ${CurrencyFormatter.format(b.remaining, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: b.isOverspent ? AppColors.error : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const AddEditBudgetDialog(),
          );
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }
}
