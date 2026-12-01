import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app.dart';
import '../../../core/health/health_calc.dart';
import '../../../core/storage/storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../profile_state.dart';
import 'profile_form_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider);
    final theme = ref.watch(themeModeProvider);
    final stepGoal = ref.watch(stepGoalProvider);
    final sleepGoal = ref.watch(sleepGoalProvider);
    if (p == null) return const SizedBox.shrink();
    final t = p.targets;
    final text = Theme.of(context).textTheme;

    Widget metric(String label, String value) => Expanded(
          child: Column(
            children: [
              Text(value, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label, style: text.bodySmall, textAlign: TextAlign.center),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.emerald.withValues(alpha: 0.2),
                        child: Text(
                          p.name.isEmpty ? '?' : p.name[0].toUpperCase(),
                          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            Text(
                              '${p.age} yrs - ${p.gender.label} - ${p.heightCm.round()} cm - ${p.weightKg.toStringAsFixed(1)} kg',
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ProfileFormScreen()),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  Row(children: [
                    metric('BMI\n${t.bmiCategory}', t.bmi.toStringAsFixed(1)),
                    metric('BMR\nkcal/day', t.bmr.round().toString()),
                    metric('TDEE\nkcal/day', t.tdee.round().toString()),
                  ]),
                ],
              ),
            ),
          ),
          const SectionTitle('Daily targets'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(children: [
                    metric('Calories', '${t.calories}'),
                    metric('Protein', '${t.macros.proteinG} g'),
                    metric('Carbs', '${t.macros.carbsG} g'),
                    metric('Fat', '${t.macros.fatG} g'),
                  ]),
                  const SizedBox(height: 14),
                  Text(
                    'Goal: ${p.goal.label}. Healthy weight range for your height: '
                    '${t.idealMinKg.toStringAsFixed(0)}-${t.idealMaxKg.toStringAsFixed(0)} kg.',
                    style: text.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const SectionTitle('Settings'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: const Text('Theme'),
                  trailing: DropdownButton<ThemeMode>(
                    value: theme,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: ThemeMode.system, child: Text('System')),
                      DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                      DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                    ],
                    onChanged: (m) {
                      if (m != null) ref.read(themeModeProvider.notifier).set(m);
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.directions_walk),
                  title: const Text('Daily step goal'),
                  trailing: Text('$stepGoal'),
                  onTap: () => _pickNumber(
                    context,
                    title: 'Daily step goal',
                    initial: stepGoal,
                    min: 1000,
                    max: 50000,
                    onSave: ref.read(stepGoalProvider.notifier).set,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.bedtime_outlined),
                  title: const Text('Sleep goal'),
                  trailing: Text('${(sleepGoal / 60).toStringAsFixed(1)} h'),
                  onTap: () => _pickNumber(
                    context,
                    title: 'Sleep goal (hours)',
                    initial: (sleepGoal / 60).round(),
                    min: 4,
                    max: 12,
                    onSave: (h) => ref.read(sleepGoalProvider.notifier).set(h * 60),
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('About'),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('My Health 360'),
                  subtitle: Text(
                    'Version 1.0.0. Targets and estimates are for general wellness and are not medical advice.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  title: const Text('Reset all data', style: TextStyle(color: Colors.redAccent)),
                  onTap: () => _confirmReset(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
        title: Text(title),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(helperText: 'Between $min and $max'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final n = parseNum(c.text)?.round();
              if (n != null && n >= min && n <= max) Navigator.pop(ctx, n);
            },
            child: const Text('Save'),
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
        title: const Text('Reset all data?'),
        content: const Text('This permanently deletes your profile and every log on this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(sharedPrefsProvider).clear();
    if (context.mounted) AppRoot.restart(context);
  }
}
