// lib/features/transactions/widgets/transaction_item_card.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/icon_helper.dart';
import '../../../models/transaction.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/categories_provider.dart';
import '../../../providers/settings_provider.dart';

class TransactionItemCard extends ConsumerWidget {
  final TransactionItem transaction;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const TransactionItemCard({
    super.key,
    required this.transaction,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final symbol = settings.currencySymbol;
    final isPrivacy = settings.isPrivacyHidden;

    final categories = ref.watch(categoriesProvider).value ?? [];
    final accounts = ref.watch(accountsProvider).value ?? [];

    final category = categories.where((c) => c.id == transaction.categoryId).firstOrNull;
    final account = accounts.where((a) => a.id == transaction.accountId).firstOrNull;

    // Color and prefix logic
    Color amountColor;
    String sign;
    IconData iconData = Icons.receipt_long;
    Color iconBgColor = AppColors.primary;

    if (transaction.type == 'income' || transaction.type == 'refund') {
      amountColor = AppColors.income;
      sign = '+';
      iconBgColor = AppColors.income;
      iconData = Icons.arrow_downward_rounded;
    } else if (transaction.type == 'expense') {
      amountColor = AppColors.expense;
      sign = '-';
      iconBgColor = AppColors.expense;
      iconData = Icons.arrow_upward_rounded;
    } else if (transaction.type == 'transfer') {
      amountColor = AppColors.transfer;
      sign = '';
      iconBgColor = AppColors.transfer;
      iconData = Icons.swap_horiz_rounded;
    } else if (transaction.type == 'debt_borrowed') {
      amountColor = AppColors.debtBorrowed;
      sign = '+';
      iconBgColor = AppColors.debtBorrowed;
      iconData = Icons.handshake_outlined;
    } else {
      amountColor = AppColors.debtLent;
      sign = '-';
      iconBgColor = AppColors.debtLent;
      iconData = Icons.handshake_rounded;
    }

    if (category != null) {
      iconData = IconHelper.getIcon(category.iconName);
      iconBgColor = IconHelper.parseColor(category.colorHex, fallback: iconBgColor);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Category / Type Icon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBgColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(iconData, color: iconBgColor, size: 22),
              ),
              const SizedBox(width: 14),
              // Description and Metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            transaction.description,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (transaction.isStarred) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          category?.name ?? (transaction.type == 'transfer' ? 'Transfer' : 'General'),
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 3,
                          height: 3,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey.shade400),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          account?.name ?? 'Account',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Amount and Date
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$sign${CurrencyFormatter.format(transaction.amount, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang)}',
                    style: TextStyle(
                      color: amountColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormatter.formatShort(transaction.dateTime, languageCode: lang),
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
