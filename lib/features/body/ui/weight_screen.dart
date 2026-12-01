import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/storage/storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../onboarding_profile/profile_state.dart';
import '../body_state.dart';

class WeightScreen extends ConsumerWidget {
  const WeightScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(weightProvider);
    final profile = ref.watch(profileProvider);
    final text = Theme.of(context).textTheme;
    final current = entries.isNotEmpty ? entries.last.kg : profile?.weightKg;
    final start = entries.isNotEmpty ? entries.first.kg : profile?.weightKg;
    final goal = profile?.goalWeightKg;

    double? progress;
    if (current != null && start != null && goal != null && (start - goal).abs() > 0.1) {
      progress = ((start - current) / (start - goal)).clamp(0, 1).toDouble();
    }
    final recent = entries.length > 30 ? entries.sublist(entries.length - 30) : entries;

    return Scaffold(
      appBar: AppBar(title: const Text('Weight & body')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addDialog(context, ref, current),
        icon: const Icon(Icons.add),
        label: const Text('Log weight'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _stat(text, 'Current', current == null ? '-' : '${current.toStringAsFixed(1)} kg'),
                      _stat(text, 'Start', start == null ? '-' : '${start.toStringAsFixed(1)} kg'),
                      _stat(text, 'Goal', goal == null ? '-' : '${goal.toStringAsFixed(1)} kg'),
                    ],
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 10,
                        color: AppColors.emerald,
                        backgroundColor: AppColors.emerald.withValues(alpha: 0.18),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('${(progress * 100).round()}% of the way to your goal',
                        style: text.bodySmall),
                  ],
                ],
              ),
            ),
          ),
          const SectionTitle('Trend'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 20, 20, 12),
              child: SizedBox(
                height: 220,
                child: recent.length < 2
                    ? const Center(child: Text('Log at least two weights to see a trend'))
                    : _chart(recent),
              ),
            ),
          ),
          const SectionTitle('History'),
          if (entries.isEmpty)
            const Card(
                child: Padding(padding: EdgeInsets.all(16), child: Text('No weight logged yet')))
          else
            Card(
              child: Column(
                children: [
                  for (final e in entries.reversed.take(30))
                    ListTile(
                      title: Text('${e.kg.toStringAsFixed(1)} kg',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text([
                        DateFormat('d MMM yyyy').format(DateTime.parse(e.date)),
                        if (e.waist != null) 'Waist ${e.waist!.toStringAsFixed(0)} cm',
                        if (e.chest != null) 'Chest ${e.chest!.toStringAsFixed(0)} cm',
                        if (e.hip != null) 'Hip ${e.hip!.toStringAsFixed(0)} cm',
                      ].join('  -  ')),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => ref.read(weightProvider.notifier).remove(e.id),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _stat(TextTheme t, String l, String v) => Column(children: [
        Text(v, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        Text(l, style: t.bodySmall),
      ]);

  Widget _chart(List<WeightEntry> data) {
    final spots = [
      for (var i = 0; i < data.length; i++) FlSpot(i.toDouble(), data[i].kg),
    ];
    final ys = data.map((e) => e.kg);
    final minY = ys.reduce((a, b) => a < b ? a : b) - 1;
    final maxY = ys.reduce((a, b) => a > b ? a : b) + 1;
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
              reservedSize: 40,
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
                  child: Text(DateFormat('d MMM').format(DateTime.parse(data[i].date)),
                      style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.emerald,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.emerald.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addDialog(BuildContext context, WidgetRef ref, double? current) async {
    final kg = TextEditingController(text: current?.toStringAsFixed(1) ?? '');
    final waist = TextEditingController();
    final chest = TextEditingController();
    final hip = TextEditingController();
    final form = GlobalKey<FormState>();
    var day = dateOnly(DateTime.now());

    Widget field(TextEditingController c, String l, {bool required = false}) => TextFormField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: l),
          validator: (v) {
            if ((v ?? '').trim().isEmpty) return required ? 'Required' : null;
            final n = parseNum(v);
            return (n == null || n <= 0) ? 'Invalid' : null;
          },
        );

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Log weight'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: day,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (d != null) setS(() => day = dateOnly(d));
                    },
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(friendlyDay(day)),
                  ),
                  const SizedBox(height: 12),
                  field(kg, 'Weight (kg)', required: true),
                  const SizedBox(height: 10),
                  field(waist, 'Waist (cm, optional)'),
                  const SizedBox(height: 10),
                  field(chest, 'Chest (cm, optional)'),
                  const SizedBox(height: 10),
                  field(hip, 'Hip (cm, optional)'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                await ref.read(weightProvider.notifier).add(
                      day,
                      parseNum(kg.text)!,
                      waist: parseNum(waist.text),
                      chest: parseNum(chest.text),
                      hip: parseNum(hip.text),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    for (final c in [kg, waist, chest, hip]) {
      c.dispose();
    }
  }
}
