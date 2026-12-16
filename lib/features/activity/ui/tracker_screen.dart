import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/widgets.dart';
import '../gps/gps_core.dart';
import '../gps/tracking_models.dart';
import '../gps/tracking_state.dart';
import 'live_tracking_screen.dart';
import 'session_detail_screen.dart';
import 'tracker_common.dart';
import '../../../core/i18n/i18n.dart';

/// Entry screen of GPS tracking: pick an exercise or a vehicle, and see the
/// history of past sessions.
class ActivityTrackerScreen extends ConsumerWidget {
  const ActivityTrackerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(trackingProvider);
    final sessions = ref.watch(trackedSessionsProvider);
    final text = Theme.of(context).textTheme;

    void open(TrackMode m) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LiveTrackingScreen(mode: live.active ? live.mode : m)));

    return Scaffold(
      appBar: AppBar(title: const Text('Run, cycle & ride')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (live.active)
            Card(
              color: modeColor(live.mode).withValues(alpha: 0.18),
              child: ListTile(
                leading: Icon(modeIcon(live.mode), color: modeColor(live.mode)),
                title: Text('${live.mode.label} in progress'),
                subtitle: Text(
                    '${formatDuration(live.movingSec)}  -  ${distanceText(live.distanceM)}'
                    '${live.status == TrackStatus.paused ? '  -  paused' : ''}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(live.mode),
              ),
            ),
          const SizedBox(height: 4),
          for (final m in TrackMode.values) ...[
            if (m == TrackMode.running) SectionTitle(context.tr('Exercise')),
            if (m == TrackMode.twoWheeler) SectionTitle(context.tr('Ride')),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => open(m),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: modeColor(m).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(modeIcon(m), color: modeColor(m), size: 30),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(context.tr(m.label),
                                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                              Text(
                                switch (m) {
                                  TrackMode.running => 'Distance, pace, splits and route',
                                  TrackMode.cycling => 'Distance, speed, climb and route',
                                  _ => 'Trip speed, distance and route',
                                },
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          SectionTitle(context.tr('History')),
          if (sessions.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No sessions yet. Pick an activity above and press Start.'),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final s in sessions.take(50))
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: modeColor(s.mode).withValues(alpha: 0.18),
                        child: Icon(modeIcon(s.mode), color: modeColor(s.mode)),
                      ),
                      title: Text('${distanceText(s.distanceM)}  -  ${s.mode.label}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(sessionSubtitle(s)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => SessionDetailScreen(session: s))),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
