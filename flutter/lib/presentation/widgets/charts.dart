import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../data/local/database.dart';
import '../../data/repositories/budget_repository.dart';
import '../../logic/budget_providers.dart';
import 'ui_kit.dart';

/// Category accents used by the trend chart legend.
const categoryColors = {
  'monthly': AppColors.monthly,
  'special': AppColors.special,
  'travel': AppColors.travel,
  'savings': AppColors.savings,
};

const _chartAnimation = Duration(milliseconds: 450);

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The trailing control drops under the title on narrow cards.
          LayoutBuilder(builder: (context, constraints) {
            final titleText = Text(title, style: context.text.titleSmall);
            if (trailing == null) return titleText;
            if (constraints.maxWidth < 280) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleText,
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(width: double.infinity, child: trailing),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: titleText),
                trailing!,
              ],
            );
          }),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// Spending grouped by subcategory, largest first.
List<MapEntry<String?, int>> spendingByCategory(List<BudgetTransaction> items) {
  final totals = <String?, int>{};
  for (final item in items) {
    final key = item.subcategory?.trim();
    final normalized = key == null || key.isEmpty ? null : key;
    totals[normalized] = (totals[normalized] ?? 0) + item.convertedAmountMinor;
  }
  return totals.entries.where((e) => e.value > 0).toList()
    ..sort((a, b) => b.value.compareTo(a.value));
}

Color _seriesColor(String? subcategory, int index) {
  final named = subcategoryColor(subcategory);
  return named == AppColors.primary && subcategory != 'Rent / Housing'
      ? AppColors.chart[index % AppColors.chart.length]
      : named;
}

/// Donut of spending by subcategory with a ranked legend.
/// Spending per week of the month (days 1-7, 8-14, 15-21, 22-28, 29+).
List<int> spendingByWeek(List<BudgetTransaction> items) {
  final weeks = List<int>.filled(5, 0);
  for (final item in items) {
    weeks[weekOfMonthIndex(item.date)] += item.convertedAmountMinor;
  }
  return weeks;
}

class SpendingPieChart extends ConsumerWidget {
  const SpendingPieChart(
      {required this.items, this.embedded = false, super.key});

  final List<BudgetTransaction> items;

  /// When true, renders without its own card (inside another card).
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currency = ref.watch(appCurrencyProvider);
    final entries = spendingByCategory(items);
    final total = entries.fold<int>(0, (sum, e) => sum + e.value);
    if (entries.isEmpty || total <= 0) return const SizedBox.shrink();
    final palette = context.palette;

    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 132,
          height: 132,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 44,
                  startDegreeOffset: -90,
                  sections: [
                    for (var i = 0; i < entries.length; i++)
                      PieChartSectionData(
                        color: _seriesColor(entries[i].key, i),
                        value: entries[i].value.toDouble(),
                        title: '',
                        radius: 20,
                      ),
                  ],
                ),
                duration: _chartAnimation,
              ),
              SizedBox(
                width: 80,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(formatAmount(total, currency, whole: true).split(' ').first,
                          style: context.text.titleSmall
                              ?.copyWith(fontFeatures: AppTypography.tabular)),
                      Text(currency, style: context.text.labelSmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < entries.length && i < 6; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _seriesColor(entries[i].key, i),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          subcategoryLabel(l10n, entries[i].key),
                          style: context.text.bodySmall
                              ?.copyWith(color: palette.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${(entries[i].value * 100 / total).round()}%',
                        style: context.text.labelMedium?.copyWith(
                            color: palette.textPrimary,
                            fontFeatures: AppTypography.tabular),
                      ),
                    ],
                  ),
                ),
              if (entries.length > 6)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('+${entries.length - 6}',
                      style: context.text.labelSmall),
                ),
            ],
          ),
        ),
      ],
    );

    if (embedded) return body;
    return _ChartCard(title: l10n.spendingByCategory, child: body);
  }
}

