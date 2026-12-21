// lib/features/dashboard/widgets/category_pie_chart.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_helper.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/transactions_provider.dart';

final categoryBreakdownProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(transactionsProvider);
  final repo = ref.watch(transactionRepositoryProvider);
  final now = DateTime.now();
  final startOfMonth = DateTime(now.year, now.month, 1);
  final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

  return await repo.getExpenseCategoryBreakdown(startDate: startOfMonth, endDate: endOfMonth);
});

class CategoryPieChart extends ConsumerWidget {
  const CategoryPieChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final symbol = settings.currencySymbol;
    final isPrivacy = settings.isPrivacyHidden;

    final breakdownAsync = ref.watch(categoryBreakdownProvider);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.get('categoryBreakdown', lang),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              Text(
                AppStrings.get('thisMonth', lang),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 16),
          breakdownAsync.when(
            data: (categories) {
              if (categories.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      lang == 'bn' ? 'চলতি মাসে কোনো ব্যয় নেই' : 'No expenses recorded this month',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                    ),
                  ),
                );
              }

              final totalExpense = categories.fold<double>(
                0.0,
                (sum, item) => sum + (item['amount'] as num).toDouble(),
              );

              final topCategories = categories.take(4).toList();

              return Column(
                children: [
                  SizedBox(
                    height: 160,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 46,
                        sections: topCategories.map((item) {
                          final amt = (item['amount'] as num).toDouble();
                          final color = IconHelper.parseColor(item['color'] as String?);
                          final pct = totalExpense > 0 ? (amt / totalExpense * 100) : 0.0;
                          return PieChartSectionData(
                            color: color,
                            value: amt,
                            title: '${pct.toStringAsFixed(0)}%',
                            radius: 32,
                            titleStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Legend
                  Column(
                    children: topCategories.map((item) {
                      final name = item['name'] as String;
                      final amt = (item['amount'] as num).toDouble();
                      final color = IconHelper.parseColor(item['color'] as String?);
                      final pct = totalExpense > 0 ? (amt / totalExpense * 100).toStringAsFixed(1) : '0';

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                              ),
                            ),
                            Text(
                              '$pct%  ',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                            Text(
                              CurrencyFormatter.format(
                                amt,
                                symbol: symbol,
                                isPrivacyEnabled: isPrivacy,
                                languageCode: lang,
                              ),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => const SizedBox(),
          ),
        ],
      ),
    );
  }
}
