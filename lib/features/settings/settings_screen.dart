import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../core/i18n/i18n.dart';
import '../../core/storage/storage.dart';
import '../../core/units/units.dart';
import '../../core/widgets/widgets.dart';
import '../activity/ui/tracking_settings_tiles.dart';
import '../dashboard_reports/report_data.dart';
import '../nutrition/nutrition_state.dart';
import '../onboarding_profile/profile_state.dart';
import '../reminders/reminders_state.dart';
import '../reminders/ui/reminders_screen.dart';
import 'data_export.dart';

/// Language, units, theme, goals, reminders, export and backup.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeModeProvider);
    final lang = ref.watch(languageProvider);
    final units = ref.watch(unitsProvider);
    final stepGoal = ref.watch(stepGoalProvider);
    final sleepGoal = ref.watch(sleepGoalProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          SectionTitle(context.tr('Language')),
          Card(
            child: ListTile(
              leading: const Icon(Icons.translate),
              title: Text(context.tr('Language')),
              trailing: DropdownButton<AppLang>(
                value: lang,
                underline: const SizedBox.shrink(),
                items: [
                  for (final l in AppLang.values) DropdownMenuItem(value: l, child: Text(l.label)),
                ],
                onChanged: (l) {
                  if (l != null) ref.read(languageProvider.notifier).set(l);
                },
              ),
            ),
          ),
          SectionTitle(context.tr('Units')),
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.monitor_weight_outlined),
                title: Text(context.tr('Weight unit')),
                trailing: SegmentedButton<WeightUnit>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
                    ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
                  ],
                  selected: {units.weight},
                  onSelectionChanged: (s) => ref.read(unitsProvider.notifier).setWeight(s.first),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.height),
                title: Text(context.tr('Height unit')),
                trailing: SegmentedButton<HeightUnit>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: HeightUnit.cm, label: Text('cm')),
                    ButtonSegment(value: HeightUnit.ftIn, label: Text('ft/in')),
                  ],
                  selected: {units.height},
                  onSelectionChanged: (s) => ref.read(unitsProvider.notifier).setHeight(s.first),
                ),
              ),
            ]),
          ),
          SectionTitle(context.tr('Settings')),
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.brightness_6_outlined),
                title: Text(context.tr('Theme')),
                trailing: DropdownButton<ThemeMode>(
                  value: theme,
                  underline: const SizedBox.shrink(),
                  items: [
                    DropdownMenuItem(value: ThemeMode.system, child: Text(context.tr('System'))),
                    DropdownMenuItem(value: ThemeMode.light, child: Text(context.tr('Light'))),
                    DropdownMenuItem(value: ThemeMode.dark, child: Text(context.tr('Dark'))),
                  ],
                  onChanged: (m) {
                    if (m != null) ref.read(themeModeProvider.notifier).set(m);
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.directions_walk),
                title: Text(context.tr('Daily step goal')),
                trailing: Text('$stepGoal'),
                onTap: () => _pickNumber(context,
                    title: 'Daily step goal',
                    initial: stepGoal,
                    min: 1000,
                    max: 50000,
                    onSave: ref.read(stepGoalProvider.notifier).set),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.bedtime_outlined),
                title: Text(context.tr('Sleep goal')),
                trailing: Text('${(sleepGoal / 60).toStringAsFixed(1)} h'),
                onTap: () => _pickNumber(context,
                    title: 'Sleep goal (hours)',
                    initial: (sleepGoal / 60).round(),
                    min: 4,
                    max: 12,
                    onSave: (h) => ref.read(sleepGoalProvider.notifier).set(h * 60)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(context.tr('Reminders')),
                subtitle: Text(() {
                  final r = ref.watch(remindersProvider);
                  return r.allPaused ? 'Paused' : (r.anyEnabled ? 'On' : 'Off');
                }()),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const RemindersScreen())),
              ),
            ]),
          ),
          SectionTitle(context.tr('Steps and GPS')),
          const Card(
            child: Column(children: [
              StepIntervalTile(),
              Divider(height: 1),
              GpsIntervalTile(),
              StepNotificationTile(),
            ]),
          ),
          SectionTitle(context.tr('Export and backup')),
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.table_chart_outlined),
                title: Text(context.tr('Export daily summary (CSV)')),
                subtitle: const Text('Calories, macros, water, steps, sleep, weight for each day'),
                onTap: () => _guard(context, () async {
                  final stats = ref.read(dayStatsProvider(365));
                  await shareFileBytes(utf8.encode(dailySummaryCsv(stats)), 'my_health_360_daily_${stamp()}.csv', 'text/csv');
                }),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restaurant_menu),
                title: Text(context.tr('Export food diary (CSV)')),
                subtitle: const Text('Every food you have logged'),
                onTap: () => _guard(context, () async {
                  await shareFileBytes(utf8.encode(foodDiaryCsv(ref.read(foodLogProvider))),
                      'my_health_360_food_${stamp()}.csv', 'text/csv');
                }),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: Text(context.tr('Share health report (PDF)')),
                subtitle: const Text('Last 30 days: averages and a day-by-day table'),
                onTap: () => _guard(context, () async {
                  final bytes = await buildReportPdf(
                    name: ref.read(profileProvider)?.name ?? '',
                    stats: ref.read(dayStatsProvider(30)),
                    goals: ref.read(dailyGoalsProvider),
                  );
                  await shareFileBytes(bytes, 'my_health_360_report_${stamp()}.pdf', 'application/pdf');
                }),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.cloud_upload_outlined),
                title: Text(context.tr('Back up all data')),
                subtitle: const Text('Save one file you can keep in Drive or send to yourself'),
                onTap: () => _guard(context, () async {
                  final json = buildBackupJson(ref.read(sharedPrefsProvider));
                  await shareFileBytes(utf8.encode(json), 'my_health_360_backup_${stamp()}.json', 'application/json');
                }),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.cloud_download_outlined),
                title: Text(context.tr('Restore from backup')),
                subtitle: const Text('Replaces everything on this phone with the backup'),
                onTap: () => _restore(context, ref),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: Text(context.tr('Reset all data'), style: const TextStyle(color: Colors.redAccent)),
              onTap: () => _confirmReset(context, ref),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _guard(BuildContext context, Future<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      if (context.mounted) toast(context, 'Could not complete this: $e');
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore from backup?'),
        content: const Text(
            'Everything now on this phone will be replaced by the data in the backup file. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Choose file')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
      if (files.isEmpty) return;
      final text = utf8.decode(await files.first.readAsBytes());
      final n = await restoreBackupJson(ref.read(sharedPrefsProvider), text);
      if (!context.mounted) return;
      toast(context, 'Restored $n items');
      AppRoot.restart(context);
    } on BackupException catch (e) {
      if (context.mounted) toast(context, e.message);
    } catch (e) {
      if (context.mounted) toast(context, 'Could not read the backup file');
    }
  }

  Future<void> _pickNumber(
    BuildContext context, {
    required String title,
    required int initial,
    required int min,
    required int max,
    required Future<void> Function(int) onSave,
  }) async {
    final c = TextEditingController(text: '$initial');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr(title)),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(helperText: 'Between $min and $max'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('Cancel'))),
          TextButton(
            onPressed: () {
              final n = parseNum(c.text)?.round();
              if (n != null && n >= min && n <= max) Navigator.pop(ctx, n);
            },
            child: Text(ctx.tr('Save')),
          ),
        ],
      ),
    );
    c.dispose();
    if (v != null) await onSave(v);
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Reset all data?')),
        content: Text(ctx.tr('This permanently deletes your profile and every log on this device.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Delete'))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(sharedPrefsProvider).clear();
    if (context.mounted) AppRoot.restart(context);
  }
}