/// Bar chart of a month's spending per week (spec §6 — bar chart by week).
class WeeklySpendingBarChart extends ConsumerWidget {
  const WeeklySpendingBarChart(
      {required this.items, this.embedded = false, super.key});

  final List<BudgetTransaction> items;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final currency = ref.watch(appCurrencyProvider);
    final weeks = spendingByWeek(items);
    final maximum = weeks.fold<int>(0, (max, v) => v > max ? v : max);
    if (maximum <= 0) return const SizedBox.shrink();
    final primary = context.colors.primary;
    final palette = context.palette;

    final chart = SizedBox(
      height: 160,
      child: BarChart(
        BarChartData(
          maxY: maximum * 1.15,
          alignment: BarChartAlignment.spaceAround,
          barGroups: [
            for (var index = 0; index < weeks.length; index++)
              BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: weeks[index].toDouble(),
                    color: weeks[index] == maximum
                        ? primary
                        : primary.withAlpha(110),
                    width: 26,
                    borderRadius: BorderRadius.circular(8),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: maximum * 1.15,
                      color: palette.surfaceAlt,
                    ),
                  ),
                ],
              ),
          ],
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => context.colors.inverseSurface,
              tooltipRoundedRadius: AppRadius.sm,
              getTooltipItem: (group, _, rod, __) => BarTooltipItem(
                formatAmount(rod.toY.round(), currency),
                TextStyle(
                  color: context.colors.onInverseSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFamily: AppTypography.fontFamily,
                ),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                getTitlesWidget: (value, meta) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(l10n.weekShort(value.toInt() + 1),
                      style: context.text.labelSmall),
                ),
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
        ),
        duration: _chartAnimation,
      ),
    );

    if (embedded) return chart;
    return _ChartCard(title: l10n.spendingByWeek, child: chart);
  }
}

/// Category / week analytics in one compact card with a toggle.
class SpendingAnalyticsCard extends StatefulWidget {
  const SpendingAnalyticsCard({required this.items, super.key});

  final List<BudgetTransaction> items;

  @override
  State<SpendingAnalyticsCard> createState() => _SpendingAnalyticsCardState();
}

class _SpendingAnalyticsCardState extends State<SpendingAnalyticsCard> {
  bool _byWeek = false;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    return _ChartCard(
      title: l10n.analytics,
      trailing: SegmentedButton<bool>(
        showSelectedIcon: false,
        style: const ButtonStyle(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        segments: [
          ButtonSegment(value: false, label: Text(l10n.byCategory)),
          ButtonSegment(value: true, label: Text(l10n.byWeek)),
        ],
        selected: {_byWeek},
        onSelectionChanged: (s) => setState(() => _byWeek = s.first),
      ),
      child: AnimatedSwitcher(
        duration: AppMotion.medium,
        child: _byWeek
            ? WeeklySpendingBarChart(
                key: const ValueKey('week'),
                items: widget.items,
                embedded: true)
            : SpendingPieChart(
                key: const ValueKey('cat'),
                items: widget.items,
                embedded: true),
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
    final palette = context.palette;
    final maximum = points
        .expand((point) => point.totals.values)
        .fold<int>(0, (max, value) => value > max ? value : max);
    final maxY = maximum == 0 ? 1.0 : maximum.toDouble() * 1.2;
    return _ChartCard(
      title: l10n.sixMonthTrend,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: palette.border,
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        final index = value.round();
                        if (index < 0 || index >= points.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            shortMonthLabel(context, points[index].month.month),
                            style: context.text.labelSmall,
                          ),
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
                      barWidth: type == 'monthly' ? 3 : 2,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: type == 'monthly',
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            categoryColors[type]!.withAlpha(50),
                            categoryColors[type]!.withAlpha(0),
                          ],
                        ),
                      ),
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
              duration: _chartAnimation,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              for (final entry in categoryColors.entries)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: entry.value, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(categoryLabel(l10n, entry.key),
                        style: context.text.labelMedium),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
