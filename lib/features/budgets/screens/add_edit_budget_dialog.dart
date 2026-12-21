// lib/features/budgets/screens/add_edit_budget_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../models/budget.dart';
import '../../../providers/budgets_provider.dart';
import '../../../providers/categories_provider.dart';
import '../../../providers/settings_provider.dart';

class AddEditBudgetDialog extends ConsumerStatefulWidget {
  final Budget? budgetToEdit;

  const AddEditBudgetDialog({super.key, this.budgetToEdit});

  @override
  ConsumerState<AddEditBudgetDialog> createState() => _AddEditBudgetDialogState();
}

class _AddEditBudgetDialogState extends ConsumerState<AddEditBudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  String? _selectedCategoryId;
  String _period = 'monthly';
  late DateTime _startDate;
  late DateTime _endDate;

  @override
  void initState() {
    super.initState();
    final b = widget.budgetToEdit;
    if (b != null) {
      _nameController.text = b.name;
      _amountController.text = b.amount.toStringAsFixed(2);
      _selectedCategoryId = b.categoryId;
      _period = b.period;
      _startDate = b.startDate;
      _endDate = b.endDate;
    } else {
      final now = DateTime.now();
      _startDate = DateTime(now.year, now.month, 1);
      _endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _saveBudget() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    if (amount <= 0) return;

    final budget = Budget(
      id: widget.budgetToEdit?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      categoryId: _selectedCategoryId,
      amount: amount,
      period: _period,
      startDate: _startDate,
      endDate: _endDate,
      createdAt: widget.budgetToEdit?.createdAt ?? DateTime.now(),
    );

    if (widget.budgetToEdit != null) {
      await ref.read(budgetsProvider.notifier).updateBudget(budget);
    } else {
      await ref.read(budgetsProvider.notifier).addBudget(budget);
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final categories = ref.watch(expenseCategoriesProvider);

    return AlertDialog(
      title: Text(
        widget.budgetToEdit != null ? AppStrings.get('edit', lang) : AppStrings.get('addBudget', lang),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: AppStrings.get('budgetName', lang),
                  prefixIcon: const Icon(Icons.edit_note_rounded),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Enter budget name' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: AppStrings.get('budgetAmount', lang),
                  prefixIcon: const Icon(Icons.attach_money_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Enter amount';
                  final p = double.tryParse(val.trim());
                  if (p == null || p <= 0) return 'Enter valid amount > 0';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                value: _selectedCategoryId,
                decoration: InputDecoration(
                  labelText: AppStrings.get('category', lang),
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(lang == 'bn' ? 'সামগ্রিক বাজেট (সব ক্যাটাগরি)' : 'Overall Budget (All)'),
                  ),
                  ...categories.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name))),
                ],
                onChanged: (val) => setState(() => _selectedCategoryId = val),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _period,
                decoration: InputDecoration(
                  labelText: AppStrings.get('period', lang),
                  prefixIcon: const Icon(Icons.timer_outlined),
                ),
                items: [
                  DropdownMenuItem(value: 'monthly', child: Text(AppStrings.get('monthly', lang))),
                  DropdownMenuItem(value: 'weekly', child: Text(AppStrings.get('weekly', lang))),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _period = val;
                      final now = DateTime.now();
                      if (val == 'weekly') {
                        _startDate = now.subtract(Duration(days: now.weekday - 1));
                        _endDate = _startDate.add(const Duration(days: 6, hours: 23, minutes: 59));
                      } else {
                        _startDate = DateTime(now.year, now.month, 1);
                        _endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
                      }
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppStrings.get('cancel', lang)),
        ),
        ElevatedButton(
          onPressed: _saveBudget,
          child: Text(AppStrings.get('save', lang)),
        ),
      ],
    );
  }
}
