import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pomoflow/app.dart';
import 'package:pomoflow/core/clock/clock.dart';
import 'package:pomoflow/data/db/app_database.dart';
import 'package:pomoflow/data/providers.dart';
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

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr');
  });

  testWidgets('Turkish UI smoke test: Flowtime -> Break note -> Weekly log',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final clock = _StepClock(DateTime.utc(2026, 12, 6, 11, 0, 0));
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
        ],
        child: const PomoflowApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pomoflow'), findsOneWidget);
    expect(find.text('Başlat'), findsOneWidget);

    // Start Flowtime
    await tester.tap(find.byKey(const Key('start_focus_button')));
    await tester.pump();

    // Advance 30 minutes and stop
    clock.advance(const Duration(minutes: 30));
    await tester.tap(find.byKey(const Key('stop_focus_button')));
    await tester.pumpAndSettle();

    // Break reflection screen should appear
    expect(find.text('Bu 30 dakikada ne yaptın?'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('break_note_field')),
      'Tasarım dokümanını okudum.',
    );

    // Skip break (flushes note to SQLite)
    await tester.tap(find.byKey(const Key('skip_break_button')));
    await tester.pumpAndSettle();

    // Switch to Weekly tab and verify note is visible
    await tester.tap(find.byKey(const Key('nav_tab_1')));
    await tester.pumpAndSettle();

    expect(find.text('Tasarım dokümanını okudum.'), findsOneWidget);
    expect(find.text('30 dk'), findsWidgets);

    // Unmount widget tree and flush Drift's zero-duration stream close timer.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
