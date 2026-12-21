// lib/features/accounts/screens/accounts_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_helper.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../transactions/screens/add_edit_transaction_screen.dart';
import 'add_edit_account_dialog.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final symbol = settings.currencySymbol;
    final isPrivacy = settings.isPrivacyHidden;

    final accountsAsync = ref.watch(accountsProvider);
    final totalNetWorthAsync = ref.watch(totalNetWorthProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('accounts', lang)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Net Worth Summary Banner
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
                  AppStrings.get('netWorth', lang),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.format(
                    totalNetWorthAsync.value ?? 0.0,
                    symbol: symbol,
                    isPrivacyEnabled: isPrivacy,
                    languageCode: lang,
                  ),
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Accounts Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                lang == 'bn' ? 'সকল একাউন্ট' : 'All Accounts',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AddEditTransactionScreen(initialType: 'transfer'),
                    ),
                  );
                },
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(AppStrings.get('transfer', lang)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Accounts List
          accountsAsync.when(
            data: (accounts) {
              if (accounts.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      lang == 'bn' ? 'কোনো একাউন্ট যোগ করা হয়নি' : 'No accounts found',
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ),
                );
              }

              return Column(
                children: accounts.map((account) {
                  final color = IconHelper.parseColor(account.colorHex);
                  final icon = IconHelper.getIcon(account.iconName);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(icon, color: color, size: 24),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  account.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  account.type.toUpperCase(),
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.format(
                                  account.currentBalance,
                                  symbol: symbol,
                                  isPrivacyEnabled: isPrivacy,
                                  languageCode: lang,
                                ),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.grey),
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder: (_) => AddEditAccountDialog(accountToEdit: account),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 10),
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                                    onPressed: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: Text(AppStrings.get('delete', lang)),
                                          content: Text(
                                            lang == 'bn'
                                                ? 'আপনি কি এই একাউন্টটি মুছে ফেলতে চান?'
                                                : 'Are you sure you want to delete this account?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(ctx, false),
                                              child: Text(AppStrings.get('cancel', lang)),
                                            ),
                                            ElevatedButton(
                                              onPressed: () => Navigator.pop(ctx, true),
                                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                              child: Text(AppStrings.get('delete', lang)),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (confirm == true) {
                                        final success =
                                            await ref.read(accountsProvider.notifier).deleteAccount(account.id);
                                        if (!success && context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                lang == 'bn'
                                                    ? 'এই একাউন্টে লেনদেন রেকর্ড থাকায় এটি মুছে ফেলা যাবে না।'
                                                    : 'Cannot delete account with existing transactions.',
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Error: $err')),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const AddEditAccountDialog(),
          );
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }
}
