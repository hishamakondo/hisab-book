// lib/features/reports/screens/reports_screen.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_helper.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/transactions_provider.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _selectedPeriod = 'this_month'; // 'this_month', 'last_month', 'this_year'
  bool _isExporting = false;

  DateTimeRange _getDateRange() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 'last_month':
        final lastMonth = DateTime(now.year, now.month - 1, 1);
        final endOfLastMonth = DateTime(now.year, now.month, 0, 23, 59, 59);
        return DateTimeRange(start: lastMonth, end: endOfLastMonth);
      case 'this_year':
        return DateTimeRange(
          start: DateTime(now.year, 1, 1),
          end: DateTime(now.year, 12, 31, 23, 59, 59),
        );
      case 'this_month':
      default:
        return DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        );
    }
  }

  Future<void> _exportPdf(
    double income,
    double expense,
    double savings,
    List<Map<String, dynamic>> categories,
    String symbol,
  ) async {
    setState(() => _isExporting = true);
    try {
      final range = _getDateRange();
      final periodTitle = '${range.start.day}/${range.start.month}/${range.start.year} - ${range.end.day}/${range.end.month}/${range.end.year}';
      final path = await BackupService.generatePdfReport(
        periodTitle: periodTitle,
        totalIncome: income,
        totalExpense: expense,
        netSavings: savings,
        categoryStats: categories,
        currencySymbol: symbol,
      );
      await BackupService.shareFile(path, 'HisabBook Financial Report');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _isExporting = true);
    try {
      final path = await BackupService.exportTransactionsToCsv();
      await BackupService.shareFile(path, 'HisabBook Transactions CSV');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final symbol = settings.currencySymbol;
    final isPrivacy = settings.isPrivacyHidden;

    final range = _getDateRange();
    final repo = ref.watch(transactionRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('reports', lang)),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (_) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.error),
                        title: Text(AppStrings.get('exportPdf', lang)),
                        onTap: () async {
                          Navigator.pop(context);
                          final summary = await repo.getSummary(startDate: range.start, endDate: range.end);
                          final categories = await repo.getExpenseCategoryBreakdown(startDate: range.start, endDate: range.end);
                          _exportPdf(summary['income'] ?? 0.0, summary['expense'] ?? 0.0, summary['savings'] ?? 0.0, categories, symbol);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.table_chart_outlined, color: AppColors.income),
                        title: Text(AppStrings.get('exportCsv', lang)),
                        onTap: () {
                          Navigator.pop(context);
                          _exportCsv();
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Period Selector Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildPeriodChip('this_month', AppStrings.get('thisMonth', lang)),
                const SizedBox(width: 8),
                _buildPeriodChip('last_month', AppStrings.get('lastMonth', lang)),
                const SizedBox(width: 8),
                _buildPeriodChip('this_year', AppStrings.get('thisYear', lang)),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // FutureBuilder for period data
          FutureBuilder(
            future: Future.wait([
              repo.getSummary(startDate: range.start, endDate: range.end),
              repo.getExpenseCategoryBreakdown(startDate: range.start, endDate: range.end),
            ]),
            builder: (context, AsyncSnapshot<List<dynamic>> snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting || _isExporting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (snapshot.hasError) {
                return Center(child: Text('Error loading report: ${snapshot.error}'));
              }

              final summary = snapshot.data![0] as Map<String, double>;
              final categories = snapshot.data![1] as List<Map<String, dynamic>>;

              final income = summary['income'] ?? 0.0;
              final expense = summary['expense'] ?? 0.0;
              final savings = summary['savings'] ?? 0.0;
              final savingsRate = income > 0 ? (savings / income * 100).clamp(0.0, 100.0) : 0.0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cash Flow Card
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
                          AppStrings.get('cashFlow', lang),
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatColumn(
                              AppStrings.get('totalIncome', lang),
                              income,
                              AppColors.income,
                              symbol,
                              isPrivacy,
                              lang,
                            ),
                            _buildStatColumn(
                              AppStrings.get('totalExpense', lang),
                              expense,
                              AppColors.expense,
                              symbol,
                              isPrivacy,
                              lang,
                            ),
                            _buildStatColumn(
                              AppStrings.get('netSavings', lang),
                              savings,
                              savings >= 0 ? AppColors.primary : AppColors.error,
                              symbol,
                              isPrivacy,
                              lang,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Savings Rate Progress
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang == 'bn' ? 'সঞ্চয়ের হার' : 'Savings Rate',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                            Text(
                              '${savingsRate.toStringAsFixed(1)}%',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: savingsRate / 100.0,
                            minHeight: 8,
                            backgroundColor: Colors.grey.shade200,
                            color: AppColors.income,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Income vs Expense Comparison Bar Chart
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
                          AppStrings.get('incomeVsExpense', lang),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 160,
                          child: BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              maxY: (income > expense ? income : expense) * 1.2,
                              barTouchData: BarTouchData(enabled: true),
                              titlesData: FlTitlesData(
                                show: true,
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (val, _) {
                                      final title = val.toInt() == 0
                                          ? AppStrings.get('income', lang)
                                          : AppStrings.get('expense', lang);
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 8.0),
                                        child: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                      );
                                    },
                                  ),
                                ),
                                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              ),
                              gridData: const FlGridData(show: false),
                              borderData: FlBorderData(show: false),
                              barGroups: [
                                BarChartGroupData(
                                  x: 0,
                                  barRods: [
                                    BarChartRodData(
                                      toY: income,
                                      color: AppColors.income,
                                      width: 36,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ],
                                ),
                                BarChartGroupData(
                                  x: 1,
                                  barRods: [
                                    BarChartRodData(
                                      toY: expense,
                                      color: AppColors.expense,
                                      width: 36,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Category Breakdown Table
                  Text(
                    AppStrings.get('categoryBreakdown', lang),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (categories.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          lang == 'bn' ? 'কোনো ব্যয়ের তথ্য নেই' : 'No expenses for this period',
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ),
                    )
                  else
                    ...categories.map((c) {
                      final amt = (c['amount'] as num).toDouble();
                      final pct = expense > 0 ? (amt / expense * 100).toStringAsFixed(1) : '0';
                      final color = IconHelper.parseColor(c['color'] as String?);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(IconHelper.getIcon(c['icon'] as String?), color: color, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c['name'] as String,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    Text(
                                      '$pct% ${lang == 'bn' ? 'ব্যয়ের অংশ' : 'of total expense'}',
                                      style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                CurrencyFormatter.format(amt, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodChip(String periodKey, String label) {
    final isSelected = _selectedPeriod == periodKey;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _selectedPeriod = periodKey);
      },
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : null,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
    );
  }

  Widget _buildStatColumn(
    String label,
    double amount,
    Color color,
    String symbol,
    bool isPrivacy,
    String lang,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          CurrencyFormatter.format(amount, symbol: symbol, isPrivacyEnabled: isPrivacy, languageCode: lang),
          style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
