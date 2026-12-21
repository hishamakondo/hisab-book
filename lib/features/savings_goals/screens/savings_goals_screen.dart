// lib/features/savings_goals/screens/savings_goals_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/savings_goal.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/savings_goals_provider.dart';
import '../../../providers/settings_provider.dart';

class SavingsGoalsScreen extends ConsumerWidget {
  const SavingsGoalsScreen({super.key});

  void _showAddGoalDialog(BuildContext context, WidgetRef ref, {SavingsGoal? goalToEdit}) {
    final titleController = TextEditingController(text: goalToEdit?.title ?? '');
    final targetController = TextEditingController(
      text: goalToEdit != null ? goalToEdit.targetAmount.toStringAsFixed(0) : '',
    );
    DateTime targetDate = goalToEdit?.targetDate ?? DateTime.now().add(const Duration(days: 90));

    final settings = ref.read(settingsProvider);
    final lang = settings.languageCode;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(
              goalToEdit != null ? AppStrings.get('edit', lang) : AppStrings.get('addGoal', lang),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('goalTitle', lang),
                      hintText: lang == 'bn' ? 'যেমন: জরুরি তহবিল, নতুন ফোন' : 'e.g. Emergency Fund, New Phone',
                      prefixIcon: const Icon(Icons.flag_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: targetController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: AppStrings.get('targetAmount', lang),
                      prefixIcon: const Icon(Icons.attach_money_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: targetDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (picked != null) setDialogState(() => targetDate = picked);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: AppStrings.get('targetDate', lang),
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(DateFormat('dd MMM, yyyy').format(targetDate)),
                    ),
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
                  final title = titleController.text.trim();
                  final target = double.tryParse(targetController.text.trim()) ?? 0.0;
                  if (title.isEmpty || target <= 0) return;

                  final goal = SavingsGoal(
                    id: goalToEdit?.id ?? const Uuid().v4(),
                    title: title,
                    targetAmount: target,
                    currentAmount: goalToEdit?.currentAmount ?? 0.0,
                    targetDate: targetDate,
                    colorHex: '0xFF2563EB',
                    iconName: 'savings',
                    createdAt: goalToEdit?.createdAt ?? DateTime.now(),
                  );

                  if (goalToEdit != null) {
                    await ref.read(savingsGoalsProvider.notifier).updateGoal(goal);
                  } else {
                    await ref.read(savingsGoalsProvider.notifier).addGoal(goal);
                  }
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

  void _showAddContributionDialog(BuildContext context, WidgetRef ref, SavingsGoal goal) {
    final amountController = TextEditingController();
    final accounts = ref.read(accountsProvider).value ?? [];
    String? selectedAccountId = accounts.isNotEmpty ? accounts.first.id : null;

    final settings = ref.read(settingsProvider);
    final lang = settings.languageCode;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(AppStrings.get('addContribution', lang)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    goal.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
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
                    value: selectedAccountId,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('fromAccount', lang),
                      prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: accounts.map((a) {
                      return DropdownMenuItem(value: a.id, child: Text(a.name));
                    }).toList(),
                    onChanged: (val) => setDialogState(() => selectedAccountId = val),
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
                  final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
                  if (amount <= 0 || selectedAccountId == null) return;

                  await ref.read(savingsGoalsProvider.notifier).addContribution(
                        goalId: goal.id,
                        amount: amount,
                        accountId: selectedAccountId!,
                      );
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

    final goalsAsync = ref.watch(savingsGoalsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('savings', lang)),
      ),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.savings_outlined, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    lang == 'bn' ? 'কোনো সঞ্চয় লক্ষ্য নেই' : 'No savings goals set',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showAddGoalDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: Text(AppStrings.get('addGoal', lang)),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              final progress = goal.progressPercentage;
              final daysLeft = goal.targetDate.difference(DateTime.now()).inDays;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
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
                              goal.title,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (val) {
                              if (val == 'edit') {
                                _showAddGoalDialog(context, ref, goalToEdit: goal);
                              } else if (val == 'delete') {
                                ref.read(savingsGoalsProvider.notifier).deleteGoal(goal.id);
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
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${(progress * 100).toStringAsFixed(0)}% ${lang == 'bn' ? 'অর্জিত' : 'saved'}',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                          Text(
                            '${CurrencyFormatter.format(goal.currentAmount, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)} / ${CurrencyFormatter.format(goal.targetAmount, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)}',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                          color: progress >= 1.0 ? AppColors.income : AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            daysLeft > 0
                                ? '$daysLeft ${AppStrings.get('daysLeft', lang)}'
                                : (lang == 'bn' ? 'মেয়াদ পূর্ণ' : 'Target date passed'),
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _showAddContributionDialog(context, ref, goal),
                            icon: const Icon(Icons.add, size: 16),
                            label: Text(AppStrings.get('addContribution', lang), style: const TextStyle(fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            ),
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
        onPressed: () => _showAddGoalDialog(context, ref),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }
}
