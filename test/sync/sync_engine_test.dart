import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pomoflow/core/clock/clock.dart';
import 'package:pomoflow/data/crypto/vault_crypto.dart';
import 'package:pomoflow/data/crypto/vault_identity.dart';
import 'package:pomoflow/data/crypto/vault_identity_store.dart';
import 'package:pomoflow/data/db/app_database.dart';
import 'package:pomoflow/data/sync/firebase_auth_rest_client.dart';
import 'package:pomoflow/data/sync/firebase_config.dart';
import 'package:pomoflow/data/sync/firestore_rest_client.dart';
import 'package:pomoflow/data/sync/sync_engine.dart';

class _InMemoryCursorStore implements SyncCursorStore {
  int _lastPull = 0;
  int _lastSync = 0;

  @override
  int getLastPullAtMs() => _lastPull;

  @override
  Future<void> setLastPullAtMs(int value) async => _lastPull = value;

  @override
  int getLastSyncAtMs() => _lastSync;

  @override
  Future<void> setLastSyncAtMs(int value) async => _lastSync = value;
}

class _InMemorySecureStore implements SecureKeyValueStore {
  final _map = <String, String>{};

  @override
  Future<String?> read(String key) async => _map[key];

  @override
  Future<void> write(String key, String value) async => _map[key] = value;

  @override
  Future<void> delete(String key) async => _map.remove(key);
}

class _FixedClock extends Clock {
  _FixedClock(this._utc);
  final DateTime _utc;
  @override
  DateTime nowUtc() => _utc;
  @override
  DateTime nowLocal() => _utc.toLocal();
}

