import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../gps/gps_core.dart';
import '../gps/tracking_models.dart';
import '../gps/tracking_state.dart';
import 'route_map.dart';
import 'session_detail_screen.dart';
import 'tracker_common.dart';
import 'tracking_settings_tiles.dart';
import '../../../core/i18n/i18n.dart';

/// Live screen for one tracking mode: start, pause, resume and stop.
class LiveTrackingScreen extends ConsumerWidget {
  const LiveTrackingScreen({super.key, required this.mode});
  final TrackMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(trackingProvider);
    final n = ref.read(trackingProvider.notifier);
    final m = s.active ? s.mode : mode;
    final color = modeColor(m);
    final text = Theme.of(context).textTheme;

    ref.listen<TrackingState>(trackingProvider, (prev, next) {
      final saved = next.lastSaved;
      if (saved != null && prev?.lastSaved?.id != saved.id) {
        n.clearMessage();
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => SessionDetailScreen(session: saved, justSaved: true)));
      } else if (next.message != null &&
          prev?.message != next.message &&
          next.status == TrackStatus.idle &&
          next.lastSaved == null &&
          !next.needsSettings) {
        toast(context, next.message!);
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(m.label)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (m.isDriving) _banner(context, Icons.health_and_safety, kDrivingSafety),
          if (s.message != null && s.status == TrackStatus.idle && s.needsSettings)
            _banner(context, Icons.location_off, s.message!,
                action: TextButton(
                    onPressed: () => Geolocator.openAppSettings(),
                    child: const Text('Open settings'))),
          if (s.message != null && s.status != TrackStatus.idle)
            _banner(context, Icons.gps_not_fixed, s.message!),
          if (s.speedAlert)
            _banner(context, Icons.speed, 'Speed limit exceeded. Slow down.', color: Colors.redAccent),
          RouteMap(points: s.active ? s.route : const [], follow: true, height: 240),
          const SizedBox(height: 14),
          if (s.status == TrackStatus.tracking && !s.hasFix)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Row(children: [
                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 10),
                Expanded(child: Text('Searching for GPS signal. Go outdoors for a faster fix.')),
              ]),
            ),
          if (s.autoPaused)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('Auto-paused: you are standing still.',
                  style: TextStyle(color: Colors.amber, fontWeight: FontWeight.w700)),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  StatBox(value: formatDuration(s.movingSec), label: 'Time', big: true, color: color),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      StatBox(value: formatKm(s.distanceM), label: 'Distance (km)'),
                      StatBox(
                        value: m.usesPace
                            ? formatPace(s.pace)
                            : s.currentKmh.toStringAsFixed(1),
                        label: m.usesPace ? 'Pace (min/km)' : 'Speed (km/h)',
                      ),
                      if (m.showsCalories)
                        StatBox(value: '${s.kcal}', label: 'kcal')
                      else
                        StatBox(value: s.maxSpeedKmh.toStringAsFixed(1), label: 'Max (km/h)'),
                    ],
                  ),
                  if (s.active) ...[
                    const Divider(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        StatBox(value: s.avgKmh.toStringAsFixed(1), label: 'Avg km/h'),
                        if (m.showsCalories)
                          StatBox(value: s.maxSpeedKmh.toStringAsFixed(1), label: 'Max km/h'),
                        StatBox(value: s.elevationGainM.round().toString(), label: 'Climb (m)'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _controls(context, ref, s, n, color),
          _settings(context, ref, m, active: s.active),
          if (m == TrackMode.running && s.splits.isNotEmpty) ...[
            const SectionTitle('Splits'),
            Card(child: Column(children: [for (final sp in s.splits.reversed) _splitRow(context, sp)])),
          ],
          if (!m.showsCalories)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('Calories are not shown for rides because sitting in a vehicle is not exercise.',
                  style: text.bodySmall, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }

  Widget _controls(
      BuildContext context, WidgetRef ref, TrackingState s, TrackingNotifier n, Color color) {
    if (s.status == TrackStatus.starting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!s.active) {
      return SizedBox(
        height: 60,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.black),
          onPressed: () => n.start(mode),
          icon: const Icon(Icons.play_arrow_rounded, size: 30),
          label: Text('Start ${mode.label.toLowerCase()}', style: const TextStyle(fontSize: 18)),
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 60,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.black),
              onPressed: s.status == TrackStatus.paused ? n.resume : n.pause,
              icon: Icon(s.status == TrackStatus.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  size: 30),
              label: Text(s.status == TrackStatus.paused ? 'Resume' : 'Pause',
                  style: const TextStyle(fontSize: 18)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 60,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
              onPressed: () => _confirmStop(context, n),
              icon: const Icon(Icons.stop_rounded, size: 30),
              label: Text(context.tr('Stop'), style: TextStyle(fontSize: 18)),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmStop(BuildContext context, TrackingNotifier n) async {
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finish this session?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Keep going')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'discard'), child: const Text('Discard')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'save'), child: Text(context.tr('Save'))),
        ],
      ),
    );
    if (r == 'save') await n.stop();
    if (r == 'discard') await n.discard();
  }

  /// Tracking options. The GPS interval can also be changed during a session.
  Widget _settings(BuildContext context, WidgetRef ref, TrackMode m, {required bool active}) {
    final alert = ref.watch(speedAlertProvider);
    final auto = ref.watch(autoPauseProvider);
    return Card(
      child: Column(
        children: [
          const GpsIntervalTile(),
          if (!active && !m.isVehicle)
            SwitchListTile(
              title: const Text('Auto-pause'),
              subtitle: const Text('Stop the timer when you stand still'),
              value: auto,
              onChanged: (v) => ref.read(autoPauseProvider.notifier).set(v),
            ),
          if (!active && m.isVehicle)
            ListTile(
              title: const Text('Speed alert'),
              subtitle: const Text('Vibrate and beep above this speed'),
              trailing: DropdownButton<int>(
                value: const [0, 40, 60, 80, 100, 120].contains(alert) ? alert : 0,
                items: [
                  for (final v in const [0, 40, 60, 80, 100, 120])
                    DropdownMenuItem(value: v, child: Text(v == 0 ? 'Off' : '$v km/h')),
                ],
                onChanged: (v) => ref.read(speedAlertProvider.notifier).set(v ?? 0),
              ),
            ),
          if (!active) const ListTile(
            leading: Icon(Icons.battery_saver, size: 20),
            title: Text('Tracking keeps running when the screen is off. '
                'If your phone stops it, allow background activity for this app.'),
            dense: true,
          ),
        ],
      ),
    );
  }

  Widget _splitRow(BuildContext context, KmSplit sp) => ListTile(
        dense: true,
        leading: CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.emerald.withValues(alpha: 0.2),
          child: Text('${sp.km}', style: const TextStyle(fontSize: 12)),
        ),
        title: Text('Km ${sp.km}'),
        trailing: Text('${formatPace(sp.seconds.toDouble())} /km',
            style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  Widget _banner(BuildContext context, IconData icon, String msg,
          {Widget? action, Color color = Colors.amber}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 12),
                Expanded(child: Text(msg)),
                ?action,
              ],
            ),
          ),
        ),
      );
}
