// lib/features/dashboard/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/transaction.dart';
import '../../../providers/settings_provider.dart';
import '../../debt/screens/debt_screen.dart';
import '../../transactions/screens/add_edit_transaction_screen.dart';
import '../widgets/balance_card.dart';
import '../widgets/category_pie_chart.dart';
import '../widgets/quick_action_bar.dart';
import '../widgets/recent_transactions_list.dart';
import '../widgets/spending_chart.dart';

class DashboardScreen extends ConsumerWidget {
  final Function(int tabIndex) onNavigateTab;

  const DashboardScreen({
    super.key,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.wallet_rounded, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.appName,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  lang == 'bn' ? 'ব্যক্তিগত অর্থ ব্যবস্থাপনা' : 'Personal Finance Manager',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.normal),
                ),
              ],
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Trigger refresh of dashboard data
          ref.invalidate(settingsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            // 1. Balance & Cash Flow Card
            const BalanceCard(),
            const SizedBox(height: 24),

            // 2. Quick Action Bar
            QuickActionBar(
              onAddTransaction: (type) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddEditTransactionScreen(initialType: type),
                  ),
                );
              },
              onTransfer: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AddEditTransactionScreen(initialType: 'transfer'),
                  ),
                );
              },
              onDebt: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const DebtScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // 3. Weekly Spending Chart
            const SpendingChart(),
            const SizedBox(height: 20),

            // 4. Category Breakdown Pie Chart
            const CategoryPieChart(),
            const SizedBox(height: 24),

            // 5. Recent Transactions
            RecentTransactionsList(
              onViewAll: () => onNavigateTab(1), // Switch to Transactions tab
              onTransactionTap: (TransactionItem tx) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddEditTransactionScreen(transactionToEdit: tx),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
