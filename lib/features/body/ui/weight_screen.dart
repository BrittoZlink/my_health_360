import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/storage/storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/units/units.dart';
import '../../../core/widgets/widgets.dart';
import '../../onboarding_profile/profile_state.dart';
import '../body_state.dart';
import '../../../core/i18n/i18n.dart';

class WeightScreen extends ConsumerWidget {
  const WeightScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(weightProvider);
    final profile = ref.watch(profileProvider);
    final units = ref.watch(unitsProvider);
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
      appBar: AppBar(title: Text(context.tr('Weight & body'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addDialog(context, ref, current, units),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Log weight')),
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
                      _stat(text, 'Current', current == null ? '-' : units.formatWeight(current)),
                      _stat(text, 'Start', start == null ? '-' : units.formatWeight(start)),
                      _stat(text, 'Goal', goal == null ? '-' : units.formatWeight(goal)),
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
          SectionTitle(context.tr('Trend')),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 20, 20, 12),
              child: SizedBox(
                height: 220,
                child: recent.length < 2
                    ? Center(child: Text(context.tr('Log at least two weights to see a trend')))
                    : _chart(recent, units),
              ),
            ),
          ),
          SectionTitle(context.tr('History')),
          if (entries.isEmpty)
            Card(
                child: Padding(padding: EdgeInsets.all(16), child: Text(context.tr('No weight logged yet'))))
          else
            Card(
              child: Column(
                children: [
                  for (final e in entries.reversed.take(30))
                    ListTile(
                      title: Text(units.formatWeight(e.kg),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text([
                        DateFormat('d MMM yyyy').format(DateTime.parse(e.date)),
                        if (e.waist != null) 'Waist ${units.formatLength(e.waist!)}',
                        if (e.chest != null) 'Chest ${units.formatLength(e.chest!)}',
                        if (e.hip != null) 'Hip ${units.formatLength(e.hip!)}',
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

  Widget _chart(List<WeightEntry> data, Units units) {
    final spots = [
      for (var i = 0; i < data.length; i++) FlSpot(i.toDouble(), units.weightValue(data[i].kg)),
    ];
    final ys = spots.map((s) => s.y);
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

  double? _cm(Units u, double? typed) => typed == null ? null : u.lengthToCm(typed);

  Future<void> _addDialog(BuildContext context, WidgetRef ref, double? current, Units units) async {
    final kg = TextEditingController(
        text: current == null ? '' : units.weightValue(current).toStringAsFixed(1));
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
          title: Text(context.tr('Log weight')),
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
                  field(kg, 'Weight (${units.weightLabel})', required: true),
                  const SizedBox(height: 10),
                  field(waist, 'Waist (${units.lengthLabel}, optional)'),
                  const SizedBox(height: 10),
                  field(chest, 'Chest (${units.lengthLabel}, optional)'),
                  const SizedBox(height: 10),
                  field(hip, 'Hip (${units.lengthLabel}, optional)'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Cancel'))),
            TextButton(
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                await ref.read(weightProvider.notifier).add(
                      day,
                      units.weightToKg(parseNum(kg.text)!),
                      waist: _cm(units, parseNum(waist.text)),
                      chest: _cm(units, parseNum(chest.text)),
                      hip: _cm(units, parseNum(hip.text)),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(context.tr('Save')),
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
