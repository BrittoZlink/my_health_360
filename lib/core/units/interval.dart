/// Limits for the "every N seconds" settings (step count and GPS).
const kMinIntervalSec = 1;
const kMaxIntervalSec = 3600;

/// "1 second", "30 seconds", "5 min", "1 min 30 s", "1 hour".
String formatInterval(int sec) {
  if (sec == 1) return '1 second';
  if (sec < 60) return '$sec seconds';
  if (sec == 3600) return '1 hour';
  final s = sec % 60;
  return s == 0 ? '${sec ~/ 60} min' : '${sec ~/ 60} min $s s';
}

/// The typed text as seconds, or null when it is not a whole number in range.
int? parseInterval(String text) {
  final n = int.tryParse(text.trim());
  return n == null || n < kMinIntervalSec || n > kMaxIntervalSec ? null : n;
}
