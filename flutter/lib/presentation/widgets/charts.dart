import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../data/local/database.dart';
import '../../data/repositories/budget_repository.dart';
import '../../logic/budget_providers.dart';

const _palette = [
  Color(0xFF2F6690),
  Color(0xFFEF8354),
  Color(0xFF5B8E7D),
  Color(0xFFB38B59),
  Color(0xFF7A6C93),
  Color(0xFFCC6B49),
  Color(0xFF3D6D9C),
];

const categoryColors = {
  'monthly': Color(0xFFEF8354),
  'special': Color(0xFF5B8E7D),
  'travel': Color(0xFF3D6D9C),
  'savings': Color(0xFFB38B59),
};

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: surfaceCardColor(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// Pie chart of spending by subcategory, in TND-converted amounts.
class SpendingPieChart extends ConsumerWidget {
  const SpendingPieChart({required this.items, super.key});

  final List<BudgetTransaction> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currency = ref.watch(appCurrencyProvider);
    final totals = <String, int>{};
    for (final item in items) {
      final label = subcategoryLabel(l10n, item.subcategory?.trim());
      totals[label] = (totals[label] ?? 0) + item.convertedAmountMinor;
    }
    final total = totals.values.fold<int>(0, (sum, value) => sum + value);
    if (totals.isEmpty || total <= 0) return const SizedBox.shrink();
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return _ChartCard(
      title: l10n.spendingByCategory,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 190,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 34,
                sections: [
                  for (var index = 0; index < entries.length; index++)
                    PieChartSectionData(
                      color: _palette[index % _palette.length],
                      value: entries[index].value.toDouble(),
                      title:
                          '${(entries[index].value * 100 / total).round()}%',
                      radius: 64,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              for (var index = 0; index < entries.length; index++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      color: _palette[index % _palette.length],
                    ),
                    const SizedBox(width: 5),
                    Text(
                        '${entries[index].key} ${formatAmount(entries[index].value, currency)}'),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bar chart of a month's spending per week (spec §6 — bar chart by week).
class WeeklySpendingBarChart extends ConsumerWidget {
  const WeeklySpendingBarChart({required this.items, super.key});

  final List<BudgetTransaction> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final currency = ref.watch(appCurrencyProvider);
    final weeks = List<int>.filled(5, 0);
    for (final item in items) {
      weeks[weekOfMonthIndex(item.date)] += item.convertedAmountMinor;
    }
    final maximum = weeks.fold<int>(0, (max, v) => v > max ? v : max);
    if (maximum <= 0) return const SizedBox.shrink();
    final barColor = Theme.of(context).colorScheme.primary;

    return _ChartCard(
      title: l10n.spendingByWeek,
      child: SizedBox(
        height: 180,
        child: BarChart(
          BarChartData(
            maxY: maximum * 1.2,
            barGroups: [
              for (var index = 0; index < weeks.length; index++)
                BarChartGroupData(
                  x: index,
                  barRods: [
                    BarChartRodData(
                      toY: weeks[index].toDouble(),
                      color: barColor,
                      width: 22,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
            ],
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, _, rod, __) => BarTooltipItem(
                  formatAmount(rod.toY.round(), currency),
                  const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(l10n.weekShort(value.toInt() + 1),
                        style: const TextStyle(fontSize: 11)),
                  ),
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: false),
          ),
        ),
      ),
    );
  }
}

/// Six-month trend comparing spend across categories (spec §6, Home).
class SixMonthTrendChart extends StatelessWidget {
  const SixMonthTrendChart({required this.points, super.key});

  final List<TrendPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final maximum = points
        .expand((point) => point.totals.values)
        .fold<int>(0, (max, value) => value > max ? value : max);
    return _ChartCard(
      title: l10n.sixMonthTrend,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maximum == 0 ? 1 : maximum.toDouble() * 1.2,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.round();
                        if (index < 0 || index >= points.length) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          shortMonthLabel(context, points[index].month.month),
                          style: const TextStyle(fontSize: 10),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  for (final type in categoryColors.keys)
                    LineChartBarData(
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: categoryColors[type],
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      spots: [
                        for (var index = 0; index < points.length; index++)
                          FlSpot(
                            index.toDouble(),
                            (points[index].totals[type] ?? 0).toDouble(),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (final entry in categoryColors.entries)
                Text(
                  categoryLabel(l10n, entry.key),
                  style: TextStyle(
                    color: entry.value,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
