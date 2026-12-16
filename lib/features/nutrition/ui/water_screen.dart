import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/storage/storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../onboarding_profile/profile_state.dart';
import '../nutrition_state.dart';
import '../../../core/i18n/i18n.dart';

class WaterScreen extends ConsumerWidget {
  const WaterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final water = ref.watch(waterProvider);
    final today = water[dayKey(DateTime.now())] ?? 0;
    final goal = ref.watch(targetsProvider)?.waterMl ?? 2500;
    final text = Theme.of(context).textTheme;
    final notifier = ref.read(waterProvider.notifier);

    final days = [for (var i = 6; i >= 0; i--) dateOnly(DateTime.now()).subtract(Duration(days: i))];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Water'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  ProgressRing(
                    value: goal <= 0 ? 0 : today / goal,
                    size: 190,
                    strokeWidth: 16,
                    color: AppColors.water,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.water_drop, color: AppColors.water, size: 30),
                        Text('${(today / 1000).toStringAsFixed(2)} L',
                            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                        Text('of ${(goal / 1000).toStringAsFixed(2)} L', style: text.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final ml in [150, 250, 500])
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
                          onPressed: () => notifier.add(DateTime.now(), ml),
                          icon: const Icon(Icons.add),
                          label: Text('$ml ml'),
                        ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(100, 44)),
                        onPressed: today == 0
                            ? null
                            : () => notifier.add(DateTime.now(), -250),
                        icon: const Icon(Icons.undo),
                        label: const Text('Undo 250'),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => _custom(context, notifier),
                    child: Text(context.tr('Add custom amount')),
                  ),
                ],
              ),
            ),
          ),
          SectionTitle(context.tr('Last 7 days')),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
              child: SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    maxY: [goal.toDouble(), ...days.map((d) => (water[dayKey(d)] ?? 0).toDouble())]
                            .reduce((a, b) => a > b ? a : b) *
                        1.15,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: const AxisTitles(),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) => Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(DateFormat('E').format(days[v.toInt()]),
                                style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                      ),
                    ),
                    extraLinesData: ExtraLinesData(horizontalLines: [
                      HorizontalLine(
                          y: goal.toDouble(),
                          color: AppColors.emerald,
                          strokeWidth: 1.5,
                          dashArray: [6, 4]),
                    ]),
                    barGroups: [
                      for (var i = 0; i < days.length; i++)
                        BarChartGroupData(x: i, barRods: [
                          BarChartRodData(
                            toY: (water[dayKey(days[i])] ?? 0).toDouble(),
                            width: 18,
                            color: AppColors.water,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _custom(BuildContext context, WaterNotifier n) async {
    final c = TextEditingController();
    final ml = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('Add water (ml)')),
        content: TextField(
            controller: c, keyboardType: TextInputType.number, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Cancel'))),
          TextButton(
            onPressed: () {
              final v = parseNum(c.text)?.round();
              if (v != null && v > 0 && v <= 5000) Navigator.pop(ctx, v);
            },
            child: Text(context.tr('Add')),
          ),
        ],
      ),
    );
    c.dispose();
    if (ml != null) await n.add(DateTime.now(), ml);
  }
}
