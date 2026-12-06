import 'package:flutter/foundation.dart';
import '../../../data/settings/app_settings.dart';

enum TimerPhase {
  idle,
  focusing,
  breaking,
}

@immutable
class TimerState {
  const TimerState({
    this.mode = FocusMode.flowtime,
    this.phase = TimerPhase.idle,
    this.startedAtUtc,
    this.elapsedSeconds = 0,
    this.remainingSeconds = 0,
    this.plannedDurationSeconds = 0,
    this.tagId,
    this.interruptionsInternal = 0,
    this.interruptionsExternal = 0,
    this.pomodoroCompletedCycles = 0,
    this.isLongBreak = false,
    this.lastCompletedSessionId,
    this.lastCompletedFocusSeconds = 0,
    this.lastSessionTooShort = false,
  });

  final FocusMode mode;
  final TimerPhase phase;
  final DateTime? startedAtUtc;
  final int elapsedSeconds;
  final int remainingSeconds;
  final int plannedDurationSeconds;
  final String? tagId;
  final int interruptionsInternal;
  final int interruptionsExternal;
  final int pomodoroCompletedCycles;
  final bool isLongBreak;
  final String? lastCompletedSessionId;
  final int lastCompletedFocusSeconds;
  final bool lastSessionTooShort;

  bool get isIdle => phase == TimerPhase.idle;
  bool get isFocusing => phase == TimerPhase.focusing;
  bool get isBreaking => phase == TimerPhase.breaking;

  /// Number of Flowtime silent thresholds passed (25 / 50 / 90 min).
  int get flowtimeThresholdsPassed {
    if (elapsedSeconds >= 90 * 60) return 3;
    if (elapsedSeconds >= 50 * 60) return 2;
    if (elapsedSeconds >= 25 * 60) return 1;
    return 0;
  }

  /// Current 1..4 Pomodoro cycle indicator.
  int get currentPomodoroCycle => (pomodoroCompletedCycles % 4) + 1;

  TimerState copyWith({
    FocusMode? mode,
    TimerPhase? phase,
    DateTime? Function()? startedAtUtc,
    int? elapsedSeconds,
    int? remainingSeconds,
    int? plannedDurationSeconds,
    String? Function()? tagId,
    int? interruptionsInternal,
    int? interruptionsExternal,
    int? pomodoroCompletedCycles,
    bool? isLongBreak,
    String? Function()? lastCompletedSessionId,
    int? lastCompletedFocusSeconds,
    bool? lastSessionTooShort,
  }) {
    return TimerState(
      mode: mode ?? this.mode,
      phase: phase ?? this.phase,
      startedAtUtc:
          startedAtUtc != null ? startedAtUtc() : this.startedAtUtc,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      plannedDurationSeconds:
          plannedDurationSeconds ?? this.plannedDurationSeconds,
      tagId: tagId != null ? tagId() : this.tagId,
      interruptionsInternal:
          interruptionsInternal ?? this.interruptionsInternal,
      interruptionsExternal:
          interruptionsExternal ?? this.interruptionsExternal,
      pomodoroCompletedCycles:
          pomodoroCompletedCycles ?? this.pomodoroCompletedCycles,
      isLongBreak: isLongBreak ?? this.isLongBreak,
      lastCompletedSessionId: lastCompletedSessionId != null
          ? lastCompletedSessionId()
          : this.lastCompletedSessionId,
      lastCompletedFocusSeconds:
          lastCompletedFocusSeconds ?? this.lastCompletedFocusSeconds,
      lastSessionTooShort: lastSessionTooShort ?? this.lastSessionTooShort,
    );
  }
}
