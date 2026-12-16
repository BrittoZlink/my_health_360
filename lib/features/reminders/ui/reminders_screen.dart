import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../reminder_logic.dart';
import '../reminder_service.dart';
import '../reminders_state.dart';
import '../../../core/i18n/i18n.dart';

Future<int?> _pickMinute(BuildContext context, int current) async {
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
  );
  return t == null ? null : t.hour * 60 + t.minute;
}

String _daysText(Set<int> days) {
  if (days.isEmpty || days.length == 7) return 'Every day';
  final d = days.toList()..sort();
  return d.map((e) => kWeekdayShort[e - 1]).join(', ');
}

/// Settings for meal, water, workout, sleep, weigh-in and custom reminders.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(remindersProvider);
    final n = ref.read(remindersProvider.notifier);

    Widget timeTile(String label, int minute, ValueChanged<int> onPicked, {bool enabled = true}) =>
        ListTile(
          dense: true,
          enabled: enabled,
          contentPadding: const EdgeInsets.only(left: 72, right: 16),
          title: Text(label),
          trailing: Text(formatMinutes(minute),
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.emerald)),
          onTap: !enabled
              ? null
              : () async {
                  final m = await _pickMinute(context, minute);
                  if (m != null) onPicked(m);
                },
        );

    Widget meal(String label, IconData icon, MealReminder m,
            ReminderConfig Function(ReminderConfig, MealReminder) set) =>
        Column(children: [
          SwitchListTile(
            secondary: Icon(icon, color: AppColors.carbs),
            title: Text(label),
            subtitle: m.enabled ? Text(formatMinutes(m.minute)) : null,
            value: m.enabled,
            onChanged: (v) => n.update((x) => set(x, m.copyWith(enabled: v))),
          ),
          if (m.enabled)
            timeTile('Time', m.minute, (v) => n.update((x) => set(x, m.copyWith(minute: v)))),
        ]);

    final waterCount = waterTimes(c.waterStart, c.waterEnd, c.waterEveryHours).length;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Reminders'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (!ReminderService.supported)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Reminders work on Android and iOS phones.'),
              ),
            )
          else
            FutureBuilder<bool>(
              future: ReminderService.notificationsAllowed(),
              builder: (context, snap) => snap.data == false && c.active
                  ? Card(
                      child: ListTile(
                        leading: const Icon(Icons.notifications_off_outlined, color: Colors.amber),
                        title: const Text('Notifications are off'),
                        subtitle: const Text('Allow notifications so reminders can show.'),
                        trailing: TextButton(
                          onPressed: () async {
                            await ReminderService.requestPermission();
                            if (context.mounted) (context as Element).markNeedsBuild();
                          },
                          child: Text(context.tr('Allow')),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          Card(
            color: c.allPaused ? Colors.amber.withValues(alpha: 0.12) : null,
            child: SwitchListTile(
              secondary: Icon(
                  c.allPaused ? Icons.notifications_paused_outlined : Icons.notifications_active,
                  color: c.allPaused ? Colors.amber : AppColors.emerald),
              title: Text(context.tr('Reminders'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(c.allPaused
                  ? 'Paused. Nothing will ring. Your settings are saved.'
                  : c.anyEnabled
                      ? 'On. Switch this off to pause every reminder at once.'
                      : 'On. Switch on the reminders you want below.'),
              value: !c.allPaused,
              onChanged: (on) async {
                await n.setAllPaused(!on);
                if (context.mounted) {
                  toast(context,
                      on ? 'Reminders are back on' : 'All reminders paused');
                }
              },
            ),
          ),
          AbsorbPointer(
            absorbing: c.allPaused,
            child: Opacity(
              opacity: c.allPaused ? 0.45 : 1,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SectionTitle('Meals'),
          Card(
            child: Column(children: [
              meal('Breakfast', Icons.free_breakfast_outlined, c.breakfast,
                  (x, m) => x.copyWith(breakfast: m)),
              meal('Lunch', Icons.lunch_dining_outlined, c.lunch, (x, m) => x.copyWith(lunch: m)),
              meal('Snacks', Icons.cookie_outlined, c.snack, (x, m) => x.copyWith(snack: m)),
              meal('Dinner', Icons.dinner_dining_outlined, c.dinner, (x, m) => x.copyWith(dinner: m)),
            ]),
          ),
          SectionTitle(context.tr('Water')),
          Card(
            child: Column(children: [
              SwitchListTile(
                secondary: const Icon(Icons.water_drop, color: AppColors.water),
                title: const Text('Drink water'),
                subtitle: c.waterEnabled
                    ? Text('$waterCount reminders a day, every ${c.waterEveryHours} h')
                    : null,
                value: c.waterEnabled,
                onChanged: (v) => n.update((x) => x.copyWith(waterEnabled: v)),
              ),
              if (c.waterEnabled) ...[
                ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.only(left: 72, right: 16),
                  title: const Text('Remind me every'),
                  trailing: DropdownButton<int>(
                    value: c.waterEveryHours.clamp(1, 6),
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final h in [1, 2, 3, 4, 6])
                        DropdownMenuItem(value: h, child: Text('$h hour${h == 1 ? '' : 's'}')),
                    ],
                    onChanged: (v) {
                      if (v != null) n.update((x) => x.copyWith(waterEveryHours: v));
                    },
                  ),
                ),
                timeTile('From', c.waterStart, (v) => n.update((x) => x.copyWith(waterStart: v))),
                timeTile('Until', c.waterEnd, (v) => n.update((x) => x.copyWith(waterEnd: v))),
              ],
            ]),
          ),
          const SectionTitle('Workout'),
          Card(
            child: Column(children: [
              SwitchListTile(
                secondary: const Icon(Icons.fitness_center, color: AppColors.protein),
                title: const Text('Workout reminder'),
                subtitle: c.workoutEnabled
                    ? Text('${_daysText(c.workoutDays)} at ${formatMinutes(c.workoutMinute)}')
                    : null,
                value: c.workoutEnabled,
                onChanged: (v) => n.update((x) => x.copyWith(workoutEnabled: v)),
              ),
              if (c.workoutEnabled) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
                  child: Wrap(
                    spacing: 6,
                    children: [
                      for (var d = 1; d <= 7; d++)
                        FilterChip(
                          label: Text(kWeekdayShort[d - 1]),
                          selected: c.workoutDays.contains(d),
                          onSelected: (sel) => n.update((x) {
                            final next = {...x.workoutDays};
                            sel ? next.add(d) : next.remove(d);
                            return x.copyWith(workoutDays: next);
                          }),
                        ),
                    ],
                  ),
                ),
                timeTile('Time', c.workoutMinute, (v) => n.update((x) => x.copyWith(workoutMinute: v))),
              ],
            ]),
          ),
          const SectionTitle('Sleep and weigh-in'),
          Card(
            child: Column(children: [
              SwitchListTile(
                secondary: const Icon(Icons.bedtime, color: AppColors.sleep),
                title: const Text('Bedtime reminder'),
                subtitle: c.sleepEnabled ? Text(formatMinutes(c.sleepMinute)) : null,
                value: c.sleepEnabled,
                onChanged: (v) => n.update((x) => x.copyWith(sleepEnabled: v)),
              ),
              if (c.sleepEnabled)
                timeTile('Time', c.sleepMinute, (v) => n.update((x) => x.copyWith(sleepMinute: v))),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.monitor_weight_outlined, color: AppColors.carbs),
                title: const Text('Weekly weigh-in'),
                subtitle: c.weighInEnabled
                    ? Text('${kWeekdayShort[c.weighInDay - 1]} at ${formatMinutes(c.weighInMinute)}')
                    : null,
                value: c.weighInEnabled,
                onChanged: (v) => n.update((x) => x.copyWith(weighInEnabled: v)),
              ),
              if (c.weighInEnabled) ...[
                ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.only(left: 72, right: 16),
                  title: const Text('Day'),
                  trailing: DropdownButton<int>(
                    value: c.weighInDay.clamp(1, 7),
                    underline: const SizedBox.shrink(),
                    items: [
                      for (var d = 1; d <= 7; d++)
                        DropdownMenuItem(value: d, child: Text(kWeekdayShort[d - 1])),
                    ],
                    onChanged: (v) {
                      if (v != null) n.update((x) => x.copyWith(weighInDay: v));
                    },
                  ),
                ),
                timeTile('Time', c.weighInMinute, (v) => n.update((x) => x.copyWith(weighInMinute: v))),
              ],
            ]),
          ),
          SectionTitle('Custom reminders',
              trailing: IconButton(
                tooltip: 'Add reminder',
                icon: const Icon(Icons.add_circle, color: AppColors.emerald),
                onPressed: () => _editCustom(context, ref, null),
              )),
          if (c.custom.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Add your own reminders, for example "Take vitamins".'),
              ),
            )
          else
            Card(
              child: Column(children: [
                for (final r in c.custom)
                  ListTile(
                    leading: const Icon(Icons.notifications_active_outlined, color: AppColors.cyan),
                    title: Text(r.title),
                    subtitle: Text('${_daysText(r.days)} at ${formatMinutes(r.minute)}'),
                    onTap: () => _editCustom(context, ref, r),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: r.enabled,
                          onChanged: (v) => n.updateCustom(r.copyWith(enabled: v)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: context.tr('Delete'),
                          onPressed: () => n.removeCustom(r.slot),
                        ),
                      ],
                    ),
                  ),
              ]),
            ),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          if (ReminderService.supported)
            OutlinedButton.icon(
              icon: const Icon(Icons.notifications_outlined),
              label: const Text('Send a test notification'),
              onPressed: () async {
                final ok = await ReminderService.requestPermission();
                if (!ok && context.mounted) {
                  toast(context, 'Allow notifications to receive reminders');
                  return;
                }
                await ReminderService.showTest();
              },
            ),
          const SizedBox(height: 8),
          Text(
            'Reminders may arrive a few minutes late to save battery.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Future<void> _editCustom(BuildContext context, WidgetRef ref, CustomReminder? existing) async {
    final title = TextEditingController(text: existing?.title ?? '');
    var minute = existing?.minute ?? 9 * 60;
    var days = {...?existing?.days};
    final form = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existing == null ? 'New reminder' : 'Edit reminder'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: title,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'What to remind you'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.schedule),
                    label: Text(formatMinutes(minute)),
                    onPressed: () async {
                      final m = await _pickMinute(ctx, minute);
                      if (m != null) setS(() => minute = m);
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(days.isEmpty ? 'Every day (tap days to choose)' : _daysText(days),
                      style: Theme.of(ctx).textTheme.bodySmall),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (var d = 1; d <= 7; d++)
                        FilterChip(
                          label: Text(kWeekdayShort[d - 1]),
                          selected: days.contains(d),
                          onSelected: (sel) => setS(() => sel ? days.add(d) : days.remove(d)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Cancel'))),
            TextButton(
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                final n = ref.read(remindersProvider.notifier);
                if (existing == null) {
                  await n.addCustom(title: title.text.trim(), minute: minute, days: days);
                } else {
                  await n.updateCustom(
                      existing.copyWith(title: title.text.trim(), minute: minute, days: days));
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(context.tr('Save')),
            ),
          ],
        ),
      ),
    );
    title.dispose();
  }
}
