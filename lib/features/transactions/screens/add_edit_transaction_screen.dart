// lib/features/transactions/screens/add_edit_transaction_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_helper.dart';
import '../../../models/transaction.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/categories_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/transactions_provider.dart';

class AddEditTransactionScreen extends ConsumerStatefulWidget {
  final TransactionItem? transactionToEdit;
  final String initialType;

  const AddEditTransactionScreen({
    super.key,
    this.transactionToEdit,
    this.initialType = 'expense',
  });

  @override
  ConsumerState<AddEditTransactionScreen> createState() => _AddEditTransactionScreenState();
}

class _AddEditTransactionScreenState extends ConsumerState<AddEditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  late String _type;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _tagInputController = TextEditingController();

  String? _selectedCategoryId;
  String? _selectedAccountId;
  String? _selectedToAccountId;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  String _paymentMethod = 'Cash';
  final List<String> _tags = [];
  String? _receiptPath;
  bool _isStarred = false;

  @override
  void initState() {
    super.initState();
    final edit = widget.transactionToEdit;
    if (edit != null) {
      _type = edit.type;
      _amountController.text = edit.amount.toStringAsFixed(2);
      _descController.text = edit.description;
      _notesController.text = edit.notes ?? '';
      _selectedCategoryId = edit.categoryId;
      _selectedAccountId = edit.accountId;
      _selectedToAccountId = edit.toAccountId;
      _selectedDate = edit.dateTime;
      _selectedTime = TimeOfDay.fromDateTime(edit.dateTime);
      _paymentMethod = edit.paymentMethod;
      _tags.addAll(edit.tags);
      _receiptPath = edit.receiptPath;
      _isStarred = edit.isStarred;
    } else {
      _type = widget.initialType;
      _selectedDate = DateTime.now();
      _selectedTime = TimeOfDay.now();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descController.dispose();
    _notesController.dispose();
    _tagInputController.dispose();
    super.dispose();
  }

  Future<void> _pickReceiptImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null) {
      setState(() {
        _receiptPath = image.path;
      });
    }
  }

  void _addTag() {
    final tag = _tagInputController.text.trim();
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() {
        _tags.add(tag);
        _tagInputController.clear();
      });
    }
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount greater than 0')),
      );
      return;
    }

    if (_selectedAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an account')),
      );
      return;
    }

    if (_type == 'transfer' && _selectedToAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a destination account for transfer')),
      );
      return;
    }

    if (_type == 'transfer' && _selectedAccountId == _selectedToAccountId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Source and destination accounts must be different')),
      );
      return;
    }

    final combinedDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final tx = TransactionItem(
      id: widget.transactionToEdit?.id ?? const Uuid().v4(),
      type: _type,
      amount: amount,
      categoryId: _type == 'transfer' ? null : _selectedCategoryId,
      accountId: _selectedAccountId!,
      toAccountId: _type == 'transfer' ? _selectedToAccountId : null,
      dateTime: combinedDateTime,
      paymentMethod: _paymentMethod,
      description: _descController.text.trim().isEmpty
          ? (_type == 'transfer' ? 'Account Transfer' : _type.toUpperCase())
          : _descController.text.trim(),
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      tags: _tags,
      receiptPath: _receiptPath,
      isStarred: _isStarred,
      createdAt: widget.transactionToEdit?.createdAt ?? DateTime.now(),
    );

    if (widget.transactionToEdit != null) {
      await ref.read(transactionsProvider.notifier).updateTransaction(widget.transactionToEdit!, tx);
    } else {
      await ref.read(transactionsProvider.notifier).addTransaction(tx);
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final symbol = settings.currencySymbol;

    final accounts = ref.watch(accountsProvider).value ?? [];
    final categories = ref.watch(categoriesProvider).value ?? [];

    final filteredCategories = categories.where((c) {
      if (_type == 'income') return c.type == 'income';
      if (_type == 'expense') return c.type == 'expense';
      return true;
    }).toList();

    // Default account selection if not chosen
    if (_selectedAccountId == null && accounts.isNotEmpty) {
      _selectedAccountId = accounts.first.id;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.transactionToEdit != null
              ? AppStrings.get('edit', lang)
              : (lang == 'bn' ? 'নতুন লেনদেন' : 'New Transaction'),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isStarred ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _isStarred ? const Color(0xFFF59E0B) : null,
            ),
            onPressed: () => setState(() => _isStarred = !_isStarred),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Transaction Type Selector Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTypeChip('expense', AppStrings.get('expense', lang), AppColors.expense),
                  const SizedBox(width: 8),
                  _buildTypeChip('income', AppStrings.get('income', lang), AppColors.income),
                  const SizedBox(width: 8),
                  _buildTypeChip('transfer', AppStrings.get('transferType', lang), AppColors.transfer),
                  const SizedBox(width: 8),
                  _buildTypeChip('refund', AppStrings.get('refund', lang), AppColors.info),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Amount Input Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.get('amount', lang),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        '$symbol ',
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                      Expanded(
                        child: TextFormField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                          decoration: const InputDecoration(
                            hintText: '0.00',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) return 'Enter amount';
                            final parsed = double.tryParse(val.trim());
                            if (parsed == null || parsed <= 0) return 'Enter valid amount > 0';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Description Input
            TextFormField(
              controller: _descController,
              decoration: InputDecoration(
                labelText: AppStrings.get('description', lang),
                prefixIcon: const Icon(Icons.edit_note_rounded),
                hintText: lang == 'bn' ? 'যেমন: মুদি বাজার, বেতন, নাস্তা' : 'e.g. Grocery, Salary, Snacks',
              ),
            ),
            const SizedBox(height: 16),

            // Category Picker (if not transfer)
            if (_type != 'transfer') ...[
              DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                decoration: InputDecoration(
                  labelText: AppStrings.get('category', lang),
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                items: filteredCategories.map((c) {
                  return DropdownMenuItem<String>(
                    value: c.id,
                    child: Row(
                      children: [
                        Icon(IconHelper.getIcon(c.iconName), size: 18, color: IconHelper.parseColor(c.colorHex)),
                        const SizedBox(width: 10),
                        Text(c.name),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedCategoryId = val),
              ),
              const SizedBox(height: 16),
            ],

            // Account Selection (From Account)
            DropdownButtonFormField<String>(
              value: _selectedAccountId,
              decoration: InputDecoration(
                labelText: _type == 'transfer' ? AppStrings.get('fromAccount', lang) : AppStrings.get('account', lang),
                prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
              ),
              items: accounts.map((a) {
                return DropdownMenuItem<String>(
                  value: a.id,
                  child: Row(
                    children: [
                      Icon(IconHelper.getIcon(a.iconName), size: 18, color: IconHelper.parseColor(a.colorHex)),
                      const SizedBox(width: 10),
                      Text(a.name),
                      const Spacer(),
                      Text(
                        CurrencyFormatter.format(a.currentBalance, symbol: symbol, languageCode: lang),
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (val) => setState(() => _selectedAccountId = val),
            ),
            const SizedBox(height: 16),

            // To Account Selection (For Transfer only)
            if (_type == 'transfer') ...[
              DropdownButtonFormField<String>(
                value: _selectedToAccountId,
                decoration: InputDecoration(
                  labelText: AppStrings.get('toAccount', lang),
                  prefixIcon: const Icon(Icons.swap_horiz_rounded),
                ),
                items: accounts.map((a) {
                  return DropdownMenuItem<String>(
                    value: a.id,
                    child: Row(
                      children: [
                        Icon(IconHelper.getIcon(a.iconName), size: 18, color: IconHelper.parseColor(a.colorHex)),
                        const SizedBox(width: 10),
                        Text(a.name),
                        const Spacer(),
                        Text(
                          CurrencyFormatter.format(a.currentBalance, symbol: symbol, languageCode: lang),
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedToAccountId = val),
              ),
              const SizedBox(height: 16),
            ],

            // Date & Time Picker Row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) setState(() => _selectedDate = picked);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: AppStrings.get('date', lang),
                        prefixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
                      ),
                      child: Text(DateFormat('dd MMM, yyyy').format(_selectedDate)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _selectedTime,
                      );
                      if (picked != null) setState(() => _selectedTime = picked);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: AppStrings.get('time', lang),
                        prefixIcon: const Icon(Icons.access_time_outlined, size: 20),
                      ),
                      child: Text(_selectedTime.format(context)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Payment Method Selector
            DropdownButtonFormField<String>(
              value: _paymentMethod,
              decoration: InputDecoration(
                labelText: AppStrings.get('paymentMethod', lang),
                prefixIcon: const Icon(Icons.payment_outlined),
              ),
              items: AppConstants.paymentMethods.map((m) {
                return DropdownMenuItem<String>(value: m, child: Text(m));
              }).toList(),
              onChanged: (val) => setState(() => _paymentMethod = val ?? 'Cash'),
            ),
            const SizedBox(height: 16),

            // Optional Notes
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: AppStrings.get('notes', lang),
                prefixIcon: const Icon(Icons.note_alt_outlined),
              ),
            ),
            const SizedBox(height: 16),

            // Tags Section
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _tagInputController,
                    decoration: InputDecoration(
                      labelText: AppStrings.get('tags', lang),
                      prefixIcon: const Icon(Icons.tag_rounded),
                      hintText: 'Add a tag...',
                    ),
                    onFieldSubmitted: (_) => _addTag(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.add),
                  onPressed: _addTag,
                ),
              ],
            ),
            if (_tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: _tags.map((t) {
                  return Chip(
                    label: Text('#$t'),
                    onDeleted: () => setState(() => _tags.remove(t)),
                    deleteIconColor: Colors.grey,
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 16),

            // Receipt Photo Attachment
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.15)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _receiptPath != null && File(_receiptPath!).existsSync()
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(File(_receiptPath!), width: 50, height: 50, fit: BoxFit.cover),
                        )
                      : Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.receipt_long_outlined, color: Colors.grey),
                        ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.get('receipt', lang),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        Text(
                          _receiptPath != null ? 'Image attached' : 'No image attached',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _pickReceiptImage,
                    icon: const Icon(Icons.camera_alt_outlined, size: 16),
                    label: Text(_receiptPath != null ? 'Change' : 'Add'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Save Button
            ElevatedButton(
              onPressed: _saveTransaction,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                AppStrings.get('save', lang),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeChip(String typeKey, String label, Color color) {
    final isSelected = _type == typeKey;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _type = typeKey);
      },
      selectedColor: color,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : null,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      backgroundColor: color.withOpacity(0.08),
      side: BorderSide(color: isSelected ? color : color.withOpacity(0.2)),
    );
  }
}
