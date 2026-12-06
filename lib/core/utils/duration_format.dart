/// Formatting helpers for chronometer readouts and compact summaries.
String formatChronometer(int totalSeconds) {
  final clamped = totalSeconds < 0 ? 0 : totalSeconds;
  final hours = clamped ~/ 3600;
  final minutes = (clamped % 3600) ~/ 60;
  final seconds = clamped % 60;

  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final hh = hours.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }
  return '$mm:$ss';
}

/// Returns rounded whole minutes (minimum 1 if > 0 seconds, or 0 if 0).
int secondsToDisplayMinutes(int totalSeconds) {
  if (totalSeconds <= 0) return 0;
  return (totalSeconds / 60).round().clamp(1, 100000);
}
