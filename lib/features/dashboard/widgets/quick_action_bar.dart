// lib/features/dashboard/widgets/quick_action_bar.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/settings_provider.dart';

class QuickActionBar extends ConsumerWidget {
  final Function(String type) onAddTransaction;
  final VoidCallback onTransfer;
  final VoidCallback onDebt;

  const QuickActionBar({
    super.key,
    required this.onAddTransaction,
    required this.onTransfer,
    required this.onDebt,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildActionItem(
          context: context,
          icon: Icons.add_rounded,
          label: AppStrings.get('addIncome', lang),
          color: AppColors.income,
          onTap: () => onAddTransaction('income'),
        ),
        _buildActionItem(
          context: context,
          icon: Icons.remove_rounded,
          label: AppStrings.get('addExpense', lang),
          color: AppColors.expense,
          onTap: () => onAddTransaction('expense'),
        ),
        _buildActionItem(
          context: context,
          icon: Icons.swap_horiz_rounded,
          label: AppStrings.get('transfer', lang),
          color: AppColors.transfer,
          onTap: onTransfer,
        ),
        _buildActionItem(
          context: context,
          icon: Icons.handshake_outlined,
          label: AppStrings.get('debt', lang),
          color: AppColors.debtLent,
          onTap: onDebt,
        ),
      ],
    );
  }

  Widget _buildActionItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withOpacity(0.25)),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
