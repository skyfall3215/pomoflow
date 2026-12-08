import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pomoflow/core/clock/clock.dart';
import 'package:pomoflow/core/theme/pomoflow_theme.dart';
import 'package:pomoflow/core/theme/pomoflow_tokens.dart';
import 'package:pomoflow/data/crypto/vault_identity.dart';
import 'package:pomoflow/data/db/app_database.dart';
import 'package:pomoflow/data/providers.dart';
import 'package:pomoflow/data/sync/firebase_config.dart';
import 'package:pomoflow/data/sync/sync_controller.dart';
import 'package:pomoflow/data/sync/sync_engine.dart';
import 'package:pomoflow/features/weekly/presentation/weekly_screen.dart';
import 'package:pomoflow/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedClock extends Clock {
  _FixedClock(this._nowUtc);
  final DateTime _nowUtc;

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  DateTime nowLocal() => _nowUtc.toLocal();
}

class _FakeSyncEngine implements SyncEngine {
  _FakeSyncEngine({
    required this.configured,
    this.onSync,
  });

  final bool configured;
  final Future<SyncResult> Function(_FakeSyncEngine engine)? onSync;

  @override
  int lastSyncAtMs = 0;
  int syncCallCount = 0;

  @override
  bool get isConfigured => configured;

  @override
  Future<SyncResult> syncNow() async {
    syncCallCount++;
    if (onSync != null) {
      return onSync!(this);
    }
    lastSyncAtMs = DateTime.utc(2026, 12, 8, 14, 30).millisecondsSinceEpoch;
    return const SyncResult(pushedCount: 0, pulledCount: 0);
  }

  @override
  Future<VaultIdentity> getOrCreateIdentity() =>
      throw UnimplementedError('Not used in WeeklyScreen sync tests');

  @override
  Future<void> pairWith(VaultIdentity remoteIdentity) =>
      throw UnimplementedError('Not used in WeeklyScreen sync tests');
}

