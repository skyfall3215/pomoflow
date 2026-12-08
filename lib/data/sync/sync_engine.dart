import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../crypto/vault_crypto.dart';
import '../crypto/vault_identity.dart';
import '../crypto/vault_identity_store.dart';
import '../db/app_database.dart';
import 'firebase_auth_rest_client.dart';
import 'firebase_config.dart';
import 'firestore_rest_client.dart';
import 'synced_device.dart';

abstract class SyncCursorStore {
  int getLastPullAtMs();
  Future<void> setLastPullAtMs(int value);
  int getLastSyncAtMs();
  Future<void> setLastSyncAtMs(int value);
}

class PrefsSyncCursorStore implements SyncCursorStore {
  PrefsSyncCursorStore(this._prefs);
  final SharedPreferences _prefs;

  static const _kLastPullAtMs = 'sync.last_pull_at_ms';
  static const _kLastSyncAtMs = 'sync.last_sync_at_ms';

  @override
  int getLastPullAtMs() => _prefs.getInt(_kLastPullAtMs) ?? 0;

  @override
  Future<void> setLastPullAtMs(int value) =>
      _prefs.setInt(_kLastPullAtMs, value);

  @override
  int getLastSyncAtMs() => _prefs.getInt(_kLastSyncAtMs) ?? 0;

  @override
  Future<void> setLastSyncAtMs(int value) =>
      _prefs.setInt(_kLastSyncAtMs, value);
}

class SyncResult {
  const SyncResult({
    required this.pushedCount,
    required this.pulledCount,
  });

  final int pushedCount;
  final int pulledCount;
}

/// Offline-first zero-knowledge E2EE sync orchestrator:
/// 1. Encrypts dirty local Drift rows (tags, sessions, weekly_reviews) and device records, and pushes to Firestore.
/// 2. Pulls remote envelopes with `updatedAt > lastPullAtMs`, decrypts, and merges via LWW.
/// 3. Preserves tombstones (`deleted: true`).
class SyncEngine {
  SyncEngine({
    required AppDatabase database,
    required this._crypto,
    required this._identityStore,
    required this._config,
    required FirebaseAuthRestClient authClient,
    required FirestoreRestClient firestoreClient,
    required this._cursorStore,
    DeviceRegistryController? deviceRegistry,
  })  : _db = database,
        _auth = authClient,
        _firestore = firestoreClient,
        _devices = deviceRegistry;

  final AppDatabase _db;
  final VaultCrypto _crypto;
  final VaultIdentityStore _identityStore;
  final FirebaseConfig _config;
  final FirebaseAuthRestClient _auth;
  final FirestoreRestClient _firestore;
  final SyncCursorStore _cursorStore;
  final DeviceRegistryController? _devices;

  bool get isConfigured => _config.isConfigured;

  int get lastSyncAtMs => _cursorStore.getLastSyncAtMs();

  Future<VaultIdentity> getOrCreateIdentity() =>
      _identityStore.getOrCreateIdentity();

  /// Replaces the local vault identity with a paired device's identity,
  /// marks all local records dirty so pre-existing local history is preserved,
  /// and resets pull cursor for a full LWW bidirectional merge.
  Future<void> pairWith(VaultIdentity remoteIdentity) async {
    await _identityStore.saveIdentity(remoteIdentity);
    await _db.markAllSyncDirty();
    await _devices?.markAllDevicesDirty();
    await _cursorStore.setLastPullAtMs(0);
  }

