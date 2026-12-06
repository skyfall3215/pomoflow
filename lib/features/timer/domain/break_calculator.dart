import '../../../data/settings/app_settings.dart';

class BreakCalculator {
  /// Calculates recommended Flowtime break in minutes.
  ///
  /// - [FlowtimeBreakFormula.ratio20]: 20% of focus time (1 min break per 5 min focus),
  ///   rounded to nearest minute, minimum 1 min if focusSeconds > 0.
  /// - [FlowtimeBreakFormula.readBivens]: Zoe Read-Bivens table:
  ///   <=25m -> 5m, 25-50m -> 8m, 50-90m -> 10m, >90m -> 15m.
  static int flowtimeBreakMinutes({
    required int focusSeconds,
    required FlowtimeBreakFormula formula,
  }) {
    if (focusSeconds <= 0) return 0;

    return switch (formula) {
      FlowtimeBreakFormula.ratio20 =>
        (focusSeconds / 300).round().clamp(1, 60),
      FlowtimeBreakFormula.readBivens => _readBivensMinutes(focusSeconds),
    };
  }

  static int _readBivensMinutes(int focusSeconds) {
    if (focusSeconds <= 25 * 60) return 5;
    if (focusSeconds <= 50 * 60) return 8;
    if (focusSeconds <= 90 * 60) return 10;
    return 15;
  }

  /// Calculates Pomodoro break duration in minutes based on completed cycles.
  /// Every 4th completed Pomodoro triggers the configured long break.
  static ({int minutes, bool isLong}) pomodoroBreak({
    required PomodoroPreset preset,
    required int completedCycles,
    required int longBreakMinutes,
  }) {
    final isLong = completedCycles > 0 && completedCycles % 4 == 0;
    return (
      minutes: isLong ? longBreakMinutes.clamp(15, 30) : preset.shortBreakMinutes,
      isLong: isLong,
    );
  }
}
