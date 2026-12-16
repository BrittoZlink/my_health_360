import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/health/health_calc.dart';
import '../../../core/i18n/i18n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/units/units.dart';
import '../../../core/widgets/widgets.dart';
import '../profile_state.dart';
import '../../settings/settings_screen.dart';
import '../../vitals/ui/heart_rate_screen.dart';
import 'profile_form_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider);
    final units = ref.watch(unitsProvider);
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
      appBar: AppBar(title: Text(context.tr('Profile'))),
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
                              '${p.age} yrs - ${p.gender.label} - ${units.formatHeight(p.heightCm)} - ${units.formatWeight(p.weightKg)}',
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
          SectionTitle(context.tr('Daily targets')),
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
                    '${units.weightValue(t.idealMinKg).toStringAsFixed(0)}-${units.formatWeight(t.idealMaxKg, decimals: 0)}.',
                    style: text.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          SectionTitle(context.tr('Settings')),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(context.tr('Settings')),
                  subtitle: const Text('Language, units, theme, goals, reminders, export and backup'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.monitor_heart_outlined),
                  title: Text(context.tr('Heart rate')),
                  subtitle: const Text('Measure with your phone camera'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const HeartRateScreen())),
                ),
              ],
            ),
          ),
          SectionTitle(context.tr('About')),
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text(context.tr('My Health 360')),
              subtitle: Text(
                'Version 1.0.0. Targets and estimates are for general wellness and are not medical advice.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
