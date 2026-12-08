import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/clock/clock.dart';
import 'crypto/vault_crypto.dart';
import 'crypto/vault_identity_store.dart';
import 'db/app_database.dart';
import 'settings/app_settings.dart';
import 'settings/settings_repository.dart';
import 'sync/firebase_auth_rest_client.dart';
import 'sync/firebase_config.dart';
import 'sync/firestore_rest_client.dart';
import 'sync/sync_controller.dart';
import 'sync/sync_engine.dart';
import 'sync/synced_device.dart';
import '../platform/alarm_sound_service.dart';
import '../platform/platform_timer_bridge.dart';

final clockProvider = Provider<Clock>((ref) => const SystemClock());

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(sharedPreferencesProvider));
});

class SettingsController extends StateNotifier<AppSettings> {
  SettingsController(this._repo) : super(_repo.load());

  final SettingsRepository _repo;

  Future<void> setThemePreset(AppThemePreset preset) async {
    if (preset == AppThemePreset.system) {
      state = state.copyWith(themeMode: ThemeMode.system);
    } else {
      state = state.copyWith(
        themeFamily: preset.family,
        themeMode: preset.themeMode,
      );
    }
    await _repo.save(state);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _repo.save(state);
  }

  Future<void> setThemeFamily(AppThemeFamily family) async {
    state = state.copyWith(themeFamily: family);
    await _repo.save(state);
  }

  Future<void> setFirebaseConfig({
    required String? projectId,
    required String? apiKey,
  }) async {
    final trimmedProject = projectId?.trim();
    final trimmedKey = apiKey?.trim();
    state = state.copyWith(
      firebaseProjectId: () =>
          (trimmedProject == null || trimmedProject.isEmpty)
              ? null
              : trimmedProject,
      firebaseApiKey: () =>
          (trimmedKey == null || trimmedKey.isEmpty) ? null : trimmedKey,
    );
    await _repo.save(state);
  }

  Future<void> setDefaultMode(FocusMode mode) async {
    state = state.copyWith(defaultMode: mode);
    await _repo.save(state);
  }

  Future<void> setFlowtimeFormula(FlowtimeBreakFormula formula) async {
    state = state.copyWith(flowtimeFormula: formula);
    await _repo.save(state);
  }

  Future<void> setPomodoroPreset(PomodoroPreset preset) async {
    state = state.copyWith(pomodoroPreset: preset);
    await _repo.save(state);
  }

  Future<void> setPomodoroLongBreakMinutes(int minutes) async {
    state = state.copyWith(pomodoroLongBreakMinutes: minutes.clamp(5, 60));
    await _repo.save(state);
  }

  Future<void> setCustomPomodoroDurations({
    required int focusMinutes,
    required int shortBreakMinutes,
  }) async {
    state = state.copyWith(
      pomodoroPreset: PomodoroPreset.custom,
      customPomodoroFocusMinutes: focusMinutes.clamp(5, 120),
      customPomodoroShortBreakMinutes: shortBreakMinutes.clamp(1, 45),
    );
    await _repo.save(state);
  }

  Future<void> setAmoledMode(bool value) async {
    state = state.copyWith(amoledMode: value);
    await _repo.save(state);
  }

  Future<void> setAlarmSoundEnabled(bool value) async {
    state = state.copyWith(alarmSoundEnabled: value);
    await _repo.save(state);
  }

  Future<void> setSelectedTagId(String? tagId) async {
    state = state.copyWith(selectedTagId: () => tagId);
    await _repo.save(state);
  }

  Future<void> setCloseToTray(bool value) async {
    state = state.copyWith(closeToTray: value);
    await _repo.save(state);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsController, AppSettings>((ref) {
  return SettingsController(ref.watch(settingsRepositoryProvider));
});

final activeTagsProvider = StreamProvider<List<Tag>>((ref) {
  return ref.watch(appDatabaseProvider).watchActiveTags();
});

// --- Phase 2: E2EE & Firebase Spark REST Sync ---

final firebaseConfigProvider = Provider<FirebaseConfig>((ref) {
  final (projectId, apiKey) = ref.watch(
    settingsProvider.select((s) => (s.firebaseProjectId, s.firebaseApiKey)),
  );
  final savedProject = projectId?.trim() ?? '';
  final savedKey = apiKey?.trim() ?? '';
  if (savedProject.isNotEmpty && savedKey.isNotEmpty) {
    return FirebaseConfig(projectId: savedProject, apiKey: savedKey);
  }
  return FirebaseConfig.fromEnvironment();
});

final secureKeyValueStoreProvider = Provider<SecureKeyValueStore>((ref) {
  return FlutterSecureKeyValueStore();
});

final vaultIdentityStoreProvider = Provider<VaultIdentityStore>((ref) {
  return VaultIdentityStore(ref.watch(secureKeyValueStoreProvider));
});

final vaultCryptoProvider = Provider<VaultCrypto>((ref) => VaultCrypto());

final firebaseAuthRestClientProvider = Provider<FirebaseAuthRestClient>((ref) {
  return FirebaseAuthRestClient(
    config: ref.watch(firebaseConfigProvider),
    identityStore: ref.watch(vaultIdentityStoreProvider),
    clock: ref.watch(clockProvider),
  );
});

final firestoreRestClientProvider = Provider<FirestoreRestClient>((ref) {
  return FirestoreRestClient(
    config: ref.watch(firebaseConfigProvider),
  );
});

final deviceRegistryProvider =
    StateNotifierProvider<DeviceRegistryController, DeviceRegistryState>((ref) {
  return DeviceRegistryController(
    prefs: ref.watch(sharedPreferencesProvider),
    clock: ref.watch(clockProvider),
  );
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  return SyncEngine(
    database: ref.watch(appDatabaseProvider),
    crypto: ref.watch(vaultCryptoProvider),
    identityStore: ref.watch(vaultIdentityStoreProvider),
    config: ref.watch(firebaseConfigProvider),
    authClient: ref.watch(firebaseAuthRestClientProvider),
    firestoreClient: ref.watch(firestoreRestClientProvider),
    cursorStore: PrefsSyncCursorStore(ref.watch(sharedPreferencesProvider)),
    deviceRegistry: ref.read(deviceRegistryProvider.notifier),
  );
});

final syncControllerProvider =
    StateNotifierProvider<SyncController, SyncUiState>((ref) {
  return SyncController(ref.watch(syncEngineProvider));
});

// --- Phase 3: Platform Native Bridge (Windows Tray / Android Foreground) ---

final platformTimerBridgeProvider = Provider<PlatformTimerBridge>((ref) {
  return const NoopPlatformTimerBridge();
});

final alarmSoundServiceProvider = Provider<AlarmSoundService>((ref) {
  final s = AudioPlayersAlarmSoundService();
  ref.onDispose(s.dispose);
  return s;
});
