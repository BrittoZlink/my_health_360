import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../camera_frame.dart';
import '../heart_rate_state.dart';
import '../ppg.dart';
import '../../../core/i18n/i18n.dart';

const _kMeasureSeconds = 30.0;
const _kSettleSeconds = 3.0; // first seconds are dropped while the camera adjusts

enum _Phase { starting, waitingForFinger, measuring, result, error }

/// Measures heart rate with the camera and torch. Pops with true when a
/// reading was saved.
class HeartRateMeasureScreen extends ConsumerStatefulWidget {
  const HeartRateMeasureScreen({super.key});

  @override
  ConsumerState<HeartRateMeasureScreen> createState() => _MeasureState();
}

class _MeasureState extends ConsumerState<HeartRateMeasureScreen> with WidgetsBindingObserver {
  CameraController? _cam;
  _Phase _phase = _Phase.starting;
  String? _error;
  bool _needsSettings = false;

  final _samples = <PpgSample>[];
  final _clock = Stopwatch();
  int _noFingerFrames = 0;
  DateTime _lastUi = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastWave = DateTime.fromMillisecondsSinceEpoch(0);
  double _progress = 0; // 0..1
  List<double> _wave = const [];
  String _hint = 'Cover the camera lens and the flash with your fingertip.';

  PpgResult? _result;
  bool _resting = true;
  bool _saving = false;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_start);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Release the camera and torch if the user leaves the app mid-measurement.
    if (state != AppLifecycleState.resumed &&
        (_phase == _Phase.measuring || _phase == _Phase.waitingForFinger)) {
      _stopCamera();
      if (mounted) {
        setState(() {
          _phase = _Phase.error;
          _error = 'Measurement stopped because the app was closed. Try again.';
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopCamera();
    super.dispose();
  }

  Future<void> _start() async {
    _samples.clear();
    _clock
      ..stop()
      ..reset();
    _noFingerFrames = 0;
    _progress = 0;
    _wave = const [];
    _result = null;
    _needsSettings = false;
    if (mounted) {
      setState(() {
        _phase = _Phase.starting;
        _hint = 'Cover the camera lens and the flash with your fingertip.';
      });
    }

    if (!_supported) {
      _fail('Heart rate measurement needs the camera of an Android or iOS phone.');
      return;
    }
    final perm = await Permission.camera.request();
    if (!perm.isGranted) {
      _needsSettings = perm.isPermanentlyDenied;
      _fail('Camera permission is needed to measure heart rate. '
          '${perm.isPermanentlyDenied ? 'Open the app settings and allow the camera.' : 'Tap Try again and allow it.'}');
      return;
    }
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        _fail('No camera found on this device.');
        return;
      }
      final back = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cams.first);
      final c = CameraController(
        back,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: defaultTargetPlatform == TargetPlatform.iOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.yuv420,
      );
      _cam = c;
      await c.initialize();
      if (!mounted) {
        await _stopCamera();
        return;
      }
      try {
        await c.setFlashMode(FlashMode.torch);
      } catch (_) {
        // No torch: the phone's light may still be enough in a bright room.
      }
      await c.startImageStream(_onFrame);
      if (mounted) setState(() => _phase = _Phase.waitingForFinger);
    } on CameraException catch (e) {
      _needsSettings = e.code.contains('Denied');
      _fail('Could not start the camera (${e.description ?? e.code}).');
    } catch (e) {
      _fail('Could not start the camera.');
    }
  }

  void _onFrame(CameraImage image) {
    if (!mounted || (_phase != _Phase.waitingForFinger && _phase != _Phase.measuring)) return;
    final rgb = meanFrameColor(image);
    if (rgb == null) return;

    if (!Ppg.fingerPresent(rgb)) {
      _noFingerFrames++;
      // Ignore one or two glitchy frames before deciding the finger moved.
      if (_noFingerFrames >= 6) {
        if (_phase == _Phase.measuring) {
          _samples.clear();
          _clock
            ..stop()
            ..reset();
          _progress = 0;
          _wave = const [];
          setState(() {
            _phase = _Phase.waitingForFinger;
            _hint = 'Finger moved. Cover the lens and the flash fully, then hold still.';
          });
        }
      }
      return;
    }
    _noFingerFrames = 0;

    if (_phase == _Phase.waitingForFinger) {
      _clock
        ..reset()
        ..start();
      setState(() {
        _phase = _Phase.measuring;
        _hint = 'Hold still. Rest your hand on a table and breathe normally.';
      });
    }

    final t = _clock.elapsedMicroseconds / 1e6;
    _samples.add(PpgSample(t, rgb.r));

    final now = DateTime.now();
    if (now.difference(_lastWave).inMilliseconds > 250) {
      _lastWave = now;
      _wave = Ppg.liveWave(_samples);
    }
    if (now.difference(_lastUi).inMilliseconds > 100) {
      _lastUi = now;
      setState(() => _progress = (t / _kMeasureSeconds).clamp(0, 1));
    }
    if (t >= _kMeasureSeconds) _finish();
  }

  Future<void> _finish() async {
    if (_phase != _Phase.measuring) return;
    _phase = _Phase.result; // stop handling frames at once
    final usable = _samples.where((s) => s.t >= _kSettleSeconds).toList();
    await _stopCamera();
    final r = Ppg.analyze(usable);
    if (!mounted) return;
    setState(() {
      _result = r;
      _progress = 1;
    });
  }

  Future<void> _stopCamera() async {
    final c = _cam;
    _cam = null;
    if (c == null) return;
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
    } catch (_) {}
    try {
      await c.setFlashMode(FlashMode.off);
    } catch (_) {}
    try {
      await c.dispose();
    } catch (_) {}
  }

  void _fail(String msg) {
    _stopCamera();
    if (!mounted) return;
    setState(() {
      _phase = _Phase.error;
      _error = msg;
    });
  }

  Future<void> _save() async {
    final r = _result;
    if (r == null || !r.ok || _saving) return;
    setState(() => _saving = true);
    await ref
        .read(heartRateReadingsProvider.notifier)
        .add(bpm: r.bpm!, confidence: r.confidence, resting: _resting);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Measure heart rate')),
      body: SafeArea(
        child: switch (_phase) {
          _Phase.starting => const Center(child: CircularProgressIndicator()),
          _Phase.error => _errorView(context),
          _Phase.result => _resultView(context),
          _ => _measureView(context),
        },
      ),
    );
  }

  Widget _errorView(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.amber),
              const SizedBox(height: 14),
              Text(_error ?? 'Something went wrong.', textAlign: TextAlign.center),
              const SizedBox(height: 18),
              if (_needsSettings)
                OutlinedButton(onPressed: openAppSettings, child: const Text('Open app settings')),
              if (_supported) ...[
                const SizedBox(height: 8),
                FilledButton(onPressed: _start, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      );

  Widget _measureView(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final measuring = _phase == _Phase.measuring;
    final secondsLeft = (_kMeasureSeconds * (1 - _progress)).ceil();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ProgressRing(
            value: _progress,
            size: 220,
            strokeWidth: 14,
            color: AppColors.fat,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(measuring ? Icons.favorite : Icons.fingerprint,
                    color: AppColors.fat, size: 40),
                const SizedBox(height: 6),
                Text(measuring ? '$secondsLeft s' : 'Place finger',
                    style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(_hint, textAlign: TextAlign.center, style: text.bodyLarge),
        const SizedBox(height: 18),
        Card(
          child: SizedBox(
            height: 110,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: CustomPaint(
                painter: _WavePainter(_wave, AppColors.fat),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const _TipCard(),
        const SizedBox(height: 14),
        OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Cancel'))),
      ],
    );
  }

  Widget _resultView(BuildContext context) {
    final r = _result;
    final text = Theme.of(context).textTheme;
    if (r == null) return const Center(child: CircularProgressIndicator());
    if (!r.ok) {
      final msg = switch (r.issue) {
        PpgIssue.noSignal =>
          'No heartbeat signal was found. Cover the lens and flash fully with your fingertip and press lightly.',
        PpgIssue.unstable =>
          'The signal was too uneven to read. Keep your finger still, press lightly and try again.',
        PpgIssue.outOfRange =>
          'The reading was outside the normal range, so it was not saved. Try again.',
        _ => 'The recording was too short. Try again.',
      };
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.heart_broken_outlined, size: 48, color: Colors.amber),
              const SizedBox(height: 14),
              Text(msg, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              FilledButton(onPressed: _start, child: const Text('Measure again')),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.favorite, color: AppColors.fat, size: 36),
                Text('${r.bpm}',
                    style: text.displayLarge?.copyWith(fontWeight: FontWeight.w800)),
                Text('beats per minute', style: text.bodyMedium),
                const SizedBox(height: 10),
                Text(Ppg.restingCategory(r.bpm!), style: text.titleSmall),
                const SizedBox(height: 4),
                Text('${Ppg.confidenceLabel(r.confidence)}  -  ${(r.confidence * 100).round()}%',
                    style: text.bodySmall),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          value: _resting,
          onChanged: (v) => setState(() => _resting = v ?? true),
          title: const Text('I was resting for at least 5 minutes'),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        const HeartRateDisclaimer(compact: true),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _saving ? null : _save, child: const Text('Save reading')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _start, child: const Text('Measure again')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Discard')),
      ],
    );
  }
}

/// "Wellness estimate, not a medical device" notice.
class HeartRateDisclaimer extends StatelessWidget {
  const HeartRateDisclaimer({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => Card(
        color: Colors.amber.withValues(alpha: 0.14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: Colors.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Text(compact
                    ? 'Wellness estimate only. This is not a medical device and does not replace a doctor. '
                        'If you feel unwell, or a reading worries you, see a doctor.'
                    : 'This is a wellness estimate made with your phone camera. It is not a medical device, '
                        'can be wrong, and must not be used to diagnose or treat anything. '
                        'If you feel unwell, or a reading worries you, see a doctor.'),
              ),
            ],
          ),
        ),
      );
}

class _TipCard extends StatelessWidget {
  const _TipCard();
  @override
  Widget build(BuildContext context) => const Card(
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('For a good reading', style: TextStyle(fontWeight: FontWeight.w700)),
              SizedBox(height: 6),
              Text('- Sit still and rest your hand on a table.\n'
                  '- Cover the back camera and the flash with your fingertip.\n'
                  '- Press lightly. Pressing hard blocks the blood flow.\n'
                  '- Keep your finger warm and do not talk or move.'),
            ],
          ),
        ),
      );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.wave, this.color);
  final List<double> wave;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    canvas.drawLine(
      Offset(0, mid),
      Offset(size.width, mid),
      Paint()
        ..color = color.withValues(alpha: 0.2)
        ..strokeWidth = 1,
    );
    if (wave.length < 2) return;
    final path = Path();
    for (var i = 0; i < wave.length; i++) {
      final x = size.width * i / (wave.length - 1);
      final y = mid - wave[i] * (size.height / 2 - 6);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.wave != wave;
}
