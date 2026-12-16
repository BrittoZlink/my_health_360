import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../gps/gps_core.dart';
import '../gps/tracking_models.dart';

IconData modeIcon(TrackMode m) => switch (m) {
      TrackMode.running => Icons.directions_run,
      TrackMode.cycling => Icons.directions_bike,
      TrackMode.twoWheeler => Icons.two_wheeler,
      TrackMode.car => Icons.directions_car,
      TrackMode.bus => Icons.directions_bus,
      TrackMode.train => Icons.train,
    };

Color modeColor(TrackMode m) => switch (m) {
      TrackMode.running => AppColors.emerald,
      TrackMode.cycling => AppColors.cyan,
      TrackMode.twoWheeler => AppColors.carbs,
      TrackMode.car => const Color(0xFF6C8CFF),
      TrackMode.bus => const Color(0xFFFF8A5C),
      TrackMode.train => const Color(0xFFC77DFF),
    };

const kDrivingSafety =
    'Safety: do not use the phone while riding or driving. Start tracking before you set off and stop it when you park.';

/// "5.20 km" style distance.
String distanceText(double m) => '${formatKm(m)} km';

/// "5:32 /km" for running, "18.4 km/h" for the other modes.
String paceOrSpeed(TrackMode mode, {required double? pace, required double kmh}) =>
    mode.usesPace ? '${formatPace(pace)} /km' : '${kmh.toStringAsFixed(1)} km/h';

String sessionSubtitle(TrackedSession s) {
  final when = DateFormat('d MMM, h:mm a').format(s.start);
  final pace = paceOrSpeed(s.mode, pace: s.avgPaceSecPerKm, kmh: s.avgSpeedKmh);
  return '$when  -  ${formatDuration(s.durationSec)}  -  $pace';
}

/// A big number with a small label under it.
class StatBox extends StatelessWidget {
  const StatBox({
    super.key,
    required this.value,
    required this.label,
    this.big = false,
    this.color,
  });
  final String value;
  final String label;
  final bool big;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value,
              style: (big ? t.displaySmall : t.headlineSmall)
                  ?.copyWith(fontWeight: FontWeight.w800, color: color)),
        ),
        const SizedBox(height: 2),
        Text(label, style: t.bodySmall),
      ],
    );
  }
}
