import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/clock/clock.dart';
import '../../../data/db/app_database.dart';
import '../../../data/providers.dart';
import '../../../data/settings/app_settings.dart';
import 'break_calculator.dart';
import 'timer_state.dart';

class TimerController extends StateNotifier<TimerState> {
  TimerController({
    required AppDatabase database,
    required this._clock,
    required AppSettings Function() readSettings,
    this.onDataMutated,
    this.onPomodoroCompleted,
    this.onBreakCompleted,
    this.minSavedSessionSeconds = 60,
    Uuid? uuid,
  })  : _db = database,
        _readSettings = readSettings,
        _uuid = uuid ?? const Uuid(),
        super(_initialState(readSettings()));

  final AppDatabase _db;
  final Clock _clock;
  final AppSettings Function() _readSettings;
  final void Function()? onDataMutated;
  final void Function()? onPomodoroCompleted;
  final void Function()? onBreakCompleted;
  final int minSavedSessionSeconds;
  final Uuid _uuid;

  Timer? _ticker;
  bool _completing = false;

  static TimerState _initialState(AppSettings settings) {
    final planned = settings.defaultMode == FocusMode.pomodoro
        ? settings.effectivePomodoroFocusMinutes * 60
        : 0;
    return TimerState(
      mode: settings.defaultMode,
      phase: TimerPhase.idle,
      plannedDurationSeconds: planned,
      remainingSeconds: planned,
      tagId: settings.selectedTagId,
    );
  }

  /// Switch between Flowtime and Pomodoro when idle.
  void setMode(FocusMode mode) {
    if (!state.isIdle) return;
    final settings = _readSettings();
    final planned = mode == FocusMode.pomodoro
        ? settings.effectivePomodoroFocusMinutes * 60
        : 0;
    state = state.copyWith(
      mode: mode,
      plannedDurationSeconds: planned,
      remainingSeconds: planned,
      elapsedSeconds: 0,
      lastSessionTooShort: false,
    );
  }

  /// Sync idle display when Pomodoro preset or custom duration changes.
  void refreshIdleDuration() {
    if (!state.isIdle || state.mode != FocusMode.pomodoro) return;
    final planned = _readSettings().effectivePomodoroFocusMinutes * 60;
    state = state.copyWith(
      plannedDurationSeconds: planned,
      remainingSeconds: planned,
    );
  }

  /// Sync idle display when Pomodoro preset changes in settings.
  void refreshIdlePreset(PomodoroPreset preset) {
    if (!state.isIdle || state.mode != FocusMode.pomodoro) return;
    final settings = _readSettings();
    final planned = (preset == PomodoroPreset.custom
            ? settings.customPomodoroFocusMinutes
            : preset.focusMinutes) *
        60;
    state = state.copyWith(
      plannedDurationSeconds: planned,
      remainingSeconds: planned,
    );
  }

  void setTagId(String? tagId) {
    state = state.copyWith(tagId: () => tagId);
  }

  void startFocus() {
    if (!state.isIdle) return;
    final now = _clock.nowUtc();
    final settings = _readSettings();
    final planned = state.mode == FocusMode.pomodoro
        ? settings.effectivePomodoroFocusMinutes * 60
        : 0;

    state = state.copyWith(
      phase: TimerPhase.focusing,
      startedAtUtc: () => now,
      elapsedSeconds: 0,
      plannedDurationSeconds: planned,
      remainingSeconds: planned,
      interruptionsInternal: 0,
      interruptionsExternal: 0,
      lastCompletedSessionId: () => null,
      lastCompletedFocusSeconds: 0,
      lastSessionTooShort: false,
    );
    _startTicker();
  }

  void recordInternalInterruption() {
    if (!state.isFocusing) return;
    state = state.copyWith(
      interruptionsInternal: state.interruptionsInternal + 1,
    );
  }

  void recordExternalInterruption() {
    if (!state.isFocusing) return;
    state = state.copyWith(
      interruptionsExternal: state.interruptionsExternal + 1,
    );
  }

