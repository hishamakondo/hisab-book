// lib/features/navigation/more_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/settings_provider.dart';
import '../accounts/screens/accounts_screen.dart';
import '../debt/screens/debt_screen.dart';
import '../recurring/screens/recurring_screen.dart';
import '../savings_goals/screens/savings_goals_screen.dart';
import '../settings/screens/settings_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('navMore', lang)),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          _buildMenuItem(
            context: context,
            icon: Icons.account_balance_wallet_outlined,
            iconColor: AppColors.primary,
            title: AppStrings.get('accounts', lang),
            subtitle: lang == 'bn' ? 'ক্যাশ, ব্যাংক, বিকাশ, নগদ ওয়ালেট' : 'Cash, Bank, Mobile Wallets',
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccountsScreen()));
            },
          ),
          _buildMenuItem(
            context: context,
            icon: Icons.savings_outlined,
            iconColor: AppColors.income,
            title: AppStrings.get('savings', lang),
            subtitle: lang == 'bn' ? 'সঞ্চয় লক্ষ্যমাত্রা ও অগ্রগতি' : 'Goals & Progress Tracking',
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavingsGoalsScreen()));
            },
          ),
          _buildMenuItem(
            context: context,
            icon: Icons.handshake_outlined,
            iconColor: AppColors.debtLent,
            title: AppStrings.get('debtManager', lang),
            subtitle: lang == 'bn' ? 'ধার দেওয়া ও নেওয়ার হিসাব' : 'Money Lent & Borrowed Ledger',
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DebtScreen()));
            },
          ),
          _buildMenuItem(
            context: context,
            icon: Icons.repeat_rounded,
            iconColor: AppColors.warning,
            title: AppStrings.get('recurring', lang),
            subtitle: lang == 'bn' ? 'নিয়মিত খরচ ও রিমাইন্ডার' : 'Schedules & Reminders',
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RecurringScreen()));
            },
          ),
          const Divider(height: 32),
          _buildMenuItem(
            context: context,
            icon: Icons.settings_outlined,
            iconColor: AppColors.secondary,
            title: AppStrings.get('settings', lang),
            subtitle: lang == 'bn' ? 'ভাষা, মুদ্রা, থিম, ব্যাকআপ ও নিরাপত্তা' : 'Language, Currency, Theme & Security',
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
          const SizedBox(height: 32),
          Center(
            child: Text(
              '${AppConstants.appName} v${AppConstants.appVersion}',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
