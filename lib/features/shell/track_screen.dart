import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/i18n/i18n.dart';
import '../activity/ui/activity_screen.dart';
import '../activity/ui/tracker_screen.dart';
import '../body/ui/weight_screen.dart';
import '../nutrition/ui/water_screen.dart';
import '../sleep/ui/sleep_screen.dart';
import '../tools/compass_screen.dart';
import '../vitals/ui/heart_rate_screen.dart';

class TrackScreen extends StatelessWidget {
  const TrackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

    final items = <_Item>[
      _Item('Water', 'Daily hydration', Icons.water_drop, AppColors.water, () => open(const WaterScreen())),
      _Item('Weight & body', 'Weight and measurements', Icons.monitor_weight_outlined, AppColors.carbs,
          () => open(const WeightScreen())),
      _Item('Steps', 'Daily step counter', Icons.directions_walk, AppColors.steps,
          () => open(const ActivityScreen(initialTab: 0))),
      _Item('Workouts', 'Log and time workouts', Icons.fitness_center, AppColors.protein,
          () => open(const ActivityScreen(initialTab: 1))),
      _Item('Sleep', 'Bedtime and quality', Icons.bedtime, AppColors.sleep, () => open(const SleepScreen())),
      _Item('Run, cycle & ride', 'GPS tracking with map', Icons.directions_run, AppColors.emerald,
          () => open(const ActivityTrackerScreen())),
      _Item('Heart rate', 'Measure with the camera', Icons.monitor_heart, Colors.redAccent,
          () => open(const HeartRateScreen())),
      _Item('Compass', '8-direction compass', Icons.explore, AppColors.cyan, () => open(const CompassScreen())),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Track'))),
      body: GridView.count(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.05,
        children: [
          for (final i in items)
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: i.onTap,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: i.color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(i.icon, color: i.color, size: 28),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.tr(i.title),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(i.sub, style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Item {
  const _Item(this.title, this.sub, this.icon, this.color, this.onTap);
  final String title;
  final String sub;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}
