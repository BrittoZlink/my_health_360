import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/i18n.dart';
import '../../../core/widgets/interval_tile.dart';
import '../../../core/widgets/widgets.dart';
import '../activity_state.dart';
import '../gps/tracking_models.dart';
import '../steps/step_notification.dart';

/// How often the step count is saved and shown.
class StepIntervalTile extends ConsumerWidget {
  const StepIntervalTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IntervalTile(
        icon: Icons.timer_outlined,
        title: 'Update step count every',
        value: ref.watch(stepsProvider).intervalSec,
        presets: const [1, 5, 10, 30, 60],
        info: 'How often the number of steps is refreshed. The phone counts every step in '
            'between, so a longer time does not lose steps. The sensor itself can be up to '
            '10 seconds late.',
        onChanged: (v) => ref.read(stepsProvider.notifier).setIntervalSec(v),
      );
}

/// How often the position and speed are read while tracking.
class GpsIntervalTile extends ConsumerWidget {
  const GpsIntervalTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IntervalTile(
        icon: Icons.gps_fixed,
        title: 'Read GPS every',
        value: ref.watch(gpsIntervalProvider),
        presets: const [1, 2, 5, 10, 30],
        info: 'Used for running, cycling and all rides. 1 or 2 seconds gives the best speed and '
            'route but uses the most battery.',
        warnAbove: 30,
        warning: 'With more than 30 seconds the route cuts corners, the distance reads low and '
            'the top speed can be missed.',
        onChanged: (v) => ref.read(gpsIntervalProvider.notifier).set(v),
      );
}

/// Shows whether the steps notification is visible and opens the Android page
/// where the user can hide it or bring it back.
class StepNotificationTile extends ConsumerStatefulWidget {
  const StepNotificationTile({super.key});

  @override
  ConsumerState<StepNotificationTile> createState() => _StepNotificationTileState();
}

class _StepNotificationTileState extends ConsumerState<StepNotificationTile>
    with WidgetsBindingObserver {
  bool? _visible;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The user may just have come back from the Android settings page.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final v = await StepNotification.isVisible();
    if (mounted && v != _visible) setState(() => _visible = v);
  }

  Future<void> _change(bool show) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr(show ? 'Show steps notification?' : 'Hide steps notification?')),
        content: Text(ctx.tr(show
            ? 'Android opens its notification settings. Turn the notification on there, then come back.'
            : 'Android opens the settings of the "Step counter" notification. Turn it off there, then come back. Your steps are still counted.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Open settings'))),
        ],
      ),
    );
    if (go != true) return;
    final opened = await StepNotification.openSettings();
    if (!opened && mounted) toast(context, 'Could not open the Android settings.');
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    if (visible == null) return const SizedBox.shrink();
    final counting = ref.watch(stepsProvider).enabled;
    return SwitchListTile(
      secondary: Icon(visible ? Icons.notifications_outlined : Icons.notifications_off_outlined),
      title: Text(context.tr('Show steps notification')),
      subtitle: Text(context.tr(visible
          ? 'Today\'s steps in the notification panel'
          : counting
              ? 'Hidden. Steps are still being counted.'
              : 'Hidden')),
      value: visible,
      onChanged: _change,
    );
  }
}