  Future<SyncResult> syncNow() async {
    if (!_config.isConfigured) {
      throw StateError('Firebase config is not set');
    }

    final identity = await _identityStore.getOrCreateIdentity();
    final idToken = await _auth.getValidIdToken();

    if (_devices != null) {
      await _devices.touchLocalDevice();
    }

    final pushed = await _pushDirty(identity: identity, idToken: idToken);
    final pulled = await _pullRemote(identity: identity, idToken: idToken);

    await _cursorStore.setLastSyncAtMs(
      DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    return SyncResult(pushedCount: pushed, pulledCount: pulled);
  }

  Future<int> _pushDirty({
    required VaultIdentity identity,
    required String idToken,
  }) async {
    var count = 0;

    // 1. Tags
    final dirtyTags = await _db.getDirtyTags();
    for (final tag in dirtyTags) {
      final entryId = 'tag_${tag.id}';
      final env = await _crypto.encrypt(
        identity: identity,
        entryId: entryId,
        updatedAtMs: tag.updatedAt,
        deleted: tag.deleted,
        payload: {
          'type': 'tag',
          'data': {
            'id': tag.id,
            'name': tag.name,
            'sortOrder': tag.sortOrder,
            'updatedAt': tag.updatedAt,
            'deleted': tag.deleted,
          },
        },
      );
      await _firestore.upsertEntry(
        idToken: idToken,
        vaultId: identity.vaultId,
        envelope: env,
      );
      await _db.clearTagDirty(tag.id, tag.updatedAt);
      count++;
    }

    // 2. Focus sessions
    final dirtySessions = await _db.getDirtySessions();
    for (final s in dirtySessions) {
      final entryId = 'session_${s.id}';
      final env = await _crypto.encrypt(
        identity: identity,
        entryId: entryId,
        updatedAtMs: s.updatedAt,
        deleted: s.deleted,
        payload: {
          'type': 'session',
          'data': {
            'id': s.id,
            'mode': s.mode,
            'tagId': s.tagId,
            'startedAt': s.startedAt,
            'endedAt': s.endedAt,
            'durationSeconds': s.durationSeconds,
            'recommendedBreakSeconds': s.recommendedBreakSeconds,
            'actualBreakSeconds': s.actualBreakSeconds,
            'note': s.note,
            'interruptionsInternal': s.interruptionsInternal,
            'interruptionsExternal': s.interruptionsExternal,
            'status': s.status,
            'pomodoroPreset': s.pomodoroPreset,
            'updatedAt': s.updatedAt,
            'deleted': s.deleted,
          },
        },
      );
      await _firestore.upsertEntry(
        idToken: idToken,
        vaultId: identity.vaultId,
        envelope: env,
      );
      await _db.clearSessionDirty(s.id, s.updatedAt);
      count++;
    }

    // 3. Weekly reviews
    final dirtyReviews = await _db.getDirtyWeeklyReviews();
    for (final r in dirtyReviews) {
      final entryId = 'review_${r.id}';
      final env = await _crypto.encrypt(
        identity: identity,
        entryId: entryId,
        updatedAtMs: r.updatedAt,
        deleted: r.deleted,
        payload: {
          'type': 'weekly_review',
          'data': {
            'id': r.id,
            'weekStartUtc': r.weekStartUtc,
            'reflection': r.reflection,
            'updatedAt': r.updatedAt,
            'deleted': r.deleted,
          },
        },
      );
      await _firestore.upsertEntry(
        idToken: idToken,
        vaultId: identity.vaultId,
        envelope: env,
      );
      await _db.clearWeeklyReviewDirty(r.id, r.updatedAt);
      count++;
    }

    // 4. Synced devices
    final dirtyDevices =
        _devices?.getDirtyDevices() ?? const <SyncedDevice>[];
    for (final d in dirtyDevices) {
      final entryId = 'device_${d.id}';
      final env = await _crypto.encrypt(
        identity: identity,
        entryId: entryId,
        updatedAtMs: d.updatedAtMs,
        deleted: d.deleted,
        payload: {
          'type': 'device',
          'data': {
            'id': d.id,
            'name': d.name,
            'platform': d.platform,
            'lastSeenAtMs': d.lastSeenAtMs,
            'updatedAtMs': d.updatedAtMs,
            'deleted': d.deleted,
          },
        },
      );
      await _firestore.upsertEntry(
        idToken: idToken,
        vaultId: identity.vaultId,
        envelope: env,
      );
      await _devices!.clearDeviceDirty(d.id, d.updatedAtMs);
      count++;
    }

    return count;
  }

  Future<int> _pullRemote({
    required VaultIdentity identity,
    required String idToken,
  }) async {
    var cursor = _cursorStore.getLastPullAtMs();
    var applied = 0;

    while (true) {
      final batch = await _firestore.queryEntriesSince(
        idToken: idToken,
        vaultId: identity.vaultId,
        sinceUpdatedAtMs: cursor,
      );
      if (batch.isEmpty) break;

      var maxUpdatedAt = cursor;
      for (final env in batch) {
        if (env.updatedAtMs > maxUpdatedAt) {
          maxUpdatedAt = env.updatedAtMs;
        }
        final payload = await _crypto.decrypt(
          identity: identity,
          envelope: env,
        );
        final didApply = await _applyPayload(payload, env);
        if (didApply) applied++;
      }

      if (maxUpdatedAt <= cursor) break;
      cursor = maxUpdatedAt;
      await _cursorStore.setLastPullAtMs(cursor);

      if (batch.length < 500) break;
    }

    return applied;
  }

  Future<bool> _applyPayload(
    Map<String, dynamic> payload,
    EncryptedEnvelope env,
  ) async {
    final type = payload['type'] as String?;
    final data = payload['data'] as Map<String, dynamic>?;
    if (type == null || data == null) return false;

    switch (type) {
      case 'tag':
        return _db.mergeRemoteTag(
          TagsCompanion.insert(
            id: data['id'] as String,
            name: data['name'] as String,
            sortOrder: Value((data['sortOrder'] as num?)?.toInt() ?? 0),
            updatedAt: (data['updatedAt'] as num?)?.toInt() ?? env.updatedAtMs,
            deleted: Value(data['deleted'] as bool? ?? env.deleted),
            syncDirty: const Value(false),
          ),
        );
      case 'session':
        return _db.mergeRemoteSession(
          FocusSessionsCompanion.insert(
            id: data['id'] as String,
            mode: data['mode'] as String,
            tagId: Value(data['tagId'] as String?),
            startedAt: (data['startedAt'] as num).toInt(),
            endedAt: (data['endedAt'] as num).toInt(),
            durationSeconds: (data['durationSeconds'] as num).toInt(),
            recommendedBreakSeconds:
                (data['recommendedBreakSeconds'] as num).toInt(),
            actualBreakSeconds:
                Value((data['actualBreakSeconds'] as num?)?.toInt()),
            note: Value(data['note'] as String?),
            interruptionsInternal:
                Value((data['interruptionsInternal'] as num?)?.toInt() ?? 0),
            interruptionsExternal:
                Value((data['interruptionsExternal'] as num?)?.toInt() ?? 0),
            status: Value(data['status'] as String? ?? 'completed'),
            pomodoroPreset: Value(data['pomodoroPreset'] as String?),
            updatedAt: (data['updatedAt'] as num?)?.toInt() ?? env.updatedAtMs,
            deleted: Value(data['deleted'] as bool? ?? env.deleted),
            syncDirty: const Value(false),
          ),
        );
      case 'weekly_review':
        return _db.mergeRemoteWeeklyReview(
          WeeklyReviewsCompanion.insert(
            id: data['id'] as String,
            weekStartUtc: (data['weekStartUtc'] as num).toInt(),
            reflection: data['reflection'] as String? ?? '',
            updatedAt: (data['updatedAt'] as num?)?.toInt() ?? env.updatedAtMs,
            deleted: Value(data['deleted'] as bool? ?? env.deleted),
            syncDirty: const Value(false),
          ),
        );
      case 'device':
        if (_devices == null) return false;
        return _devices.mergeRemoteDevice(
          SyncedDevice(
            id: data['id'] as String,
            name: data['name'] as String,
            platform: SyncedDevice.normalizePlatform(data['platform'] as String?),
            lastSeenAtMs:
                (data['lastSeenAtMs'] as num?)?.toInt() ?? env.updatedAtMs,
            updatedAtMs:
                (data['updatedAtMs'] as num?)?.toInt() ?? env.updatedAtMs,
            deleted: data['deleted'] as bool? ?? env.deleted,
            syncDirty: false,
          ),
        );
      default:
        return false;
    }
  }
}
