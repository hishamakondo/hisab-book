// lib/features/settings/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/services/security_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/accounts_provider.dart';
import '../../../providers/budgets_provider.dart';
import '../../../providers/categories_provider.dart';
import '../../../providers/debts_provider.dart';
import '../../../providers/recurring_provider.dart';
import '../../../providers/savings_goals_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/transactions_provider.dart';
import '../../security/screens/pin_lock_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _hasPin = false;
  bool _isBiometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadSecurityStatus();
  }

  Future<void> _loadSecurityStatus() async {
    final hasPin = await SecurityService.hasPin();
    final bio = await SecurityService.isBiometricEnabled();
    if (mounted) {
      setState(() {
        _hasPin = hasPin;
        _isBiometricEnabled = bio;
      });
    }
  }

  Future<void> _handleBackup() async {
    final settings = ref.read(settingsProvider);
    final lang = settings.languageCode;

    try {
      final path = await BackupService.exportBackupToFile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(lang == 'bn' ? 'ব্যাকআপ ফাইল সফলভাবে তৈরি হয়েছে' : 'Backup created successfully'),
            action: SnackBarAction(
              label: lang == 'bn' ? 'শেয়ার' : 'Share',
              onPressed: () => BackupService.shareFile(path, 'HisabBook Backup'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
      }
    }
  }

  Future<void> _handleResetAllData() async {
    final settings = ref.read(settingsProvider);
    final lang = settings.languageCode;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.get('resetData', lang), style: const TextStyle(color: AppColors.error)),
        content: Text(AppStrings.get('resetWarning', lang)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.get('cancel', lang)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(AppStrings.get('confirm', lang)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.resetAllData();
      ref.read(accountsProvider.notifier).loadAccounts();
      ref.read(categoriesProvider.notifier).loadCategories();
      ref.read(transactionsProvider.notifier).loadTransactions();
      ref.read(budgetsProvider.notifier).loadBudgets();
      ref.read(savingsGoalsProvider.notifier).loadGoals();
      ref.read(debtsProvider.notifier).loadDebts();
      ref.read(recurringProvider.notifier).loadRecurring();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(lang == 'bn' ? 'সকল ডাটা সফলভাবে মুছে ফেলা হয়েছে' : 'All data successfully reset'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('settings', lang)),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          // Offline Guarantee Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, color: AppColors.primary, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    AppStrings.get('offlineNotice', lang),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Preferences Section
          Text(
            lang == 'bn' ? 'সাধারণ পছন্দসমূহ' : 'Preferences',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 8),

          // Language Selector
          ListTile(
            leading: const Icon(Icons.language_rounded, color: AppColors.primary),
            title: Text(AppStrings.get('language', lang)),
            subtitle: Text(settings.languageCode == 'bn' ? 'বাংলা' : 'English'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              showModalBottomSheet(
                context: context,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                builder: (_) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        title: const Text('বাংলা'),
                        trailing: settings.languageCode == 'bn' ? const Icon(Icons.check, color: AppColors.primary) : null,
                        onTap: () {
                          ref.read(settingsProvider.notifier).setLanguage('bn');
                          Navigator.pop(context);
                        },
                      ),
                      ListTile(
                        title: const Text('English'),
                        trailing: settings.languageCode == 'en' ? const Icon(Icons.check, color: AppColors.primary) : null,
                        onTap: () {
                          ref.read(settingsProvider.notifier).setLanguage('en');
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Currency Selector
          ListTile(
            leading: const Icon(Icons.monetization_on_outlined, color: AppColors.primary),
            title: Text(AppStrings.get('currency', lang)),
            subtitle: Text('${settings.currencyCode} (${settings.currencySymbol})'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              showModalBottomSheet(
                context: context,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                builder: (_) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: ListView(
                    shrinkWrap: true,
                    children: AppConstants.supportedCurrencies.map((c) {
                      final isSel = c['code'] == settings.currencyCode;
                      return ListTile(
                        title: Text('${c['code']} (${c['symbol']})'),
                        subtitle: Text(c['name']!),
                        trailing: isSel ? const Icon(Icons.check, color: AppColors.primary) : null,
                        onTap: () {
                          ref.read(settingsProvider.notifier).setCurrency(c['code']!, c['symbol']!);
                          Navigator.pop(context);
                        },
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          ),

          // Theme Selector
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
            title: Text(AppStrings.get('theme', lang)),
            subtitle: Text(
              settings.themeMode == ThemeMode.light
                  ? AppStrings.get('lightTheme', lang)
                  : (settings.themeMode == ThemeMode.dark
                      ? AppStrings.get('darkTheme', lang)
                      : AppStrings.get('systemTheme', lang)),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              showModalBottomSheet(
                context: context,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                builder: (_) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        title: Text(AppStrings.get('systemTheme', lang)),
                        trailing: settings.themeMode == ThemeMode.system ? const Icon(Icons.check, color: AppColors.primary) : null,
                        onTap: () {
                          ref.read(settingsProvider.notifier).setThemeMode(ThemeMode.system);
                          Navigator.pop(context);
                        },
                      ),
                      ListTile(
                        title: Text(AppStrings.get('lightTheme', lang)),
                        trailing: settings.themeMode == ThemeMode.light ? const Icon(Icons.check, color: AppColors.primary) : null,
                        onTap: () {
                          ref.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
                          Navigator.pop(context);
                        },
                      ),
                      ListTile(
                        title: Text(AppStrings.get('darkTheme', lang)),
                        trailing: settings.themeMode == ThemeMode.dark ? const Icon(Icons.check, color: AppColors.primary) : null,
                        onTap: () {
                          ref.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const Divider(height: 32),

          // Security Section
          Text(
            AppStrings.get('security', lang),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 8),

          // PIN Lock Setting
          ListTile(
            leading: const Icon(Icons.pin_outlined, color: AppColors.primary),
            title: Text(AppStrings.get('appLock', lang)),
            subtitle: Text(_hasPin ? (lang == 'bn' ? 'সক্রিয়' : 'Enabled') : (lang == 'bn' ? 'নিষ্ক্রিয়' : 'Disabled')),
            trailing: Switch(
              value: _hasPin,
              onChanged: (val) {
                if (val) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PinLockScreen(
                        isSetup: true,
                        onSuccess: () {
                          Navigator.pop(context);
                          _loadSecurityStatus();
                        },
                      ),
                    ),
                  );
                } else {
                  SecurityService.removePin();
                  _loadSecurityStatus();
                }
              },
            ),
          ),

          // Biometrics
          if (_hasPin)
            ListTile(
              leading: const Icon(Icons.fingerprint_rounded, color: AppColors.primary),
              title: Text(AppStrings.get('biometrics', lang)),
              trailing: Switch(
                value: _isBiometricEnabled,
                onChanged: (val) async {
                  await SecurityService.setBiometricEnabled(val);
                  _loadSecurityStatus();
                },
              ),
            ),

          const Divider(height: 32),

          // Backup & Restore
          Text(
            AppStrings.get('backupRestore', lang),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 8),

          ListTile(
            leading: const Icon(Icons.cloud_upload_outlined, color: AppColors.income),
            title: Text(AppStrings.get('backupData', lang)),
            onTap: _handleBackup,
          ),
          ListTile(
            leading: const Icon(Icons.table_chart_outlined, color: AppColors.primary),
            title: Text(AppStrings.get('exportCsv', lang)),
            onTap: () async {
              final path = await BackupService.exportTransactionsToCsv();
              await BackupService.shareFile(path, 'HisabBook CSV');
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined, color: AppColors.error),
            title: Text(AppStrings.get('resetData', lang), style: const TextStyle(color: AppColors.error)),
            onTap: _handleResetAllData,
          ),

          const Divider(height: 32),

          // About App
          Center(
            child: Column(
              children: [
                Text(
                  '${AppConstants.appName} v${AppConstants.appVersion}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade600, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  AppConstants.appTagline,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
