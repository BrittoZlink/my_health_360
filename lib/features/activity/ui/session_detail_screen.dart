import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../gps/gps_core.dart';
import '../gps/tracking_models.dart';
import 'route_map.dart';
import 'tracker_common.dart';
import '../../../core/i18n/i18n.dart';

/// Summary of a saved session: route map, stats and splits.
class SessionDetailScreen extends ConsumerWidget {
  const SessionDetailScreen({super.key, required this.session, this.justSaved = false});
  final TrackedSession session;
  final bool justSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = session;
    final route = ref.read(trackedSessionsStoreProvider.notifier).routeFor(s.id);
    final color = modeColor(s.mode);
    final fastest = s.splits.isEmpty
        ? null
        : s.splits.reduce((a, b) => a.seconds <= b.seconds ? a : b).seconds;
    final slowest = s.splits.isEmpty
        ? null
        : s.splits.reduce((a, b) => a.seconds >= b.seconds ? a : b).seconds;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.mode.label),
        actions: [
          IconButton(
            tooltip: context.tr('Delete'),
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete this session?'),
                  content: const Text('The route and stats will be removed.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('Cancel'))),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.tr('Delete'))),
                  ],
                ),
              );
              if (ok == true) {
                await ref.read(trackedSessionsStoreProvider.notifier).remove(s.id);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (justSaved)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.check_circle, color: AppColors.emerald),
                  title: const Text('Session saved'),
                  subtitle: Text(s.mode.workoutTypeId != null
                      ? 'It was also added to your workouts.'
                      : 'Saved to your trip history.'),
                ),
              ),
            ),
          Text(DateFormat('EEEE, d MMMM y  -  h:mm a').format(s.start),
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          if (route.length >= 2)
            RouteMap(points: route, height: 260)
          else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No route was recorded for this session.'),
              ),
            ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      StatBox(value: formatKm(s.distanceM), label: 'Distance (km)', big: true, color: color),
                      StatBox(value: formatDuration(s.durationSec), label: 'Moving time', big: true),
                    ],
                  ),
                  const Divider(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      StatBox(
                        value: s.mode.usesPace
                            ? formatPace(s.avgPaceSecPerKm)
                            : s.avgSpeedKmh.toStringAsFixed(1),
                        label: s.mode.usesPace ? 'Avg pace (min/km)' : 'Avg speed (km/h)',
                      ),
                      StatBox(value: s.maxSpeedKmh.toStringAsFixed(1), label: 'Max (km/h)'),
                      if (s.mode.showsCalories) StatBox(value: '${s.kcal}', label: 'kcal'),
                    ],
                  ),
                  const Divider(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      StatBox(value: '${s.elevationGainM.round()}', label: 'Climb (m)'),
                      StatBox(value: formatDuration(s.elapsedSec), label: 'Total time'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (s.splits.isNotEmpty) ...[
            const SectionTitle('Splits (per km)'),
            Card(
              child: Column(
                children: [
                  for (final sp in s.splits)
                    ListTile(
                      dense: true,
                      leading: Text('${sp.km}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      title: LinearProgressIndicator(
                        value: (slowest == null || slowest == 0) ? 0 : sp.seconds / slowest,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(6),
                        color: sp.seconds == fastest ? AppColors.emerald : AppColors.cyan,
                        backgroundColor: AppColors.cyan.withValues(alpha: 0.15),
                      ),
                      trailing: Text('${formatPace(sp.seconds.toDouble())} /km',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
          ],
          if (s.mode == TrackMode.twoWheeler)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(kTwoWheelerSafety,
                  style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}
