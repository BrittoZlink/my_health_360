import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/storage/storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../onboarding_profile/profile_state.dart';
import '../sleep_state.dart';
import '../../../core/i18n/i18n.dart';

String formatMinutes(int m) => '${m ~/ 60}h ${(m % 60).toString().padLeft(2, '0')}m';

class SleepScreen extends ConsumerWidget {
  const SleepScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(sleepProvider);
    final goal = ref.watch(sleepGoalProvider);
    final last = entries.isEmpty ? null : entries.last;
    final text = Theme.of(context).textTheme;
    final days = [for (var i = 6; i >= 0; i--) dateOnly(DateTime.now()).subtract(Duration(days: i))];
    final byDay = {for (final e in entries) e.date: e};
    final week = days.map((d) => byDay[dayKey(d)]?.minutes ?? 0).toList();
    final logged = week.where((m) => m > 0).toList();
    final avg = logged.isEmpty ? 0 : logged.reduce((a, b) => a + b) ~/ logged.length;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Sleep'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addDialog(context, ref),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Log sleep')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  ProgressRing(
                    value: last == null || goal <= 0 ? 0 : last.minutes / goal,
                    size: 120,
                    strokeWidth: 12,
                    color: AppColors.sleep,
                    child: const Icon(Icons.bedtime, color: AppColors.sleep, size: 34),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: last == null
                        ? const Text('Log last night\'s sleep to get started')
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(formatMinutes(last.minutes),
                                  style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                              Text('Goal ${formatMinutes(goal)}', style: text.bodySmall),
                              const SizedBox(height: 6),
                              Text(
                                '${DateFormat.jm().format(last.bedtime)} - ${DateFormat.jm().format(last.wake)}',
                                style: text.bodyMedium,
                              ),
                              Row(children: [
                                for (var i = 1; i <= 5; i++)
                                  Icon(i <= last.quality ? Icons.star : Icons.star_border,
                                      size: 18, color: Colors.amber),
                              ]),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
          SectionTitle(context.tr('This week'),
              trailing: Text(avg == 0 ? '' : 'Avg ${formatMinutes(avg)}', style: text.bodySmall)),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
              child: SizedBox(
                height: 190,
                child: BarChart(
                  BarChartData(
                    maxY: ([goal, ...week].reduce((a, b) => a > b ? a : b) * 1.15) / 60,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          interval: 2,
                          getTitlesWidget: (v, _) =>
                              Text('${v.toInt()}h', style: const TextStyle(fontSize: 10)),
                        ),
                      ),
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
                          y: goal / 60,
                          color: AppColors.emerald,
                          strokeWidth: 1.5,
                          dashArray: [6, 4]),
                    ]),
                    barGroups: [
                      for (var i = 0; i < days.length; i++)
                        BarChartGroupData(x: i, barRods: [
                          BarChartRodData(
                            toY: week[i] / 60,
                            width: 18,
                            color: AppColors.sleep,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SectionTitle(context.tr('History')),
          if (entries.isEmpty)
            Card(child: Padding(padding: EdgeInsets.all(16), child: Text(context.tr('No sleep logged yet'))))
          else
            Card(
              child: Column(
                children: [
                  for (final e in entries.reversed.take(30))
                    ListTile(
                      title: Text(formatMinutes(e.minutes),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          '${DateFormat('EEE, d MMM').format(DateTime.parse(e.date))}  -  '
                          '${DateFormat.jm().format(e.bedtime)} to ${DateFormat.jm().format(e.wake)}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => ref.read(sleepProvider.notifier).remove(e.id),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addDialog(BuildContext context, WidgetRef ref) async {
    var bed = const TimeOfDay(hour: 23, minute: 0);
    var wake = const TimeOfDay(hour: 6, minute: 30);
    var day = dateOnly(DateTime.now());
    var quality = 4;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(context.tr('Log sleep')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: const Text('Woke up on'),
                trailing: Text(friendlyDay(day)),
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: day,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (d != null) setS(() => day = dateOnly(d));
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.bedtime_outlined),
                title: Text(context.tr('Bedtime')),
                trailing: Text(bed.format(ctx)),
                onTap: () async {
                  final t = await showTimePicker(context: ctx, initialTime: bed);
                  if (t != null) setS(() => bed = t);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.wb_sunny_outlined),
                title: Text(context.tr('Wake up')),
                trailing: Text(wake.format(ctx)),
                onTap: () async {
                  final t = await showTimePicker(context: ctx, initialTime: wake);
                  if (t != null) setS(() => wake = t);
                },
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setS(() => quality = i),
                      icon: Icon(i <= quality ? Icons.star : Icons.star_border,
                          color: Colors.amber),
                    ),
                ],
              ),
              Text(context.tr('Sleep quality'), style: TextStyle(fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Cancel'))),
            TextButton(
              onPressed: () async {
                await ref.read(sleepProvider.notifier).add(
                      wakeDay: day,
                      bedHour: bed.hour,
                      bedMinute: bed.minute,
                      wakeHour: wake.hour,
                      wakeMinute: wake.minute,
                      quality: quality,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(context.tr('Save')),
            ),
          ],
        ),
      ),
    );
  }
}
