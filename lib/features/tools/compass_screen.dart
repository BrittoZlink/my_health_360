import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_compass/flutter_compass.dart';

import '../../core/theme/app_theme.dart';
import '../../core/i18n/i18n.dart';

/// 8-point compass direction for a heading in degrees (0 = north, clockwise).
String compassDirection(double heading) {
  const names = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  final h = ((heading % 360) + 360) % 360;
  return names[((h + 22.5) ~/ 45) % 8];
}

String compassDirectionName(String abbr) => const {
      'N': 'North',
      'NE': 'North-east',
      'E': 'East',
      'SE': 'South-east',
      'S': 'South',
      'SW': 'South-west',
      'W': 'West',
      'NW': 'North-west',
    }[abbr]!;

/// Moves [current] towards [target] along the shortest way round the circle,
/// so 359 -> 1 turns 2 degrees (not 358) and the needle never spins backwards.
/// [alpha] 0..1: higher follows the sensor faster, lower is steadier.
double smoothHeading(double current, double target, {double alpha = 0.2}) {
  var diff = ((target - current) % 360 + 540) % 360 - 180; // -180..180
  if (diff.abs() < 0.4) return current; // ignore sensor jitter
  return ((current + alpha * diff) % 360 + 360) % 360;
}

class CompassScreen extends StatefulWidget {
  const CompassScreen({super.key});

  @override
  State<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends State<CompassScreen> {
  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // One subscription for the screen's life, so rebuilds never resubscribe.
  late final Stream<double?>? _headings = _supported ? _smoothed() : null;
  double? _accuracy;

  Stream<double?>? _smoothed() {
    final raw = FlutterCompass.events;
    if (raw == null) return null;
    double? cur;
    return raw.map((e) {
      _accuracy = e.accuracy;
      final h = e.heading;
      if (h == null) return null;
      final target = ((h % 360) + 360) % 360;
      return cur = cur == null ? target : smoothHeading(cur!, target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final stream = _headings;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Compass'))),
      body: stream == null
          ? const _Message('The compass needs a phone with a magnetic sensor (Android or iOS).')
          : StreamBuilder<double?>(
              stream: stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const _Message('Could not read the compass sensor.');
                }
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final heading = snap.data;
                if (heading == null) {
                  return const _Message('This device has no compass sensor.');
                }
                return _CompassView(heading: heading, accuracy: _accuracy);
              },
            ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(text, textAlign: TextAlign.center)));
}

class _CompassView extends StatelessWidget {
  const _CompassView({required this.heading, this.accuracy});
  final double heading;
  final double? accuracy;

  @override
  Widget build(BuildContext context) {
    final dir = compassDirection(heading);
    final text = Theme.of(context).textTheme;
    // Android reports 15 (high), 30 (medium) or 45 (low) degrees; medium is common
    // and fine, so only warn on low accuracy.
    final poor = accuracy != null && accuracy! > 35;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: Column(
            children: [
              Text(dir,
                  style: text.displayMedium?.copyWith(
                      fontWeight: FontWeight.w800, color: AppColors.emerald)),
              Text('${heading.round()}°  ${compassDirectionName(dir)}',
                  style: text.titleMedium),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: SizedBox(
            width: 300,
            height: 300,
            child: CustomPaint(
              painter: _DialPainter(heading, Theme.of(context).brightness == Brightness.dark),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(poor ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                    color: poor ? Colors.amber : AppColors.emerald),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(poor
                      ? 'Low accuracy. Move the phone in a figure-8 motion to calibrate, and keep it away from metal and magnets.'
                      : 'Hold the phone flat. Keep it away from metal and magnets for best accuracy.'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.heading, this.dark);
  final double heading;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    final fg = dark ? Colors.white : const Color(0xFF10203F);

    canvas.drawCircle(
      c,
      r,
      Paint()..color = dark ? const Color(0xFF151B33) : Colors.white,
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..shader = const SweepGradient(
          colors: [AppColors.emerald, AppColors.cyan, AppColors.blue, AppColors.emerald],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Rotating dial: north points to real north.
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-heading * math.pi / 180);

    for (var deg = 0; deg < 360; deg += 5) {
      final major = deg % 45 == 0;
      final len = major ? 16.0 : (deg % 15 == 0 ? 10.0 : 6.0);
      final a = deg * math.pi / 180;
      final p1 = Offset(math.sin(a) * (r - 8), -math.cos(a) * (r - 8));
      final p2 = Offset(math.sin(a) * (r - 8 - len), -math.cos(a) * (r - 8 - len));
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = deg == 0 ? Colors.redAccent : fg.withValues(alpha: major ? 0.9 : 0.4)
          ..strokeWidth = major ? 2.5 : 1.2,
      );
    }

    const labels = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    for (var i = 0; i < 8; i++) {
      final a = i * 45 * math.pi / 180;
      final cardinal = i.isEven;
      final dist = r - (cardinal ? 50 : 46);
      final pos = Offset(math.sin(a) * dist, -math.cos(a) * dist);
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontSize: cardinal ? 22 : 14,
            fontWeight: FontWeight.w800,
            color: i == 0 ? Colors.redAccent : fg.withValues(alpha: cardinal ? 1 : 0.7),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(i * 45 * math.pi / 180); // keep letters upright relative to the dial
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    canvas.restore();

    // Fixed pointer at the top showing the phone's heading.
    final pointer = Path()
      ..moveTo(c.dx, c.dy - r + 2)
      ..lineTo(c.dx - 9, c.dy - r - 14)
      ..lineTo(c.dx + 9, c.dy - r - 14)
      ..close();
    canvas.drawPath(pointer, Paint()..color = AppColors.emerald);
    canvas.drawCircle(c, 6, Paint()..color = AppColors.emerald);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.heading != heading || old.dark != dark;
}
