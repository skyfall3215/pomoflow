import 'package:flutter_test/flutter_test.dart';
import 'package:pomoflow/data/settings/app_settings.dart';
import 'package:pomoflow/features/timer/domain/break_calculator.dart';

void main() {
  group('BreakCalculator.flowtimeBreakMinutes', () {
    test('ratio20 returns 1 min per 5 min focus (minimum 1 min)', () {
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 0,
          formula: FlowtimeBreakFormula.ratio20,
        ),
        0,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 60,
          formula: FlowtimeBreakFormula.ratio20,
        ),
        1,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 25 * 60,
          formula: FlowtimeBreakFormula.ratio20,
        ),
        5,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 50 * 60,
          formula: FlowtimeBreakFormula.ratio20,
        ),
        10,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 90 * 60,
          formula: FlowtimeBreakFormula.ratio20,
        ),
        18,
      );
    });

    test('readBivens follows <=25->5, 25-50->8, 50-90->10, >90->15', () {
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 10 * 60,
          formula: FlowtimeBreakFormula.readBivens,
        ),
        5,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 25 * 60,
          formula: FlowtimeBreakFormula.readBivens,
        ),
        5,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 26 * 60,
          formula: FlowtimeBreakFormula.readBivens,
        ),
        8,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 50 * 60,
          formula: FlowtimeBreakFormula.readBivens,
        ),
        8,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 51 * 60,
          formula: FlowtimeBreakFormula.readBivens,
        ),
        10,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 90 * 60,
          formula: FlowtimeBreakFormula.readBivens,
        ),
        10,
      );
      expect(
        BreakCalculator.flowtimeBreakMinutes(
          focusSeconds: 91 * 60,
          formula: FlowtimeBreakFormula.readBivens,
        ),
        15,
      );
    });
  });

  group('BreakCalculator.pomodoroBreak', () {
    test('returns short break for cycles 1-3 and long break on 4th cycle', () {
      final c1 = BreakCalculator.pomodoroBreak(
        preset: PomodoroPreset.p25_5,
        completedCycles: 1,
        longBreakMinutes: 20,
      );
      expect(c1.minutes, 5);
      expect(c1.isLong, isFalse);

      final c4 = BreakCalculator.pomodoroBreak(
        preset: PomodoroPreset.p25_5,
        completedCycles: 4,
        longBreakMinutes: 20,
      );
      expect(c4.minutes, 20);
      expect(c4.isLong, isTrue);
    });
  });
}