Future<({AppDatabase db, ProviderContainer container})> _pumpWeeklyScreen(
  WidgetTester tester, {
  required _FakeSyncEngine fakeEngine,
  required FirebaseConfig firebaseConfig,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  final clock = _FixedClock(DateTime.utc(2026, 12, 8, 12, 0, 0));

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      appDatabaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(clock),
      firebaseConfigProvider.overrideWithValue(firebaseConfig),
      syncEngineProvider.overrideWithValue(fakeEngine),
    ],
  );

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('tr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: PomoflowTheme.build(PomoflowTokens.light, Brightness.light),
        home: const Scaffold(body: WeeklyScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return (db: db, container: container);
}

Future<void> _unmountTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 10));
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr');
  });

  testWidgets('Sync button renders on WeeklyScreen and tapping invokes syncNow',
      (tester) async {
    final completedAtUtc = DateTime.utc(2026, 12, 8, 14, 30);
    final fakeEngine = _FakeSyncEngine(
      configured: true,
      onSync: (engine) async {
        engine.lastSyncAtMs = completedAtUtc.millisecondsSinceEpoch;
        return const SyncResult(pushedCount: 1, pulledCount: 2);
      },
    );

    final env = await _pumpWeeklyScreen(
      tester,
      fakeEngine: fakeEngine,
      firebaseConfig: const FirebaseConfig(
        projectId: 'pomoflow-test',
        apiKey: 'test-api-key',
      ),
    );
    addTearDown(env.db.close);
    addTearDown(env.container.dispose);

    final syncButtonFinder = find.byKey(const Key('weekly_sync_button'));
    expect(syncButtonFinder, findsOneWidget);
    expect(
      find.descendant(of: syncButtonFinder, matching: find.byIcon(Icons.sync)),
      findsOneWidget,
    );

    await tester.tap(syncButtonFinder);
    await tester.pumpAndSettle();

    expect(fakeEngine.syncCallCount, 1);

    final expectedTime = DateFormat('HH:mm').format(completedAtUtc.toLocal());
    expect(find.text('Son eşitleme: $expectedTime'), findsOneWidget);

    await _unmountTree(tester);
  });

  testWidgets('RefreshIndicator pull-to-refresh invokes syncNow even when empty',
      (tester) async {
    final completedAtUtc = DateTime.utc(2026, 12, 8, 15, 5);
    final fakeEngine = _FakeSyncEngine(
      configured: true,
      onSync: (engine) async {
        engine.lastSyncAtMs = completedAtUtc.millisecondsSinceEpoch;
        return const SyncResult(pushedCount: 0, pulledCount: 0);
      },
    );

    final env = await _pumpWeeklyScreen(
      tester,
      fakeEngine: fakeEngine,
      firebaseConfig: const FirebaseConfig(
        projectId: 'pomoflow-test',
        apiKey: 'test-api-key',
      ),
    );
    addTearDown(env.db.close);
    addTearDown(env.container.dispose);

    expect(find.byKey(const Key('weekly_refresh_indicator')), findsOneWidget);
    final listView = tester.widget<ListView>(find.byType(ListView));
    expect(listView.physics, isA<AlwaysScrollableScrollPhysics>());

    // Pull down from the top of the list to trigger RefreshIndicator.
    await tester.fling(
      find.byType(ListView),
      const Offset(0, 400),
      1000,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(fakeEngine.syncCallCount, 1);

    final expectedTime = DateFormat('HH:mm').format(completedAtUtc.toLocal());
    expect(find.text('Son eşitleme: $expectedTime'), findsOneWidget);

    await _unmountTree(tester);
  });

  testWidgets(
      'Syncing state shows loading indicator and prevents duplicate triggers',
      (tester) async {
    final syncCompleter = Completer<SyncResult>();
    final completedAtUtc = DateTime.utc(2026, 12, 8, 16, 15);
    final fakeEngine = _FakeSyncEngine(
      configured: true,
      onSync: (engine) async {
        final result = await syncCompleter.future;
        engine.lastSyncAtMs = completedAtUtc.millisecondsSinceEpoch;
        return result;
      },
    );

    final env = await _pumpWeeklyScreen(
      tester,
      fakeEngine: fakeEngine,
      firebaseConfig: const FirebaseConfig(
        projectId: 'pomoflow-test',
        apiKey: 'test-api-key',
      ),
    );
    addTearDown(env.db.close);
    addTearDown(env.container.dispose);

    final syncButtonFinder = find.byKey(const Key('weekly_sync_button'));

    // First tap starts sync and enters syncing state.
    await tester.tap(syncButtonFinder);
    await tester.pump();

    expect(fakeEngine.syncCallCount, 1);
    expect(
      env.container.read(syncControllerProvider).status,
      SyncStatus.syncing,
    );

    // Button is disabled and displays a compact CircularProgressIndicator.
    final buttonDuringSync = tester.widget<IconButton>(syncButtonFinder);
    expect(buttonDuringSync.onPressed, isNull);
    expect(
      find.descendant(
        of: syncButtonFinder,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    // Duplicate taps while syncing are ignored.
    await tester.tap(syncButtonFinder, warnIfMissed: false);
    await tester.pump();
    expect(fakeEngine.syncCallCount, 1);

    // Pull-to-refresh while syncing also does not trigger a duplicate sync.
    await tester.fling(
      find.byType(ListView),
      const Offset(0, 400),
      1000,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(fakeEngine.syncCallCount, 1);

    // Complete sync and verify button returns to idle sync icon.
    syncCompleter.complete(const SyncResult(pushedCount: 0, pulledCount: 1));
    await tester.pumpAndSettle();

    expect(
      env.container.read(syncControllerProvider).status,
      SyncStatus.idle,
    );
    final buttonAfterSync = tester.widget<IconButton>(syncButtonFinder);
    expect(buttonAfterSync.onPressed, isNotNull);
    expect(
      find.descendant(of: syncButtonFinder, matching: find.byIcon(Icons.sync)),
      findsOneWidget,
    );

    await _unmountTree(tester);
  });

  testWidgets('Unconfigured sync shows not-configured SnackBar feedback',
      (tester) async {
    final fakeEngine = _FakeSyncEngine(configured: false);

    final env = await _pumpWeeklyScreen(
      tester,
      fakeEngine: fakeEngine,
      firebaseConfig: const FirebaseConfig(projectId: '', apiKey: ''),
    );
    addTearDown(env.db.close);
    addTearDown(env.container.dispose);

    await tester.tap(find.byKey(const Key('weekly_sync_button')));
    await tester.pumpAndSettle();

    expect(fakeEngine.syncCallCount, 0);
    expect(find.text('Firebase yapılandırılmadı'), findsOneWidget);

    await _unmountTree(tester);
  });

  testWidgets('Sync failure shows error SnackBar feedback', (tester) async {
    final fakeEngine = _FakeSyncEngine(
      configured: true,
      onSync: (_) async => throw Exception('offline'),
    );

    final env = await _pumpWeeklyScreen(
      tester,
      fakeEngine: fakeEngine,
      firebaseConfig: const FirebaseConfig(
        projectId: 'pomoflow-test',
        apiKey: 'test-api-key',
      ),
    );
    addTearDown(env.db.close);
    addTearDown(env.container.dispose);

    await tester.tap(find.byKey(const Key('weekly_sync_button')));
    await tester.pumpAndSettle();

    expect(fakeEngine.syncCallCount, 1);
    expect(find.textContaining('Eşitleme hatası:'), findsOneWidget);
    expect(find.textContaining('offline'), findsOneWidget);

    await _unmountTree(tester);
  });
}