void main() {
  test('two-device zero-knowledge E2EE sync: push, pair, pull, LWW, tombstone',
      () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    const config = FirebaseConfig(
      projectId: 'pomoflow-test',
      apiKey: 'fake-api-key',
    );

    // Simulated Firestore REST backend storing only opaque envelopes.
    final remoteDocs = <String, Map<String, dynamic>>{};

    MockClient buildMockHttp() {
      return MockClient((request) async {
        // Anonymous sign-in
        if (request.url.host == 'identitytoolkit.googleapis.com' &&
            request.url.path.contains('accounts:signUp')) {
          return http.Response(
            jsonEncode({
              'idToken': 'mock-id-token',
              'refreshToken': 'mock-refresh-token',
              'expiresIn': '3600',
            }),
            200,
          );
        }

        // Firestore PATCH upsert
        if (request.method == 'PATCH' &&
            request.url.host == 'firestore.googleapis.com') {
          expect(request.headers['Authorization'], 'Bearer mock-id-token');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final fields = body['fields'] as Map<String, dynamic>;

          // Zero-knowledge assertion: ONLY opaque envelope keys exist!
          expect(
            fields.keys.toSet(),
            {'ciphertext', 'nonce', 'updatedAt', 'deleted', 'schemaVersion'},
          );
          expect(request.body, isNot(contains('Gizli çalışma notu')));
          expect(request.body, isNot(contains('Felsefe')));

          remoteDocs[request.url.path] = {
            'name': 'projects/pomoflow-test/databases/(default)/documents/${request.url.path.split('/documents/').last}',
            'fields': fields,
          };
          return http.Response(jsonEncode(remoteDocs[request.url.path]), 200);
        }

        // Firestore :runQuery
        if (request.method == 'POST' &&
            request.url.path.endsWith(':runQuery')) {
          final reqBody = jsonDecode(request.body) as Map<String, dynamic>;
          final whereVal = int.parse(
            '${reqBody['structuredQuery']['where']['fieldFilter']['value']['integerValue']}',
          );
          final vaultSegment =
              request.url.path.split('/vaults/').last.split(':').first;

          final matching = remoteDocs.entries
              .where((e) => e.key.contains('/vaults/$vaultSegment/entries/'))
              .map((e) => e.value)
              .where((doc) {
            final ts = int.parse(
              '${doc['fields']['updatedAt']['integerValue']}',
            );
            return ts > whereVal;
          }).toList()
            ..sort((a, b) {
              final ta = int.parse('${a['fields']['updatedAt']['integerValue']}');
              final tb = int.parse('${b['fields']['updatedAt']['integerValue']}');
              return ta.compareTo(tb);
            });

          final rows = matching.map((d) => {'document': d}).toList();
          return http.Response(jsonEncode(rows), 200);
        }

        return http.Response('Not found: ${request.url}', 404);
      });
    }

    // --- Device A setup ---
    final dbA = AppDatabase(NativeDatabase.memory());
    final storeA = VaultIdentityStore(_InMemorySecureStore());
    final clock = _FixedClock(DateTime.utc(2026, 12, 7, 10, 0));
    final httpA = buildMockHttp();

    final engineA = SyncEngine(
      database: dbA,
      crypto: VaultCrypto(),
      identityStore: storeA,
      config: config,
      authClient: FirebaseAuthRestClient(
        config: config,
        identityStore: storeA,
        clock: clock,
        httpClient: httpA,
      ),
      firestoreClient: FirestoreRestClient(config: config, httpClient: httpA),
      cursorStore: _InMemoryCursorStore(),
    );

    // Device A creates custom tag, session, and weekly review
    await dbA.upsertTag(
      id: 'tag-custom-1',
      name: 'Felsefe',
      sortOrder: 4,
      updatedAtMs: 1000,
    );
    await dbA.insertSession(
      FocusSessionsCompanion.insert(
        id: 'sess-1',
        mode: 'flowtime',
        tagId: const Value('tag-custom-1'),
        startedAt: 1000,
        endedAt: 2800000,
        durationSeconds: 2800,
        recommendedBreakSeconds: 560,
        note: const Value('Gizli çalışma notu'),
        updatedAt: 2000,
      ),
    );
    await dbA.upsertWeeklyReview(
      isoWeekId: '2026-W49',
      weekStartUtcMs: 1000,
      reflection: 'Odak akışı çok iyiydi.',
      updatedAtMs: 3000,
    );

    final pushResA = await engineA.syncNow();
    expect(pushResA.pushedCount, 3);
    expect(remoteDocs.length, 3);

    // --- Device B pairs via Device A's Base32 recovery code ---
    final recoveryCode = (await engineA.getOrCreateIdentity()).toRecoveryCode();
    final dbB = AppDatabase(NativeDatabase.memory());
    final storeB = VaultIdentityStore(_InMemorySecureStore());
    final httpB = buildMockHttp();

    final engineB = SyncEngine(
      database: dbB,
      crypto: VaultCrypto(),
      identityStore: storeB,
      config: config,
      authClient: FirebaseAuthRestClient(
        config: config,
        identityStore: storeB,
        clock: clock,
        httpClient: httpB,
      ),
      firestoreClient: FirestoreRestClient(config: config, httpClient: httpB),
      cursorStore: _InMemoryCursorStore(),
    );

    await engineB.pairWith(VaultIdentity.parse(recoveryCode));
    final syncResB = await engineB.syncNow();
    expect(syncResB.pulledCount, greaterThanOrEqualTo(3));

    final sessionsB =
        await dbB.getSessionsInRange(startUtcMs: 0, endExclusiveUtcMs: 9999999);
    expect(sessionsB.length, 1);
    expect(sessionsB.first.note, 'Gizli çalışma notu');

    final reviewB = await dbB.getWeeklyReview('2026-W49');
    expect(reviewB?.reflection, 'Odak akışı çok iyiydi.');

    // --- LWW + Tombstone: Device B edits note, then deletes session ---
    await dbB.updateSessionNote(
      sessionId: 'sess-1',
      note: 'Güncellenmiş not',
      updatedAtMs: 5000,
    );
    await engineB.syncNow();
    await engineA.syncNow();

    final sessionsA =
        await dbA.getSessionsInRange(startUtcMs: 0, endExclusiveUtcMs: 9999999);
    expect(sessionsA.first.note, 'Güncellenmiş not');

    await dbB.softDeleteSession('sess-1', 6000);
    await engineB.syncNow();
    await engineA.syncNow();

    final sessionsAAfterDelete =
        await dbA.getSessionsInRange(startUtcMs: 0, endExclusiveUtcMs: 9999999);
    expect(sessionsAAfterDelete, isEmpty);

    await dbA.close();
    await dbB.close();
  });
}
