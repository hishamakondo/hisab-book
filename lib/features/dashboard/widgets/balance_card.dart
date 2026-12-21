// lib/features/dashboard/widgets/balance_card.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/transactions_provider.dart';

class BalanceCard extends ConsumerWidget {
  const BalanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final symbol = settings.currencySymbol;
    final isPrivacy = settings.isPrivacyHidden;

    final netWorthAsync = ref.watch(totalNetWorthProvider);
    final summaryAsync = ref.watch(currentMonthSummaryProvider);

    final totalBalance = netWorthAsync.value ?? 0.0;
    final income = summaryAsync.value?['income'] ?? 0.0;
    final expense = summaryAsync.value?['expense'] ?? 0.0;
    final savings = summaryAsync.value?['savings'] ?? 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Total Balance Title + Privacy Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.get('totalBalance', lang),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(
                  isPrivacy ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                onPressed: () {
                  ref.read(settingsProvider.notifier).togglePrivacy();
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Total Balance Amount
          Text(
            CurrencyFormatter.format(
              totalBalance,
              symbol: symbol,
              isPrivacyEnabled: isPrivacy,
              languageCode: lang,
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 20),
          // Divider
          Container(height: 1, color: Colors.white.withOpacity(0.15)),
          const SizedBox(height: 16),
          // Cash Flow Row: Income | Expense | Net Savings
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildFlowItem(
                label: AppStrings.get('totalIncome', lang),
                amount: income,
                symbol: symbol,
                isPrivacy: isPrivacy,
                lang: lang,
                icon: Icons.arrow_downward_rounded,
                iconColor: const Color(0xFF34D399),
              ),
              _buildFlowItem(
                label: AppStrings.get('totalExpense', lang),
                amount: expense,
                symbol: symbol,
                isPrivacy: isPrivacy,
                lang: lang,
                icon: Icons.arrow_upward_rounded,
                iconColor: const Color(0xFFF87171),
              ),
              _buildFlowItem(
                label: AppStrings.get('netSavings', lang),
                amount: savings,
                symbol: symbol,
                isPrivacy: isPrivacy,
                lang: lang,
                icon: Icons.savings_rounded,
                iconColor: const Color(0xFF60A5FA),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFlowItem({
    required String label,
    required double amount,
    required String symbol,
    required bool isPrivacy,
    required String lang,
    required IconData icon,
    required Color iconColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 12),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          CurrencyFormatter.format(
            amount,
            symbol: symbol,
            isPrivacyEnabled: isPrivacy,
            languageCode: lang,
          ),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
