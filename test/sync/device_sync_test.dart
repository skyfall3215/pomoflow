import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pomoflow/core/clock/clock.dart';
import 'package:pomoflow/data/crypto/vault_crypto.dart';
import 'package:pomoflow/data/crypto/vault_identity.dart';
import 'package:pomoflow/data/crypto/vault_identity_store.dart';
import 'package:pomoflow/data/db/app_database.dart';
import 'package:pomoflow/data/sync/device_name_generator.dart';
import 'package:pomoflow/data/sync/firebase_auth_rest_client.dart';
import 'package:pomoflow/data/sync/firebase_config.dart';
import 'package:pomoflow/data/sync/firestore_rest_client.dart';
import 'package:pomoflow/data/sync/sync_engine.dart';
import 'package:pomoflow/data/sync/synced_device.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class _MutableClock extends Clock {
  _MutableClock(this._utc);
  DateTime _utc;

  void advance(Duration delta) {
    _utc = _utc.add(delta);
  }

  @override
  DateTime nowUtc() => _utc;

  @override
  DateTime nowLocal() => _utc.toLocal();
}

void main() {
  group('DeviceNameGenerator', () {
    test('provides >= 30 Turkish adjectives and >= 30 nouns', () {
      expect(DeviceNameGenerator.adjectives.length, greaterThanOrEqualTo(30));
      expect(DeviceNameGenerator.nouns.length, greaterThanOrEqualTo(30));
      expect(DeviceNameGenerator.adjectives.toSet().length,
          DeviceNameGenerator.adjectives.length);
      expect(DeviceNameGenerator.nouns.toSet().length,
          DeviceNameGenerator.nouns.length);
    });

    test('generates a two-word Turkish alias from curated lists', () {
      final name = DeviceNameGenerator.generate(Random(42));
      final parts = name.split(' ');
      expect(parts.length, 2);
      expect(DeviceNameGenerator.adjectives, contains(parts[0]));
      expect(DeviceNameGenerator.nouns, contains(parts[1]));
    });
  });

  group('DeviceRegistryController', () {
    test('initializes local device, persists to SharedPreferences, and reloads',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final clock = _MutableClock(DateTime.utc(2026, 12, 8, 10, 0));

      final controller = DeviceRegistryController(
        prefs: prefs,
        clock: clock,
        random: Random(7),
        platformOverride: 'windows',
      );

      final local = controller.state.localDevice;
      expect(local.id, isNotEmpty);
      expect(local.name.split(' ').length, 2);
      expect(local.platform, 'windows');
      expect(local.syncDirty, isTrue);
      expect(controller.state.activeDevices, [local]);
      expect(controller.state.remoteDevices, isEmpty);

      // Give microtask persistence a turn to complete and verify prefs keys.
      await Future<void>.delayed(Duration.zero);
      expect(prefs.getString('sync.local_device_id'), local.id);
      expect(prefs.getString('sync.devices_json'), isNotNull);

      final reloaded = DeviceRegistryController(
        prefs: prefs,
        clock: clock,
        platformOverride: 'android',
      );
      expect(reloaded.state.localDeviceId, local.id);
      expect(reloaded.state.localDevice.name, local.name);
      expect(reloaded.state.localDevice.platform, 'windows');
    });

    test('renameLocalDevice ignores blank names and trims valid names',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final clock = _MutableClock(DateTime.utc(2026, 12, 8, 10, 0));

      final controller = DeviceRegistryController(
        prefs: prefs,
        clock: clock,
        random: Random(1),
        platformOverride: 'android',
      );
      final initialName = controller.state.localDevice.name;

      await controller.renameLocalDevice('   ');
      expect(controller.state.localDevice.name, initialName);

      clock.advance(const Duration(seconds: 30));
      await controller.renameLocalDevice('  Ofis Bilgisayarı  ');
      expect(controller.state.localDevice.name, 'Ofis Bilgisayarı');
      expect(controller.state.localDevice.updatedAtMs,
          clock.nowUtc().millisecondsSinceEpoch);
      expect(controller.state.localDevice.syncDirty, isTrue);
    });

    test('randomizeLocalDeviceName generates a distinct name and marks dirty',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final clock = _MutableClock(DateTime.utc(2026, 12, 8, 10, 0));

      final controller = DeviceRegistryController(
        prefs: prefs,
        clock: clock,
        random: Random(3),
        platformOverride: 'linux',
      );
      final before = controller.state.localDevice.name;
      await controller.clearDeviceDirty(
        controller.state.localDeviceId,
        controller.state.localDevice.updatedAtMs,
      );
      expect(controller.state.localDevice.syncDirty, isFalse);

      clock.advance(const Duration(seconds: 15));
      final next = await controller.randomizeLocalDeviceName(Random(99));
      expect(next, isNot(before));
      expect(next.split(' ').length, 2);
      expect(controller.state.localDevice.name, next);
      expect(controller.state.localDevice.syncDirty, isTrue);
    });

    test('touchLocalDevice throttles dirty marking to > 5 minutes after first touch',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final clock = _MutableClock(DateTime.utc(2026, 12, 8, 10, 0));

      final controller = DeviceRegistryController(
        prefs: prefs,
        clock: clock,
        platformOverride: 'windows',
      );
      await controller.clearDeviceDirty(
        controller.state.localDeviceId,
        controller.state.localDevice.updatedAtMs,
      );

      // First touch always marks dirty.
      clock.advance(const Duration(seconds: 10));
      await controller.touchLocalDevice();
      expect(controller.state.localDevice.syncDirty, isTrue);
      await controller.clearDeviceDirty(
        controller.state.localDeviceId,
        controller.state.localDevice.updatedAtMs,
      );

      // Within 5 minutes: updates lastSeenAtMs, stays clean.
      clock.advance(const Duration(minutes: 2));
      await controller.touchLocalDevice();
      expect(controller.state.localDevice.syncDirty, isFalse);
      expect(controller.state.localDevice.lastSeenAtMs,
          clock.nowUtc().millisecondsSinceEpoch);

      // Past 5 minutes since last dirty touch: marks dirty again.
      clock.advance(const Duration(minutes: 4));
      await controller.touchLocalDevice();
      expect(controller.state.localDevice.syncDirty, isTrue);
    });

    test('activeDevices/remoteDevices sorting and removeRemoteDevice guard',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final clock = _MutableClock(DateTime.utc(2026, 12, 8, 10, 0));

      final controller = DeviceRegistryController(
        prefs: prefs,
        clock: clock,
        platformOverride: 'windows',
      );

      // Removing local device is a no-op.
      await controller.removeRemoteDevice(controller.state.localDeviceId);
      expect(controller.state.localDevice.deleted, isFalse);

      await controller.mergeRemoteDevice(
        const SyncedDevice(
          id: 'remote-older',
          name: 'Sakin Tilki',
          platform: 'android',
          lastSeenAtMs: 1000,
          updatedAtMs: 1000,
        ),
      );
      await controller.mergeRemoteDevice(
        const SyncedDevice(
          id: 'remote-newer',
          name: 'Kızıl Baykuş',
          platform: 'macos',
          lastSeenAtMs: 5000,
          updatedAtMs: 5000,
        ),
      );

      expect(
        controller.state.remoteDevices.map((d) => d.id).toList(),
        ['remote-newer', 'remote-older'],
      );
      expect(
        controller.state.activeDevices.map((d) => d.id).toList(),
        [controller.state.localDeviceId, 'remote-newer', 'remote-older'],
      );
    });
  });

  test('two-device E2EE device sync, rename LWW, and remote device tombstone',
      () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    const config = FirebaseConfig(
      projectId: 'pomoflow-test',
      apiKey: 'fake-api-key',
    );

    final remoteDocs = <String, Map<String, dynamic>>{};

    MockClient buildMockHttp() {
      return MockClient((request) async {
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

        if (request.method == 'PATCH' &&
            request.url.host == 'firestore.googleapis.com') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final fields = body['fields'] as Map<String, dynamic>;
          expect(
            fields.keys.toSet(),
            {'ciphertext', 'nonce', 'updatedAt', 'deleted', 'schemaVersion'},
          );
          expect(request.body, isNot(contains('Gizli Masaüstü')));
          expect(request.body, isNot(contains('Cep Telefonum')));

          remoteDocs[request.url.path] = {
            'name':
                'projects/pomoflow-test/databases/(default)/documents/${request.url.path.split('/documents/').last}',
            'fields': fields,
          };
          return http.Response(jsonEncode(remoteDocs[request.url.path]), 200);
        }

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

    final clock = _MutableClock(DateTime.utc(2026, 12, 8, 12, 0));

    // Device A (Windows)
    SharedPreferences.setMockInitialValues({});
    final prefsA = await SharedPreferences.getInstance();
    final registryA = DeviceRegistryController(
      prefs: prefsA,
      clock: clock,
      random: Random(11),
      platformOverride: 'windows',
    );
    await registryA.renameLocalDevice('Gizli Masaüstü');

    final dbA = AppDatabase(NativeDatabase.memory());
    final storeA = VaultIdentityStore(_InMemorySecureStore());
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
      deviceRegistry: registryA,
    );

    final pushResA = await engineA.syncNow();
    expect(pushResA.pushedCount, 1);
    expect(registryA.state.localDevice.syncDirty, isFalse);

    // Device B (Android) pairs via Device A's recovery code
    final recoveryCode = (await engineA.getOrCreateIdentity()).toRecoveryCode();
    SharedPreferences.setMockInitialValues({});
    final prefsB = await SharedPreferences.getInstance();
    clock.advance(const Duration(seconds: 5));
    final registryB = DeviceRegistryController(
      prefs: prefsB,
      clock: clock,
      random: Random(22),
      platformOverride: 'android',
    );
    await registryB.renameLocalDevice('Cep Telefonum');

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
      deviceRegistry: registryB,
    );

    await engineB.pairWith(VaultIdentity.parse(recoveryCode));
    clock.advance(const Duration(seconds: 5));
    await engineB.syncNow();

    expect(registryB.state.remoteDevices.length, 1);
    expect(registryB.state.remoteDevices.first.name, 'Gizli Masaüstü');
    expect(registryB.state.remoteDevices.first.platform, 'windows');

    // Device A pulls Device B
    clock.advance(const Duration(seconds: 5));
    await engineA.syncNow();
    expect(registryA.state.remoteDevices.length, 1);
    expect(registryA.state.remoteDevices.first.name, 'Cep Telefonum');
    expect(registryA.state.remoteDevices.first.platform, 'android');

    // Device A removes Device B -> tombstone synced
    clock.advance(const Duration(seconds: 5));
    await registryA.removeRemoteDevice(registryB.state.localDeviceId);
    expect(registryA.state.remoteDevices, isEmpty);
    await engineA.syncNow();

    // Verify encrypted tombstone envelope exists for Device B in Firestore.
    final deviceBDocKey = remoteDocs.keys.firstWhere(
      (k) => k.endsWith('/entries/device_${registryB.state.localDeviceId}'),
    );
    expect(
      remoteDocs[deviceBDocKey]!['fields']['deleted']['booleanValue'],
      isTrue,
    );

    // Device C pairs and syncs: Device B stays hidden because of tombstone.
    SharedPreferences.setMockInitialValues({});
    final prefsC = await SharedPreferences.getInstance();
    clock.advance(const Duration(seconds: 5));
    final registryC = DeviceRegistryController(
      prefs: prefsC,
      clock: clock,
      random: Random(33),
      platformOverride: 'macos',
    );
    final dbC = AppDatabase(NativeDatabase.memory());
    final storeC = VaultIdentityStore(_InMemorySecureStore());
    final httpC = buildMockHttp();
    final engineC = SyncEngine(
      database: dbC,
      crypto: VaultCrypto(),
      identityStore: storeC,
      config: config,
      authClient: FirebaseAuthRestClient(
        config: config,
        identityStore: storeC,
        clock: clock,
        httpClient: httpC,
      ),
      firestoreClient: FirestoreRestClient(config: config, httpClient: httpC),
      cursorStore: _InMemoryCursorStore(),
      deviceRegistry: registryC,
    );

    await engineC.pairWith(VaultIdentity.parse(recoveryCode));
    await engineC.syncNow();
    expect(
      registryC.state.remoteDevices.map((d) => d.name).toList(),
      ['Gizli Masaüstü'],
    );

    await dbA.close();
    await dbB.close();
    await dbC.close();
  });
}
