import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/clock/clock.dart';
import 'device_name_generator.dart';

@immutable
class SyncedDevice {
  const SyncedDevice({
    required this.id,
    required this.name,
    required this.platform,
    required this.lastSeenAtMs,
    required this.updatedAtMs,
    this.deleted = false,
    this.syncDirty = false,
  });

  final String id;
  final String name;

  /// One of `'windows' | 'android' | 'macos' | 'linux' | 'other'`.
  final String platform;
  final int lastSeenAtMs;
  final int updatedAtMs;
  final bool deleted;
  final bool syncDirty;

  static const Set<String> validPlatforms = {
    'windows',
    'android',
    'macos',
    'linux',
    'other',
  };

  static String normalizePlatform(String? value) {
    if (value != null && validPlatforms.contains(value)) {
      return value;
    }
    return 'other';
  }

  SyncedDevice copyWith({
    String? id,
    String? name,
    String? platform,
    int? lastSeenAtMs,
    int? updatedAtMs,
    bool? deleted,
    bool? syncDirty,
  }) {
    return SyncedDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      platform: platform ?? this.platform,
      lastSeenAtMs: lastSeenAtMs ?? this.lastSeenAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      deleted: deleted ?? this.deleted,
      syncDirty: syncDirty ?? this.syncDirty,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'platform': platform,
      'lastSeenAtMs': lastSeenAtMs,
      'updatedAtMs': updatedAtMs,
      'deleted': deleted,
      'syncDirty': syncDirty,
    };
  }

  factory SyncedDevice.fromJson(Map<String, dynamic> json) {
    return SyncedDevice(
      id: json['id'] as String,
      name: json['name'] as String,
      platform: normalizePlatform(json['platform'] as String?),
      lastSeenAtMs: (json['lastSeenAtMs'] as num?)?.toInt() ?? 0,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ??
          (json['updatedAt'] as num?)?.toInt() ??
          0,
      deleted: json['deleted'] as bool? ?? false,
      syncDirty: json['syncDirty'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncedDevice &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          platform == other.platform &&
          lastSeenAtMs == other.lastSeenAtMs &&
          updatedAtMs == other.updatedAtMs &&
          deleted == other.deleted &&
          syncDirty == other.syncDirty;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        platform,
        lastSeenAtMs,
        updatedAtMs,
        deleted,
        syncDirty,
      );

  @override
  String toString() =>
      'SyncedDevice(id: $id, name: $name, platform: $platform, '
      'lastSeenAtMs: $lastSeenAtMs, updatedAtMs: $updatedAtMs, '
      'deleted: $deleted, syncDirty: $syncDirty)';
}

@immutable
class DeviceRegistryState {
  const DeviceRegistryState({
    required this.localDeviceId,
    required this.devices,
  });

  final String localDeviceId;
  final List<SyncedDevice> devices;

  SyncedDevice get localDevice {
    for (final d in devices) {
      if (d.id == localDeviceId) return d;
    }
    return SyncedDevice(
      id: localDeviceId,
      name: '',
      platform: 'other',
      lastSeenAtMs: 0,
      updatedAtMs: 0,
    );
  }

  List<SyncedDevice> get activeDevices {
    final local = <SyncedDevice>[];
    final remotes = <SyncedDevice>[];
    for (final d in devices) {
      if (d.deleted) continue;
      if (d.id == localDeviceId) {
        local.add(d);
      } else {
        remotes.add(d);
      }
    }
    remotes.sort((a, b) => b.lastSeenAtMs.compareTo(a.lastSeenAtMs));
    return List.unmodifiable([...local, ...remotes]);
  }

  List<SyncedDevice> get remoteDevices {
    final remotes = devices
        .where((d) => !d.deleted && d.id != localDeviceId)
        .toList()
      ..sort((a, b) => b.lastSeenAtMs.compareTo(a.lastSeenAtMs));
    return List.unmodifiable(remotes);
  }
}

class DeviceRegistryController extends StateNotifier<DeviceRegistryState> {
  DeviceRegistryController({
    required SharedPreferences prefs,
    required Clock clock,
    Random? random,
    String? platformOverride,
  })  : _prefs = prefs,
        _clock = clock,
        _random = random,
        super(
          _loadOrInit(
            prefs: prefs,
            clock: clock,
            random: random,
            platformOverride: platformOverride,
          ),
        ) {
    // Persist immediately when initialized for the first time.
    if (_prefs.getString(_kLocalDeviceId) != state.localDeviceId ||
        _prefs.getString(_kDevicesJson) == null) {
      unawaited(_persist());
    }
  }

  static const _kLocalDeviceId = 'sync.local_device_id';
  static const _kDevicesJson = 'sync.devices_json';
  static const int _touchSyncThrottleMs = 5 * 60 * 1000;
  static const Uuid _uuid = Uuid();

  final SharedPreferences _prefs;
  final Clock _clock;
  final Random? _random;

  bool _hasTouched = false;
  int _lastDirtyTouchAtMs = 0;

  static String _detectPlatform(String? platformOverride) {
    if (platformOverride != null) {
      return SyncedDevice.normalizePlatform(platformOverride);
    }
    if (kIsWeb) return 'other';
    if (Platform.isWindows) return 'windows';
    if (Platform.isAndroid) return 'android';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isLinux) return 'linux';
    return 'other';
  }

  static DeviceRegistryState _loadOrInit({
    required SharedPreferences prefs,
    required Clock clock,
    Random? random,
    String? platformOverride,
  }) {
    final storedId = prefs.getString(_kLocalDeviceId)?.trim();
    final localId =
        (storedId == null || storedId.isEmpty) ? _uuid.v4() : storedId;

    final devices = <SyncedDevice>[];
    final rawJson = prefs.getString(_kDevicesJson);
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              devices.add(SyncedDevice.fromJson(item));
            } else if (item is Map) {
              devices.add(
                SyncedDevice.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        }
      } catch (_) {
        // Ignore corrupted JSON and re-initialize local device below.
      }
    }

    final hasLocal = devices.any((d) => d.id == localId);
    if (!hasLocal) {
      final nowMs = clock.nowUtc().millisecondsSinceEpoch;
      devices.add(
        SyncedDevice(
          id: localId,
          name: DeviceNameGenerator.generate(random),
          platform: _detectPlatform(platformOverride),
          lastSeenAtMs: nowMs,
          updatedAtMs: nowMs,
          deleted: false,
          syncDirty: true,
        ),
      );
    }

    return DeviceRegistryState(
      localDeviceId: localId,
      devices: List.unmodifiable(devices),
    );
  }

  Future<void> _persist() async {
    await _prefs.setString(_kLocalDeviceId, state.localDeviceId);
    await _prefs.setString(
      _kDevicesJson,
      jsonEncode(state.devices.map((d) => d.toJson()).toList()),
    );
  }

  void _replaceLocalDevice(SyncedDevice updatedLocal) {
    final next = state.devices
        .map((d) => d.id == state.localDeviceId ? updatedLocal : d)
        .toList();
    if (!next.any((d) => d.id == state.localDeviceId)) {
      next.add(updatedLocal);
    }
    state = DeviceRegistryState(
      localDeviceId: state.localDeviceId,
      devices: List.unmodifiable(next),
    );
  }

  Future<void> renameLocalDevice(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;

    final nowMs = _clock.nowUtc().millisecondsSinceEpoch;
    final updated = state.localDevice.copyWith(
      name: trimmed,
      lastSeenAtMs: nowMs,
      updatedAtMs: nowMs,
      deleted: false,
      syncDirty: true,
    );
    _replaceLocalDevice(updated);
    await _persist();
  }

  Future<String> randomizeLocalDeviceName([Random? random]) async {
    final currentName = state.localDevice.name;
    final rng = random ?? _random;
    var nextName = DeviceNameGenerator.generate(rng);
    for (var i = 0; i < 8 && nextName == currentName; i++) {
      nextName = DeviceNameGenerator.generate(rng);
    }

    final nowMs = _clock.nowUtc().millisecondsSinceEpoch;
    final updated = state.localDevice.copyWith(
      name: nextName,
      lastSeenAtMs: nowMs,
      updatedAtMs: nowMs,
      deleted: false,
      syncDirty: true,
    );
    _replaceLocalDevice(updated);
    await _persist();
    return nextName;
  }

  Future<void> touchLocalDevice() async {
    final nowMs = _clock.nowUtc().millisecondsSinceEpoch;
    final current = state.localDevice;
    final shouldMarkDirty =
        !_hasTouched || (nowMs - _lastDirtyTouchAtMs) > _touchSyncThrottleMs;

    _hasTouched = true;
    if (shouldMarkDirty) {
      _lastDirtyTouchAtMs = nowMs;
    }

    final updated = current.copyWith(
      lastSeenAtMs: nowMs,
      updatedAtMs: nowMs,
      syncDirty: current.syncDirty || shouldMarkDirty,
    );
    _replaceLocalDevice(updated);
    await _persist();
  }

  Future<void> removeRemoteDevice(String deviceId) async {
    if (deviceId == state.localDeviceId) return;
    final idx = state.devices.indexWhere((d) => d.id == deviceId);
    if (idx < 0) return;

    final nowMs = _clock.nowUtc().millisecondsSinceEpoch;
    final next = List<SyncedDevice>.of(state.devices);
    next[idx] = next[idx].copyWith(
      deleted: true,
      updatedAtMs: nowMs,
      syncDirty: true,
    );
    state = DeviceRegistryState(
      localDeviceId: state.localDeviceId,
      devices: List.unmodifiable(next),
    );
    await _persist();
  }

  List<SyncedDevice> getDirtyDevices() {
    return state.devices.where((d) => d.syncDirty).toList(growable: false);
  }

  Future<void> clearDeviceDirty(String id, int expectedUpdatedAt) async {
    final idx = state.devices.indexWhere(
      (d) => d.id == id && d.updatedAtMs == expectedUpdatedAt && d.syncDirty,
    );
    if (idx < 0) return;

    final next = List<SyncedDevice>.of(state.devices);
    next[idx] = next[idx].copyWith(syncDirty: false);
    state = DeviceRegistryState(
      localDeviceId: state.localDeviceId,
      devices: List.unmodifiable(next),
    );
    await _persist();
  }

  Future<bool> mergeRemoteDevice(SyncedDevice remote) async {
    final existingIdx = state.devices.indexWhere((d) => d.id == remote.id);
    if (existingIdx >= 0 &&
        state.devices[existingIdx].updatedAtMs >= remote.updatedAtMs) {
      return false;
    }

    final merged = remote.copyWith(
      deleted: remote.id == state.localDeviceId ? false : remote.deleted,
      syncDirty: false,
    );
    final next = List<SyncedDevice>.of(state.devices);
    if (existingIdx >= 0) {
      next[existingIdx] = merged;
    } else {
      next.add(merged);
    }

    state = DeviceRegistryState(
      localDeviceId: state.localDeviceId,
      devices: List.unmodifiable(next),
    );
    await _persist();
    return true;
  }

  Future<void> markAllDevicesDirty() async {
    final next = state.devices
        .map((d) => d.copyWith(syncDirty: true))
        .toList(growable: false);
    state = DeviceRegistryState(
      localDeviceId: state.localDeviceId,
      devices: List.unmodifiable(next),
    );
    await _persist();
  }
}
