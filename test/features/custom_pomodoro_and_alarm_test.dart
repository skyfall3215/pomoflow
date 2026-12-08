import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pomoflow/app.dart';
import 'package:pomoflow/core/clock/clock.dart';
import 'package:pomoflow/data/db/app_database.dart';
import 'package:pomoflow/data/providers.dart';
import 'package:pomoflow/data/settings/app_settings.dart';
import 'package:pomoflow/data/settings/settings_repository.dart';
import 'package:pomoflow/features/timer/domain/timer_controller.dart';
import 'package:pomoflow/features/timer/domain/timer_state.dart';
import 'package:pomoflow/platform/alarm_sound_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StepClock extends Clock {
  _StepClock(this._nowUtc);
  DateTime _nowUtc;

  void advance(Duration d) => _nowUtc = _nowUtc.add(d);

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  DateTime nowLocal() => _nowUtc.toLocal();
}

class _SpyAlarmSoundService implements AlarmSoundService {
  int playCount = 0;
  bool disposed = false;

  @override
  Future<void> playChime() async {
    playCount += 1;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr');
  });

  group('Custom Pomodoro, AMOLED, and Alarm settings persistence', () {
    test('defaults load cleanly when new keys are absent (backward compat)',
        () async {
      SharedPreferences.setMockInitialValues({
        'settings.pomodoro_preset': '50/10',
      });
      final prefs = await SharedPreferences.getInstance();
      final loaded = SettingsRepository(prefs).load();

      expect(loaded.pomodoroPreset, PomodoroPreset.p50_10);
      expect(loaded.customPomodoroFocusMinutes, 25);
      expect(loaded.customPomodoroShortBreakMinutes, 5);
      expect(loaded.effectivePomodoroFocusMinutes, 50);
      expect(loaded.effectivePomodoroShortBreakMinutes, 10);
      expect(loaded.effectivePomodoroLabel, '50/10');
      expect(loaded.pomodoroLongBreakMinutes, 15);
      expect(loaded.amoledMode, isFalse);
      expect(loaded.alarmSoundEnabled, isTrue);
    });

    test('persists custom Pomodoro durations, clamping, AMOLED, and alarm flag',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(settingsProvider.notifier);

      await ctrl.setCustomPomodoroDurations(
        focusMinutes: 40,
        shortBreakMinutes: 8,
      );
      await ctrl.setPomodoroLongBreakMinutes(45);
      await ctrl.setAmoledMode(true);
      await ctrl.setAlarmSoundEnabled(false);

      final state = container.read(settingsProvider);
      expect(state.pomodoroPreset, PomodoroPreset.custom);
      expect(state.customPomodoroFocusMinutes, 40);
      expect(state.customPomodoroShortBreakMinutes, 8);
      expect(state.effectivePomodoroFocusMinutes, 40);
      expect(state.effectivePomodoroShortBreakMinutes, 8);
      expect(state.effectivePomodoroLabel, '40/8');
      expect(state.pomodoroLongBreakMinutes, 45);
      expect(state.amoledMode, isTrue);
      expect(state.alarmSoundEnabled, isFalse);

      // Reload from SharedPreferences
      final reloaded = SettingsRepository(prefs).load();
      expect(reloaded.pomodoroPreset, PomodoroPreset.custom);
      expect(reloaded.customPomodoroFocusMinutes, 40);
      expect(reloaded.customPomodoroShortBreakMinutes, 8);
      expect(reloaded.effectivePomodoroLabel, '40/8');
      expect(reloaded.pomodoroLongBreakMinutes, 45);
      expect(reloaded.amoledMode, isTrue);
      expect(reloaded.alarmSoundEnabled, isFalse);

      // Verify clamping bounds
      await ctrl.setCustomPomodoroDurations(
        focusMinutes: 2,
        shortBreakMinutes: 0,
      );
      expect(container.read(settingsProvider).customPomodoroFocusMinutes, 5);
      expect(
        container.read(settingsProvider).customPomodoroShortBreakMinutes,
        1,
      );

      await ctrl.setCustomPomodoroDurations(
        focusMinutes: 999,
        shortBreakMinutes: 99,
      );
      expect(container.read(settingsProvider).customPomodoroFocusMinutes, 120);
      expect(
        container.read(settingsProvider).customPomodoroShortBreakMinutes,
        45,
      );

      await ctrl.setPomodoroLongBreakMinutes(1);
      expect(container.read(settingsProvider).pomodoroLongBreakMinutes, 5);
      await ctrl.setPomodoroLongBreakMinutes(120);
      expect(container.read(settingsProvider).pomodoroLongBreakMinutes, 60);
    });
  });

  group('TimerController custom Pomodoro + alarm sound integration', () {
    test(
        'uses custom focus/short/long break, refreshes idle timer, and respects alarmSoundEnabled',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final clock = _StepClock(DateTime.utc(2026, 12, 8, 9, 0, 0));
      final spyAlarm = _SpyAlarmSoundService();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
          alarmSoundServiceProvider.overrideWithValue(spyAlarm),
        ],
      );
      addTearDown(container.dispose);

      final settingsCtrl = container.read(settingsProvider.notifier);
      final timerCtrl = container.read(timerControllerProvider.notifier);

      // Switch to Pomodoro mode
      timerCtrl.setMode(FocusMode.pomodoro);
      expect(container.read(timerControllerProvider).remainingSeconds, 25 * 60);

      // Change to custom 35/7 with 40 min long break -> idle timer updates immediately
      await settingsCtrl.setCustomPomodoroDurations(
        focusMinutes: 35,
        shortBreakMinutes: 7,
      );
      await settingsCtrl.setPomodoroLongBreakMinutes(40);
      expect(container.read(timerControllerProvider).remainingSeconds, 35 * 60);
      expect(
        container.read(timerControllerProvider).plannedDurationSeconds,
        35 * 60,
      );

      // Update custom focus again -> idle timer refreshes automatically
      await settingsCtrl.setCustomPomodoroDurations(
        focusMinutes: 30,
        shortBreakMinutes: 7,
      );
      expect(container.read(timerControllerProvider).remainingSeconds, 30 * 60);

      // Alarm enabled (default true): complete Pomodoro + complete Break -> 2 chimes
      timerCtrl.startFocus();
      clock.advance(const Duration(minutes: 30));
      await timerCtrl.tick();

      expect(container.read(timerControllerProvider).phase, TimerPhase.breaking);
      expect(
        container.read(timerControllerProvider).plannedDurationSeconds,
        7 * 60,
      );
      expect(spyAlarm.playCount, 1);

      // Verify saved session records custom preset label '30/7'
      final sessions = await db.getSessionsInRange(
        startUtcMs: DateTime.utc(2026, 12, 8).millisecondsSinceEpoch,
        endExclusiveUtcMs: DateTime.utc(2026, 12, 9).millisecondsSinceEpoch,
      );
      expect(sessions.length, 1);
      expect(sessions.first.pomodoroPreset, '30/7');
      expect(sessions.first.recommendedBreakSeconds, 7 * 60);

      // Complete break -> triggers second chime
      clock.advance(const Duration(minutes: 7));
      await timerCtrl.tick();
      expect(container.read(timerControllerProvider).isIdle, isTrue);
      expect(spyAlarm.playCount, 2);

      // Disable alarm sound -> neither Pomodoro nor Break completion plays chime
      await settingsCtrl.setAlarmSoundEnabled(false);

      // Complete cycles 2, 3, and 4 (cycle 4 should trigger 40-minute long break)
      for (var cycle = 2; cycle <= 4; cycle++) {
        timerCtrl.startFocus();
        clock.advance(const Duration(minutes: 30));
        await timerCtrl.tick();

        final st = container.read(timerControllerProvider);
        expect(st.isBreaking, isTrue);
        if (cycle < 4) {
          expect(st.isLongBreak, isFalse);
          expect(st.plannedDurationSeconds, 7 * 60);
          clock.advance(const Duration(minutes: 7));
        } else {
          expect(st.isLongBreak, isTrue);
          expect(st.plannedDurationSeconds, 40 * 60);
          clock.advance(const Duration(minutes: 40));
        }
        await timerCtrl.tick();
        expect(container.read(timerControllerProvider).isIdle, isTrue);
      }

      // Still 2 chimes total because alarmSoundEnabled was false
      expect(spyAlarm.playCount, 2);
    });
  });

  group('SettingsScreen controls', () {
    testWidgets(
        'AMOLED switch, custom Pomodoro steppers, alarm switch & test button work',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final spyAlarm = _SpyAlarmSoundService();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          alarmSoundServiceProvider.overrideWithValue(spyAlarm),
        ],
      );
      addTearDown(container.dispose);

      // Set timer to Pomodoro idle so we can verify idle refresh from Settings
      container
          .read(timerControllerProvider.notifier)
          .setMode(FocusMode.pomodoro);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const PomoflowApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Settings tab
      await tester.tap(find.byKey(const Key('nav_tab_2')));
      await tester.pumpAndSettle();

      // Toggle AMOLED switch
      final amoledSwitch = find.byKey(const Key('settings_amoled_switch'));
      await tester.scrollUntilVisible(
        amoledSwitch,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(amoledSwitch);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).amoledMode, isTrue);
      expect(SettingsRepository(prefs).load().amoledMode, isTrue);

      // Select Custom Pomodoro preset ('Özel')
      final customChip = find.byKey(const Key('pomodoro_preset_custom'));
      await tester.scrollUntilVisible(
        customChip,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(customChip);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('custom_pomodoro_controls')), findsOneWidget);

      // Increment focus minutes (25 -> 26) and short break minutes (5 -> 6)
      final focusPlus = find.byKey(const Key('custom_focus_plus_button'));
      await tester.scrollUntilVisible(
        focusPlus,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(focusPlus);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).customPomodoroFocusMinutes, 26);
      expect(container.read(timerControllerProvider).remainingSeconds, 26 * 60);

      final breakPlus = find.byKey(const Key('custom_short_break_plus_button'));
      await tester.scrollUntilVisible(
        breakPlus,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(breakPlus);
      await tester.pumpAndSettle();
      expect(
        container.read(settingsProvider).customPomodoroShortBreakMinutes,
        6,
      );

      // Toggle alarm sound switch and tap test button
      final alarmSwitch = find.byKey(const Key('settings_alarm_sound_switch'));
      await tester.scrollUntilVisible(
        alarmSwitch,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(alarmSwitch);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).alarmSoundEnabled, isFalse);
      expect(SettingsRepository(prefs).load().alarmSoundEnabled, isFalse);

      final testBtn = find.byKey(const Key('settings_alarm_sound_test_button'));
      await tester.scrollUntilVisible(
        testBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(testBtn);
      await tester.pumpAndSettle();
      expect(spyAlarm.playCount, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
    });
  });
}
