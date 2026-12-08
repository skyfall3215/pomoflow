import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pomoflow/app.dart';
import 'package:pomoflow/core/clock/clock.dart';
import 'package:pomoflow/core/theme/pomoflow_theme.dart';
import 'package:pomoflow/core/theme/pomoflow_tokens.dart';
import 'package:pomoflow/data/db/app_database.dart';
import 'package:pomoflow/data/providers.dart';
import 'package:pomoflow/data/settings/app_settings.dart';
import 'package:pomoflow/features/shell/app_shell.dart';
import 'package:pomoflow/features/timer/presentation/widgets/amoled_clock_stage.dart';
import 'package:pomoflow/l10n/app_localizations.dart';
import 'package:pomoflow/platform/alarm_sound_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedClock extends Clock {
  _FixedClock(this._nowUtc);
  final DateTime _nowUtc;

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  DateTime nowLocal() => _nowUtc.toLocal();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr');
  });

  testWidgets(
    'Tablet landscape wide layout respects SafeArea top status bar, bottom taskbar, and horizontal cutouts',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final clock = _FixedClock(DateTime.utc(2026, 12, 8, 19, 21, 0));
      addTearDown(db.close);

      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            clockProvider.overrideWithValue(clock),
            alarmSoundServiceProvider.overrideWithValue(
              const NoopAlarmSoundService(),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: PomoflowTheme.build(PomoflowTokens.light, Brightness.light),
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(1280, 800),
                padding: EdgeInsets.only(
                  top: 32,
                  bottom: 48,
                  left: 16,
                  right: 16,
                ),
              ),
              child: AppShell(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header title and top tab bar must sit strictly below the 32px status bar
      // and inside horizontal cutouts.
      final titleRect = tester.getRect(find.text('Pomoflow'));
      final navTab0Rect = tester.getRect(find.byKey(const Key('nav_tab_0')));
      final navTab1Rect = tester.getRect(find.byKey(const Key('nav_tab_1')));
      final navTab2Rect = tester.getRect(find.byKey(const Key('nav_tab_2')));

      expect(titleRect.top, greaterThanOrEqualTo(32.0));
      expect(titleRect.left, greaterThanOrEqualTo(16.0));
      expect(navTab0Rect.top, greaterThanOrEqualTo(32.0));
      expect(navTab1Rect.top, greaterThanOrEqualTo(32.0));
      expect(navTab2Rect.top, greaterThanOrEqualTo(32.0));

      // Body content must respect bottom tablet taskbar (48px) and side cutouts (16px).
      final bodyRect = tester.getRect(find.byType(IndexedStack));
      expect(bodyRect.top, greaterThanOrEqualTo(32.0 + 56.0));
      expect(bodyRect.bottom, lessThanOrEqualTo(800.0 - 48.0));
      expect(bodyRect.left, greaterThanOrEqualTo(16.0));
      expect(bodyRect.right, lessThanOrEqualTo(1280.0 - 16.0));

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
    },
  );

  testWidgets(
    'AmoledClockStage uses pure black background and periodically shifts position & readable scale without overflow',
    (tester) async {
      var exitTapped = false;

      // Test on a compact mobile viewport to verify zero RenderFlex overflow even at max scale.
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: AmoledClockStage(
            timeText: '25:00',
            phaseLabel: 'ODAK',
            isBreaking: false,
            isIdle: false,
            exitLabel: 'AMOLED kapat',
            onExitAmoled: () => exitTapped = true,
            shiftInterval: const Duration(seconds: 1),
            transitionDuration: const Duration(milliseconds: 200),
          ),
        ),
      );
      await tester.pump();

      final stageBox = tester.widget<ColoredBox>(
        find.byKey(const Key('amoled_clock_stage')),
      );
      expect(stageBox.color, Colors.black);

      final observedAlignments = <AlignmentGeometry>{};
      final observedScales = <double>{};

      void recordCurrentStep() {
        final alignWidget = tester.widget<AnimatedAlign>(
          find.byKey(const Key('amoled_clock_align')),
        );
        final scaleWidget = tester.widget<AnimatedScale>(
          find.byKey(const Key('amoled_clock_scale')),
        );
        observedAlignments.add(alignWidget.alignment);
        observedScales.add(scaleWidget.scale);
        expect(scaleWidget.scale, inInclusiveRange(0.85, 1.15));
      }

      recordCurrentStep();

      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(milliseconds: 250));
        recordCurrentStep();
        expect(tester.takeException(), isNull);
      }

      expect(observedAlignments.length, greaterThanOrEqualTo(4));
      expect(observedScales.length, greaterThanOrEqualTo(4));

      await tester.tap(find.byKey(const Key('amoled_exit_button')));
      await tester.pump();
      expect(exitTapped, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
    },
  );

  testWidgets(
    'FocusScreen AMOLED toggle switches to AmoledClockStage and custom Pomodoro duration dialog updates countdown immediately',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final clock = _FixedClock(DateTime.utc(2026, 12, 8, 14, 0, 0));
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
          alarmSoundServiceProvider.overrideWithValue(
            const NoopAlarmSoundService(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const PomoflowApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Toggle AMOLED mode on from FocusScreen
      expect(container.read(settingsProvider).amoledMode, isFalse);
      await tester.tap(find.byKey(const Key('focus_amoled_toggle')));
      await tester.pump();

      expect(container.read(settingsProvider).amoledMode, isTrue);
      expect(find.byKey(const Key('amoled_clock_stage')), findsOneWidget);

      final amoledScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(amoledScaffold.backgroundColor, Colors.black);

      // Exit AMOLED mode cleanly with 1 tap
      await tester.tap(find.byKey(const Key('amoled_exit_button')));
      await tester.pumpAndSettle();

      expect(container.read(settingsProvider).amoledMode, isFalse);
      expect(find.byKey(const Key('amoled_clock_stage')), findsNothing);
      expect(find.byKey(const Key('focus_amoled_toggle')), findsOneWidget);

      // 2. Switch to Pomodoro mode and customize focus/short-break duration from FocusScreen
      await tester.tap(find.text('Pomodoro'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('chronometer_display'))).data,
        '25:00',
      );
      expect(find.byKey(const Key('focus_pomodoro_duration_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('focus_pomodoro_duration_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('custom_pomodoro_focus_input')),
        '40',
      );
      await tester.enterText(
        find.byKey(const Key('custom_pomodoro_break_input')),
        '8',
      );
      await tester.tap(find.byKey(const Key('custom_pomodoro_save_button')));
      await tester.pumpAndSettle();

      final updatedSettings = container.read(settingsProvider);
      expect(updatedSettings.pomodoroPreset, PomodoroPreset.custom);
      expect(updatedSettings.effectivePomodoroFocusMinutes, 40);
      expect(updatedSettings.effectivePomodoroShortBreakMinutes, 8);
      expect(updatedSettings.effectivePomodoroLabel, '40/8');

      // Chronometer and phase pill update immediately
      expect(
        tester.widget<Text>(find.byKey(const Key('chronometer_display'))).data,
        '40:00',
      );
      expect(find.text('POMODORO · 40/8'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
    },
  );
}
