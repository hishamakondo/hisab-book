// lib/features/accounts/screens/add_edit_account_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../models/account.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/settings_provider.dart';

class AddEditAccountDialog extends ConsumerStatefulWidget {
  final Account? accountToEdit;

  const AddEditAccountDialog({super.key, this.accountToEdit});

  @override
  ConsumerState<AddEditAccountDialog> createState() => _AddEditAccountDialogState();
}

class _AddEditAccountDialogState extends ConsumerState<AddEditAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _balanceController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  String _type = 'cash';
  String _colorHex = '0xFF2563EB';
  String _iconName = 'account_balance_wallet';

  final List<Map<String, String>> _types = [
    {'key': 'cash', 'label': 'Cash / নগদ'},
    {'key': 'bank', 'label': 'Bank / ব্যাংক'},
    {'key': 'bkash', 'label': 'bKash / বিকাশ'},
    {'key': 'nagad', 'label': 'Nagad / নগদ'},
    {'key': 'rocket', 'label': 'Rocket / রকেট'},
    {'key': 'savings', 'label': 'Savings / সঞ্চয়ী'},
    {'key': 'credit_card', 'label': 'Credit Card / ক্রেডিট কার্ড'},
    {'key': 'other', 'label': 'Other / অন্যান্য'},
  ];

  @override
  void initState() {
    super.initState();
    final a = widget.accountToEdit;
    if (a != null) {
      _nameController.text = a.name;
      _balanceController.text = a.openingBalance.toStringAsFixed(2);
      _descController.text = a.description ?? '';
      _type = a.type;
      _colorHex = a.colorHex;
      _iconName = a.iconName;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _saveAccount() async {
    if (!_formKey.currentState!.validate()) return;

    final openBal = double.tryParse(_balanceController.text.trim()) ?? 0.0;
    final isNew = widget.accountToEdit == null;

    final account = Account(
      id: widget.accountToEdit?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      type: _type,
      openingBalance: openBal,
      currentBalance: isNew ? openBal : widget.accountToEdit!.currentBalance,
      colorHex: _colorHex,
      iconName: _iconName,
      description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
      isDefault: widget.accountToEdit?.isDefault ?? false,
      createdAt: widget.accountToEdit?.createdAt ?? DateTime.now(),
    );

    if (isNew) {
      await ref.read(accountsProvider.notifier).addAccount(account);
    } else {
      await ref.read(accountsProvider.notifier).updateAccount(account);
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;

    return AlertDialog(
      title: Text(
        widget.accountToEdit != null
            ? AppStrings.get('editAccount', lang)
            : AppStrings.get('addAccount', lang),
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
                  labelText: AppStrings.get('accountName', lang),
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Enter account name' : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: InputDecoration(
                  labelText: AppStrings.get('accountType', lang),
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                items: _types.map((t) => DropdownMenuItem(value: t['key'], child: Text(t['label']!))).toList(),
                onChanged: (val) => setState(() => _type = val ?? 'cash'),
              ),
              const SizedBox(height: 14),
              if (widget.accountToEdit == null) ...[
                TextFormField(
                  controller: _balanceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: AppStrings.get('openingBalance', lang),
                    prefixIcon: const Icon(Icons.attach_money_rounded),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: _descController,
                decoration: InputDecoration(
                  labelText: AppStrings.get('notes', lang),
                  prefixIcon: const Icon(Icons.notes_rounded),
                ),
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
          onPressed: _saveAccount,
          child: Text(AppStrings.get('save', lang)),
        ),
      ],
    );
  }
}
