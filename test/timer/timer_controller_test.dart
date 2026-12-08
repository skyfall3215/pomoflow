import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomoflow/core/clock/clock.dart';
import 'package:pomoflow/data/db/app_database.dart';
import 'package:pomoflow/data/settings/app_settings.dart';
import 'package:pomoflow/features/timer/domain/timer_controller.dart';
import 'package:pomoflow/features/timer/domain/timer_state.dart';

class FakeClock extends Clock {
  FakeClock(this._nowUtc);

  DateTime _nowUtc;

  void advance(Duration d) {
    _nowUtc = _nowUtc.add(d);
  }

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  DateTime nowLocal() => _nowUtc.toLocal();
}

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late AppSettings settings;
  late TimerController controller;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = FakeClock(DateTime.utc(2026, 12, 6, 10, 0, 0));
    settings = const AppSettings();
    controller = TimerController(
      database: db,
      clock: clock,
      readSettings: () => settings,
    );
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  test('seeds 4 default tags with deterministic IDs', () async {
    final tags = await db.getActiveTags();
    expect(tags.map((t) => t.name).toList(), [
      'Mitoloji',
      'Areas',
      'Okuma',
      'Genel',
    ]);
    expect(tags.first.id, DefaultTags.mitolojiId);
  });

  test('Flowtime counts up, passes thresholds, saves session + note on break',
      () async {
    controller.setTagId(DefaultTags.mitolojiId);
    controller.startFocus();
    expect(controller.state.isFocusing, isTrue);

    clock.advance(const Duration(minutes: 50));
    await controller.tick();
    expect(controller.state.elapsedSeconds, 50 * 60);
    expect(controller.state.flowtimeThresholdsPassed, 2);

    await controller.stopFocus();
    expect(controller.state.phase, TimerPhase.breaking);
    expect(controller.state.plannedDurationSeconds, 10 * 60); // 20% of 50m
    expect(controller.state.lastCompletedSessionId, isNotNull);

    await controller.saveBreakNote('Bölüm 3 notlarını temize çektim.');
    controller.adjustBreakMinutes(2);
    expect(controller.state.plannedDurationSeconds, 12 * 60);

    clock.advance(const Duration(minutes: 4));
    await controller.endOrSkipBreak();
    expect(controller.state.isIdle, isTrue);

    final sessions = await db.getSessionsInRange(
      startUtcMs: DateTime.utc(2026, 12, 6).millisecondsSinceEpoch,
      endExclusiveUtcMs: DateTime.utc(2026, 12, 7).millisecondsSinceEpoch,
    );
    expect(sessions.length, 1);
    expect(sessions.first.durationSeconds, 50 * 60);
    expect(sessions.first.actualBreakSeconds, 4 * 60);
    expect(sessions.first.note, 'Bölüm 3 notlarını temize çektim.');
    expect(sessions.first.tagId, DefaultTags.mitolojiId);
    expect(sessions.first.syncDirty, isTrue);
  });

  test('Pomodoro auto-completes and triggers long break on 4th cycle',
      () async {
    controller.setMode(FocusMode.pomodoro);
    expect(controller.state.remainingSeconds, 25 * 60);

    for (var cycle = 1; cycle <= 4; cycle++) {
      controller.startFocus();
      clock.advance(const Duration(minutes: 25));
      await controller.tick();

      expect(controller.state.isBreaking, isTrue);
      if (cycle < 4) {
        expect(controller.state.isLongBreak, isFalse);
        expect(controller.state.plannedDurationSeconds, 5 * 60);
      } else {
        expect(controller.state.isLongBreak, isTrue);
        expect(controller.state.plannedDurationSeconds, 15 * 60);
      }
      await controller.endOrSkipBreak();
    }
  });

  test('Pomodoro external interruption + void marks session voided', () async {
    controller.setMode(FocusMode.pomodoro);
    controller.startFocus();
    clock.advance(const Duration(minutes: 10));
    controller.recordInternalInterruption();
    controller.recordExternalInterruption();

    await controller.stopFocus(voided: true);
    expect(controller.state.isIdle, isTrue);

    final sessions = await db.getSessionsInRange(
      startUtcMs: DateTime.utc(2026, 12, 6).millisecondsSinceEpoch,
      endExclusiveUtcMs: DateTime.utc(2026, 12, 7).millisecondsSinceEpoch,
    );
    expect(sessions.length, 1);
    expect(sessions.first.status, 'voided');
    expect(sessions.first.interruptionsInternal, 1);
    expect(sessions.first.interruptionsExternal, 1);
  });

  test('Pomodoro custom durations update idle timer and break length',
      () async {
    settings = const AppSettings(
      pomodoroPreset: PomodoroPreset.custom,
      customPomodoroFocusMinutes: 42,
      customPomodoroShortBreakMinutes: 9,
      pomodoroLongBreakMinutes: 35,
    );
    controller.setMode(FocusMode.pomodoro);
    expect(controller.state.remainingSeconds, 42 * 60);

    settings = settings.copyWith(customPomodoroFocusMinutes: 33);
    controller.refreshIdleDuration();
    expect(controller.state.remainingSeconds, 33 * 60);

    controller.startFocus();
    clock.advance(const Duration(minutes: 33));
    await controller.tick();

    expect(controller.state.isBreaking, isTrue);
    expect(controller.state.isLongBreak, isFalse);
    expect(controller.state.plannedDurationSeconds, 9 * 60);

    final sessions = await db.getSessionsInRange(
      startUtcMs: DateTime.utc(2026, 12, 6).millisecondsSinceEpoch,
      endExclusiveUtcMs: DateTime.utc(2026, 12, 7).millisecondsSinceEpoch,
    );
    expect(sessions.length, 1);
    expect(sessions.first.pomodoroPreset, '33/9');
  });
}
