import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../heart_rate_state.dart';
import '../ppg.dart';
import 'heart_rate_measure_screen.dart';
import '../../../core/i18n/i18n.dart';

/// Heart rate home: measure button, resting-rate trend and history.
class HeartRateScreen extends ConsumerWidget {
  const HeartRateScreen({super.key});

  Future<void> _measure(BuildContext context, WidgetRef ref) async {
    final n = ref.read(heartRateReadingsProvider.notifier);
    if (!n.disclaimerAccepted) {
      final ok = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.info_outline, color: Colors.amber, size: 36),
          title: const Text('Before you measure'),
          content: const Text(
              'Heart rate from the camera is a wellness estimate. It is not a medical device, can be wrong, '
              'and must not be used to diagnose or treat anything.\n\n'
              'If you feel unwell, or a reading worries you, see a doctor.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('Cancel'))),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true), child: const Text('I understand')),
          ],
        ),
      );
      if (ok != true) return;
      await n.acceptDisclaimer();
    }
    if (!context.mounted) return;
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const HeartRateMeasureScreen()));
    if (saved == true && context.mounted) toast(context, 'Reading saved');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readings = ref.watch(heartRateReadingsProvider);
    final latest = readings.isEmpty ? null : readings.last;
    final avg7 = ref.watch(restingHeartRateProvider(7));
    final text = Theme.of(context).textTheme;
    final resting = readings.where((r) => r.resting).toList();
    final chartData = resting.length > 30 ? resting.sublist(resting.length - 30) : resting;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Heart rate'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _measure(context, ref),
        icon: const Icon(Icons.favorite),
        label: Text(context.tr('Measure')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          const HeartRateDisclaimer(),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _stat(text, latest == null ? '--' : '${latest.bpm}', 'Last (bpm)'),
                  _stat(text, avg7 == null ? '--' : avg7.round().toString(), 'Resting avg, 7 days'),
                  _stat(text, '${readings.length}', 'Readings'),
                ],
              ),
            ),
          ),
          const SectionTitle('Resting heart rate trend'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
              child: SizedBox(
                height: 190,
                child: chartData.length < 2
                    ? const Center(
                        child: Text('Save two or more resting readings to see a trend.',
                            textAlign: TextAlign.center))
                    : _trend(chartData),
              ),
            ),
          ),
          SectionTitle(context.tr('History')),
          if (readings.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No readings yet. Tap Measure and cover the camera with your fingertip.'),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final r in readings.reversed.take(60))
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.fat.withValues(alpha: 0.16),
                        child: const Icon(Icons.favorite, color: AppColors.fat, size: 20),
                      ),
                      title: Text('${r.bpm} bpm'),
                      subtitle: Text(
                          '${DateFormat('d MMM, h:mm a').format(r.time)}  -  '
                          '${r.resting ? 'resting' : 'not resting'}  -  ${Ppg.confidenceLabel(r.confidence)}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: context.tr('Delete'),
                        onPressed: () => ref.read(heartRateReadingsProvider.notifier).remove(r.id),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _stat(TextTheme t, String v, String l) => Column(
        children: [
          Text(v, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          Text(l, style: t.bodySmall, textAlign: TextAlign.center),
        ],
      );

  Widget _trend(List<HeartRateReading> data) {
    final spots = [for (var i = 0; i < data.length; i++) FlSpot(i.toDouble(), data[i].bpm.toDouble())];
    final ys = data.map((e) => e.bpm);
    final minY = (ys.reduce((a, b) => a < b ? a : b) - 5).toDouble();
    final maxY = (ys.reduce((a, b) => a > b ? a : b) + 5).toDouble();
    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (v, _) =>
                  Text(v.toStringAsFixed(0), style: const TextStyle(fontSize: 11)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: (data.length / 4).ceilToDouble().clamp(1, 100),
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= data.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(DateFormat('d MMM').format(data[i].time),
                      style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        // Typical adult resting range, for reference.
        rangeAnnotations: RangeAnnotations(horizontalRangeAnnotations: [
          HorizontalRangeAnnotation(
              y1: 60, y2: 100, color: AppColors.emerald.withValues(alpha: 0.08)),
        ]),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.fat,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: AppColors.fat.withValues(alpha: 0.12)),
          ),
        ],
      ),
    );
  }
}
