// lib/features/dashboard/widgets/spending_chart.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/transactions_provider.dart';

final spendingTrendProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(transactionsProvider);
  final repo = ref.watch(transactionRepositoryProvider);
  final now = DateTime.now();
  final startDate = now.subtract(const Duration(days: 6));
  return await repo.getDailySpendingTrend(
    startDate: DateTime(startDate.year, startDate.month, startDate.day),
    endDate: DateTime(now.year, now.month, now.day, 23, 59, 59),
  );
});

class SpendingChart extends ConsumerWidget {
  const SpendingChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final trendAsync = ref.watch(spendingTrendProvider);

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
                AppStrings.get('spendingTrends', lang),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              Text(
                lang == 'bn' ? 'গত ৭ দিন' : 'Last 7 Days',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: trendAsync.when(
              data: (data) {
                if (data.isEmpty) {
                  return Center(
                    child: Text(
                      lang == 'bn' ? 'এই সপ্তাহে ব্যয়ের তথ্য নেই' : 'No spending data this week',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                    ),
                  );
                }

                // Generate spots for the last 7 days
                final now = DateTime.now();
                final spots = <FlSpot>[];
                double maxY = 100.0;

                for (int i = 0; i < 7; i++) {
                  final dayDate = now.subtract(Duration(days: 6 - i));
                  final dayStr = dayDate.toIso8601String().substring(0, 10);
                  final match = data.firstWhere((d) => d['day'] == dayStr, orElse: () => {'total': 0.0});
                  final total = (match['total'] as num).toDouble();
                  if (total > maxY) maxY = total;
                  spots.add(FlSpot(i.toDouble(), total));
                }

                return LineChart(
                  LineChartData(
                    gridData: const FlGridData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          getTitlesWidget: (val, meta) {
                            final idx = val.toInt();
                            if (idx < 0 || idx > 6) return const SizedBox();
                            final dayDate = now.subtract(Duration(days: 6 - idx));
                            final dayNamesEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                            final dayNamesBn = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি', 'রবি'];
                            final name = lang == 'bn' ? dayNamesBn[dayDate.weekday - 1] : dayNamesEn[dayDate.weekday - 1];
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(name, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                            );
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    minX: 0,
                    maxX: 6,
                    minY: 0,
                    maxY: maxY * 1.15,
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        curveSmoothness: 0.35,
                        color: AppColors.primary,
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: AppColors.primary.withOpacity(0.12),
                        ),
                      ),
                    ],
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => const SizedBox(),
            ),
          ),
        ],
      ),
    );
  }
}
