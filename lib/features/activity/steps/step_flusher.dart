import 'dart:async';

import '../../../core/storage/storage.dart' show dayKey;

/// Saves step readings at most once per [interval] instead of on every step.
///
/// The sensor counter only goes up, so the newest reading contains all earlier
/// ones and nothing is lost by skipping the readings in between. A waiting
/// reading keeps the time it arrived, so steps before midnight stay on their
/// own day even when they are saved later.
class StepFlusher {
  StepFlusher({required this.interval, required this.save, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  Duration interval;

  /// Stores one reading (counter value and the time it was taken).
  final Future<void> Function(int counter, DateTime at) save;
  final DateTime Function() _clock;

  int? _counter;
  DateTime? _at;
  DateTime? _lastSave;
  Timer? _timer;

  /// Saves run one after the other, because each one reads and rewrites the history.
  Future<void> _queue = Future.value();

  bool get hasPending => _counter != null;

  void onReading(int counter) {
    final now = _clock();
    final at = _at;
    if (at != null && dayKey(at) != dayKey(now)) flush(); // a new day started
    _counter = counter;
    _at = now;
    final last = _lastSave;
    final wait = last == null ? Duration.zero : interval - now.difference(last);
    if (wait <= Duration.zero || wait > interval) {
      flush(); // due (or the phone's clock was moved back)
    } else {
      _timer ??= Timer(wait, flush);
    }
  }

  /// Saves the waiting reading now. Completes when every save has finished.
  Future<void> flush() {
    _timer?.cancel();
    _timer = null;
    final counter = _counter;
    final at = _at;
    if (counter != null && at != null) {
      _counter = null;
      _at = null;
      _lastSave = _clock();
      _queue = _queue.then((_) => save(counter, at)).catchError((_) {});
    }
    return _queue;
  }

  void setInterval(Duration value) {
    interval = value;
    flush();
  }

  Future<void> dispose() => flush();
}
