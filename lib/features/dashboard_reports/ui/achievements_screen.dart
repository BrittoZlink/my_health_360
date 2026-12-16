import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../achievements.dart';
import '../../../core/i18n/i18n.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key, required this.achievements, required this.streaks});
  final List<Achievement> achievements;
  final Streaks streaks;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final earned = achievements.where((a) => a.earned).toList();
    final todo = achievements.where((a) => !a.earned).toList();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Achievements'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _stat(text, '${streaks.logging}', 'current streak'),
                _stat(text, '${streaks.best}', 'best streak'),
                _stat(text, '${earned.length}/${achievements.length}', 'badges'),
              ]),
            ),
          ),
          if (earned.isNotEmpty) ...[
            _title(text, 'Earned'),
            for (final a in earned) _tile(a, true),
          ],
          _title(text, 'In progress'),
          for (final a in todo) _tile(a, false),
        ],
      ),
    );
  }

  Widget _stat(TextTheme t, String v, String l) => Column(children: [
        Text(v, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        Text(l, style: t.bodySmall),
      ]);

  Widget _title(TextTheme t, String s) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(s, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      );

  Widget _tile(Achievement a, bool earned) => Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor:
                (earned ? AppColors.carbs : Colors.grey).withValues(alpha: 0.18),
            child: Icon(earned ? Icons.emoji_events : Icons.lock_outline,
                color: earned ? AppColors.carbs : Colors.grey),
          ),
          title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.description),
            if (!earned) ...[
              const SizedBox(height: 6),
              LinearProgressIndicator(value: a.fraction, minHeight: 6, color: AppColors.emerald),
            ],
          ]),
          isThreeLine: !earned,
        ),
      );
}
