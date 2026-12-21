// lib/features/debt/screens/debt_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/debt.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/debts_provider.dart';
import '../../../providers/settings_provider.dart';

class DebtScreen extends ConsumerStatefulWidget {
  const DebtScreen({super.key});

  @override
  ConsumerState<DebtScreen> createState() => _DebtScreenState();
}

class _DebtScreenState extends ConsumerState<DebtScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddDebtDialog({String defaultType = 'lent'}) {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    String type = defaultType;
    DateTime date = DateTime.now();
    DateTime? dueDate = DateTime.now().add(const Duration(days: 30));

    final accounts = ref.read(accountsProvider).value ?? [];
    String? accountId = accounts.isNotEmpty ? accounts.first.id : null;

    final settings = ref.read(settingsProvider);
    final lang = settings.languageCode;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(lang == 'bn' ? 'নতুন ধার/দেনা এন্ট্রি' : 'New Debt Record'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'lent', label: Text(AppStrings.get('moneyLent', lang))),
                      ButtonSegment(value: 'borrowed', label: Text(AppStrings.get('moneyBorrowed', lang))),
                    ],
                    selected: {type},
                    onSelectionChanged: (val) => setDialogState(() => type = val.first),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('personName', lang),
                      prefixIcon: const Icon(Icons.person_outline),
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
                    value: accountId,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('account', lang),
                      prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                    onChanged: (val) => setDialogState(() => accountId = val),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: dueDate ?? DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (picked != null) setDialogState(() => dueDate = picked);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: AppStrings.get('dueDate', lang),
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(dueDate != null ? DateFormat('dd MMM, yyyy').format(dueDate!) : 'None'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: notesController,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('notes', lang),
                      prefixIcon: const Icon(Icons.note_outlined),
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
                  final name = nameController.text.trim();
                  final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
                  if (name.isEmpty || amount <= 0) return;

                  final debt = Debt(
                    id: const Uuid().v4(),
                    type: type,
                    personName: name,
                    amount: amount,
                    remainingAmount: amount,
                    date: date,
                    dueDate: dueDate,
                    status: 'unpaid',
                    accountId: accountId,
                    notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                    createdAt: DateTime.now(),
                  );

                  await ref.read(debtsProvider.notifier).addDebt(debt);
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

  void _showRepayDialog(Debt debt) {
    final amountController = TextEditingController(text: debt.remainingAmount.toStringAsFixed(0));
    final accounts = ref.read(accountsProvider).value ?? [];
    String? accountId = accounts.isNotEmpty ? accounts.first.id : null;

    final settings = ref.read(settingsProvider);
    final lang = settings.languageCode;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(AppStrings.get('addRepayment', lang)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${debt.personName} (${debt.type == 'lent' ? AppStrings.get('moneyLent', lang) : AppStrings.get('moneyBorrowed', lang)})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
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
                    value: accountId,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('account', lang),
                      prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                    onChanged: (val) => setDialogState(() => accountId = val),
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
                  if (amount <= 0 || accountId == null) return;

                  final payment = DebtPayment(
                    id: const Uuid().v4(),
                    debtId: debt.id,
                    amount: amount,
                    date: DateTime.now(),
                    accountId: accountId!,
                    createdAt: DateTime.now(),
                  );

                  await ref.read(debtsProvider.notifier).addRepayment(payment);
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
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final symbol = settings.currencySymbol;
    final isPrivacy = settings.isPrivacyHidden;

    final debtsAsync = ref.watch(debtsProvider);
    final summaryAsync = ref.watch(debtSummaryProvider);

    final totalLent = summaryAsync.value?['totalLent'] ?? 0.0;
    final totalBorrowed = summaryAsync.value?['totalBorrowed'] ?? 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('debtManager', lang)),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: AppStrings.get('moneyLent', lang)),
            Tab(text: AppStrings.get('moneyBorrowed', lang)),
          ],
        ),
      ),
      body: Column(
        children: [
          // Summary Banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.get('totalLent', lang), style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                      const SizedBox(height: 4),
                      Text(
                        CurrencyFormatter.format(totalLent, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.debtLent),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 40, color: Colors.grey.withOpacity(0.2)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.get('totalBorrowed', lang), style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                      const SizedBox(height: 4),
                      Text(
                        CurrencyFormatter.format(totalBorrowed, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.debtBorrowed),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tab Content
          Expanded(
            child: debtsAsync.when(
              data: (debts) {
                return TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDebtList(debts.where((d) => d.type == 'lent').toList(), lang, symbol, isPrivacy),
                    _buildDebtList(debts.where((d) => d.type == 'borrowed').toList(), lang, symbol, isPrivacy),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDebtDialog(defaultType: _tabController.index == 0 ? 'lent' : 'borrowed'),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }

  Widget _buildDebtList(List<Debt> list, String lang, String symbol, bool isPrivacy) {
    if (list.isEmpty) {
      return Center(
        child: Text(
          lang == 'bn' ? 'কোনো রেকর্ড নেই' : 'No records found',
          style: TextStyle(color: Colors.grey.shade500),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final debt = list[index];
        final isPaid = debt.status == 'paid';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      debt.personName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: isPaid ? AppColors.income.withOpacity(0.12) : AppColors.warning.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isPaid ? AppStrings.get('paid', lang) : AppStrings.get('unpaid', lang),
                        style: TextStyle(
                          color: isPaid ? AppColors.income : AppColors.warning,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${lang == 'bn' ? 'বাকি' : 'Remaining'}: ${CurrencyFormatter.format(debt.remainingAmount, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    Text(
                      '${lang == 'bn' ? 'মোট' : 'Total'}: ${CurrencyFormatter.format(debt.amount, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)}',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
                if (debt.dueDate != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${AppStrings.get('dueDate', lang)}: ${DateFormatter.formatShort(debt.dueDate!, languageCode: lang)}',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!isPaid)
                      ElevatedButton.icon(
                        onPressed: () => _showRepayDialog(debt),
                        icon: const Icon(Icons.payments_outlined, size: 16),
                        label: Text(AppStrings.get('addRepayment', lang), style: const TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        ),
                      ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.error),
                      onPressed: () {
                        ref.read(debtsProvider.notifier).deleteDebt(debt.id);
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
  }
}
