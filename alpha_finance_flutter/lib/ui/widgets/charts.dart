import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/money.dart';
import '../theme.dart';

class CategoryFlDonut extends StatelessWidget {
  final Map<String, Money> data;
  final bool masked;
  final ValueChanged<String>? onCategorySelected;

  const CategoryFlDonut({
    super.key, required this.data, required this.masked, this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.take(6).toList();
    if (entries.isEmpty) {
      return const SizedBox(
        height: 120,
        child: Center(child: Text('No expense data yet')),
      );
    }
    final total = entries.fold<int>(0, (s, e) => s + e.value.paise).clamp(1, 1 << 60);

    return Row(
      children: [
        SizedBox(
          width: 148,
          height: 148,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(touchCallback: (event, response) {
                    final index = response?.touchedSection?.touchedSectionIndex;
                    if (event is FlTapUpEvent && index != null && index >= 0 && index < entries.length) {
                      onCategorySelected?.call(entries[index].key);
                    }
                  }),
                  sectionsSpace: 2,
                  centerSpaceRadius: 42,
                  sections: [
                    for (var i = 0; i < entries.length; i++)
                      PieChartSectionData(
                        value: entries[i].value.rupees,
                        color: AlphaTheme.chartPalette[i % AlphaTheme.chartPalette.length],
                        radius: 24,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('TOTAL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                  Text(Money(total).formatCompact(masked: masked), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < entries.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AlphaTheme.chartPalette[i % AlphaTheme.chartPalette.length],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: Text(entries[i].key, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                      Text(
                        masked ? '•••' : '${((entries[i].value.paise / total) * 100).round()}%',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class MonthlyIncomeExpenseFlBar extends StatelessWidget {
  final List<(String label, Money income, Money expense)> bars;

  const MonthlyIncomeExpenseFlBar({super.key, required this.bars});

  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) return const SizedBox(height: 140, child: Center(child: Text('No monthly data')));
    return SizedBox(
      height: 190,
      child: BarChart(
        BarChartData(
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final idx = v.toInt();
                  if (idx < 0 || idx >= bars.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(bars[idx].$1, style: const TextStyle(fontSize: 11)),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < bars.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: [
                  BarChartRodData(toY: bars[i].$2.rupees, color: AlphaTheme.incomeTeal, width: 10, borderRadius: BorderRadius.circular(4)),
                  BarChartRodData(toY: bars[i].$3.rupees, color: AlphaTheme.coral, width: 10, borderRadius: BorderRadius.circular(4)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class SavingsTrendFlLine extends StatelessWidget {
  final List<double> values;

  const SavingsTrendFlLine({super.key, required this.values});

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox(height: 80, child: Center(child: Text('More months needed')));
    return SizedBox(
      height: 120,
      child: LineChart(
        LineChartData(
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          lineBarsData: [
            LineChartBarData(
              isCurved: true,
              color: AlphaTheme.incomeTeal,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(show: true, color: AlphaTheme.incomeTeal.withValues(alpha: 0.14)),
              spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i])],
            ),
          ],
        ),
      ),
    );
  }
}

class SpendingHeatmapGrid extends StatelessWidget {
  final Map<String, Money> byIsoDay; // yyyy-MM-dd
  const SpendingHeatmapGrid({super.key, required this.byIsoDay});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(28, (i) => today.subtract(Duration(days: 27 - i)));
    String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final maxP = days.map((d) => byIsoDay[key(d)]?.paise ?? 0).fold<int>(1, (a, b) => a > b ? a : b);
    final base = Theme.of(context).colorScheme.primary;
    final empty = Theme.of(context).colorScheme.surfaceContainerHighest;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        crossAxisSpacing: 5,
        mainAxisSpacing: 5,
        childAspectRatio: 1.25,
      ),
      itemCount: days.length,
      itemBuilder: (_, idx) {
        final d = days[idx];
        final spent = byIsoDay[key(d)]?.paise ?? 0;
        final intensity = spent == 0 ? 0.0 : (spent / maxP).clamp(0.2, 1.0);
        return Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: spent == 0 ? empty : base.withValues(alpha: intensity),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '${d.day}',
            style: TextStyle(fontSize: 10, color: intensity > 0.55 ? Colors.white : null),
          ),
        );
      },
    );
  }
}
