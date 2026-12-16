import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import 'activity_screen.dart';
import '../../../core/i18n/i18n.dart';

/// Stopwatch for the whole workout plus a rest-timer countdown between sets.
class WorkoutTimerScreen extends ConsumerStatefulWidget {
  const WorkoutTimerScreen({super.key});

  @override
  ConsumerState<WorkoutTimerScreen> createState() => _WorkoutTimerScreenState();
}

class _WorkoutTimerScreenState extends ConsumerState<WorkoutTimerScreen> {
  final _watch = Stopwatch();
  Timer? _ticker;
  int _restLeft = 0;
  int _restTotal = 60;
  Timer? _restTimer;

  void _startTicker() {
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _toggle() {
    if (_watch.isRunning) {
      _watch.stop();
      _ticker?.cancel();
      _ticker = null;
    } else {
      _watch.start();
      _startTicker();
    }
    setState(() {});
  }

  void _reset() {
    _watch
      ..stop()
      ..reset();
    _ticker?.cancel();
    _ticker = null;
    setState(() {});
  }

  void _startRest(int seconds) {
    _restTimer?.cancel();
    setState(() {
      _restTotal = seconds;
      _restLeft = seconds;
    });
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _restLeft--);
      if (_restLeft <= 0) {
        t.cancel();
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Rest over - next set!')));
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _restTimer?.cancel();
    super.dispose();
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    return '${h > 0 ? '$h:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final elapsed = _watch.elapsed;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Workout timer'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  Text(_fmt(elapsed),
                      style: text.displayMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(140, 52)),
                        onPressed: _toggle,
                        icon: Icon(_watch.isRunning ? Icons.pause : Icons.play_arrow),
                        label: Text(_watch.isRunning ? 'Pause' : 'Start'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(90, 52)),
                        onPressed: elapsed == Duration.zero ? null : _reset,
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: elapsed.inSeconds < 30
                        ? null
                        : () {
                            _watch.stop();
                            showAddWorkout(context, ref,
                                initialMinutes: (elapsed.inSeconds / 60).ceil());
                          },
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save as workout'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text('Rest timer', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  if (_restLeft > 0) ...[
                    Text('${_restLeft}s',
                        style: text.displaySmall?.copyWith(
                            color: AppColors.cyan, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: _restTotal == 0 ? 0 : _restLeft / _restTotal,
                      minHeight: 8,
                      color: AppColors.cyan,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        _restTimer?.cancel();
                        setState(() => _restLeft = 0);
                      },
                      child: const Text('Skip rest'),
                    ),
                  ] else
                    Wrap(
                      spacing: 10,
                      children: [
                        for (final s in [30, 45, 60, 90, 120])
                          ActionChip(label: Text('${s}s'), onPressed: () => _startRest(s)),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