  /// Stops an active focus session.
  /// - In Flowtime: completes the session (if >= [minSavedSessionSeconds]) and starts recommended break.
  /// - In Pomodoro: if stopped early, treats as manual finish if >= [minSavedSessionSeconds]
  ///   or voided if [voided] is true.
  Future<void> stopFocus({bool voided = false}) async {
    if (!state.isFocusing || _completing) return;
    _completing = true;
    _stopTicker();

    try {
      final now = _clock.nowUtc();
      final started = state.startedAtUtc ?? now;
      final elapsed = now.difference(started).inSeconds.clamp(0, 86400);

      if (elapsed < minSavedSessionSeconds) {
        _resetToIdle(tooShort: !voided);
        return;
      }

      final settings = _readSettings();
      final sessionId = _uuid.v4();

      if (voided) {
        await _db.insertSession(
          FocusSessionsCompanion.insert(
            id: sessionId,
            mode: state.mode.storageKey,
            tagId: Value(state.tagId),
            startedAt: started.millisecondsSinceEpoch,
            endedAt: now.millisecondsSinceEpoch,
            durationSeconds: elapsed,
            recommendedBreakSeconds: 0,
            interruptionsInternal: Value(state.interruptionsInternal),
            interruptionsExternal: Value(state.interruptionsExternal),
            status: const Value('voided'),
            pomodoroPreset: Value(
              state.mode == FocusMode.pomodoro
                  ? settings.effectivePomodoroLabel
                  : null,
            ),
            updatedAt: now.millisecondsSinceEpoch,
          ),
        );
        _resetToIdle(tooShort: false);
        return;
      }

      int breakMinutes;
      bool isLong = false;
      int nextCycles = state.pomodoroCompletedCycles;

      if (state.mode == FocusMode.flowtime) {
        breakMinutes = BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: elapsed,
          formula: settings.flowtimeFormula,
        );
      } else {
        nextCycles += 1;
        isLong = nextCycles > 0 && nextCycles % 4 == 0;
        breakMinutes = isLong
            ? settings.pomodoroLongBreakMinutes.clamp(5, 60)
            : settings.effectivePomodoroShortBreakMinutes;
      }

      final breakSeconds = breakMinutes * 60;

      await _db.insertSession(
        FocusSessionsCompanion.insert(
          id: sessionId,
          mode: state.mode.storageKey,
          tagId: Value(state.tagId),
          startedAt: started.millisecondsSinceEpoch,
          endedAt: now.millisecondsSinceEpoch,
          durationSeconds: elapsed,
          recommendedBreakSeconds: breakSeconds,
          interruptionsInternal: Value(state.interruptionsInternal),
          interruptionsExternal: Value(state.interruptionsExternal),
          status: const Value('completed'),
          pomodoroPreset: Value(
            state.mode == FocusMode.pomodoro
                ? settings.effectivePomodoroLabel
                : null,
          ),
          updatedAt: now.millisecondsSinceEpoch,
        ),
      );

      state = state.copyWith(
        phase: TimerPhase.breaking,
        startedAtUtc: () => now,
        elapsedSeconds: 0,
        plannedDurationSeconds: breakSeconds,
        remainingSeconds: breakSeconds,
        pomodoroCompletedCycles: nextCycles,
        isLongBreak: isLong,
        lastCompletedSessionId: () => sessionId,
        lastCompletedFocusSeconds: elapsed,
        lastSessionTooShort: false,
      );
      onDataMutated?.call();
      _startTicker();
    } finally {
      _completing = false;
    }
  }

  /// Adjusts active break duration by [deltaMinutes] (e.g. -2 or +2),
  /// keeping at least 60 seconds remaining.
  void adjustBreakMinutes(int deltaMinutes) {
    if (!state.isBreaking) return;
    final now = _clock.nowUtc();
    final started = state.startedAtUtc ?? now;
    final elapsedBreak = now.difference(started).inSeconds.clamp(0, 86400);
    final newPlanned =
        (state.plannedDurationSeconds + deltaMinutes * 60).clamp(
      elapsedBreak + 60,
      90 * 60,
    );
    final newRemaining = (newPlanned - elapsedBreak).clamp(0, 90 * 60);

    state = state.copyWith(
      plannedDurationSeconds: newPlanned,
      remainingSeconds: newRemaining,
    );
  }

  /// Saves the "Bu X dakikada ne yaptın?" note for the just-completed session.
  Future<void> saveBreakNote(String note) async {
    final sessionId = state.lastCompletedSessionId;
    if (sessionId == null) return;
    await _db.updateSessionNote(
      sessionId: sessionId,
      note: note,
      updatedAtMs: _clock.nowUtc().millisecondsSinceEpoch,
    );
    onDataMutated?.call();
  }

  Future<void> endOrSkipBreak() async {
    if (!state.isBreaking) return;
    _stopTicker();
    final now = _clock.nowUtc();
    final started = state.startedAtUtc ?? now;
    final actualBreak = now.difference(started).inSeconds.clamp(0, 86400);

    final sessionId = state.lastCompletedSessionId;
    if (sessionId != null) {
      await _db.updateSessionBreakTaken(
        sessionId: sessionId,
        actualBreakSeconds: actualBreak,
        updatedAtMs: now.millisecondsSinceEpoch,
      );
    }
    _resetToIdle(tooShort: false);
  }

  /// Wall-clock tick — public for deterministic unit tests.
  Future<void> tick() async {
    final started = state.startedAtUtc;
    if (started == null) return;
    final now = _clock.nowUtc();
    final elapsed = now.difference(started).inSeconds.clamp(0, 86400);

    if (state.isFocusing) {
      if (state.mode == FocusMode.flowtime) {
        if (elapsed != state.elapsedSeconds) {
          state = state.copyWith(elapsedSeconds: elapsed);
        }
      } else {
        final remaining =
            (state.plannedDurationSeconds - elapsed).clamp(0, 86400);
        if (remaining != state.remainingSeconds ||
            elapsed != state.elapsedSeconds) {
          state = state.copyWith(
            elapsedSeconds: elapsed,
            remainingSeconds: remaining,
          );
        }
        if (remaining <= 0) {
          await stopFocus(voided: false);
          onPomodoroCompleted?.call();
        }
      }
    } else if (state.isBreaking) {
      final remaining =
          (state.plannedDurationSeconds - elapsed).clamp(0, 86400);
      if (remaining != state.remainingSeconds ||
          elapsed != state.elapsedSeconds) {
        state = state.copyWith(
          elapsedSeconds: elapsed,
          remainingSeconds: remaining,
        );
      }
      if (remaining <= 0) {
        await endOrSkipBreak();
        onBreakCompleted?.call();
      }
    }
  }

  void _resetToIdle({required bool tooShort}) {
    final settings = _readSettings();
    final planned = state.mode == FocusMode.pomodoro
        ? settings.effectivePomodoroFocusMinutes * 60
        : 0;
    state = state.copyWith(
      phase: TimerPhase.idle,
      startedAtUtc: () => null,
      elapsedSeconds: 0,
      plannedDurationSeconds: planned,
      remainingSeconds: planned,
      interruptionsInternal: 0,
      interruptionsExternal: 0,
      isLongBreak: false,
      lastSessionTooShort: tooShort,
    );
  }

  void _startTicker() {
    _stopTicker();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      unawaited(tick());
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}

final timerControllerProvider =
    StateNotifierProvider<TimerController, TimerState>((ref) {
  final bridge = ref.watch(platformTimerBridgeProvider);
  final controller = TimerController(
    database: ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
    readSettings: () => ref.read(settingsProvider),
    onDataMutated: () => ref.read(syncControllerProvider.notifier).scheduleSync(),
    onPomodoroCompleted: () {
      unawaited(bridge.notifyPomodoroCompleted());
      if (ref.read(settingsProvider).alarmSoundEnabled) {
        unawaited(ref.read(alarmSoundServiceProvider).playChime());
      }
    },
    onBreakCompleted: () {
      unawaited(bridge.notifyBreakCompleted());
      if (ref.read(settingsProvider).alarmSoundEnabled) {
        unawaited(ref.read(alarmSoundServiceProvider).playChime());
      }
    },
  );
  ref.listen<AppSettings>(settingsProvider, (prev, next) {
    if (prev?.pomodoroPreset != next.pomodoroPreset ||
        prev?.customPomodoroFocusMinutes != next.customPomodoroFocusMinutes) {
      controller.refreshIdleDuration();
    }
  });
  return controller;
});
