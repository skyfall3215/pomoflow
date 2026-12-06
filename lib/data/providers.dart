import 'package:flutter/material.dart';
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

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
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
    state = state.copyWith(pomodoroLongBreakMinutes: minutes.clamp(15, 30));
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

final syncEngineProvider = Provider<SyncEngine>((ref) {
  return SyncEngine(
    database: ref.watch(appDatabaseProvider),
    crypto: ref.watch(vaultCryptoProvider),
    identityStore: ref.watch(vaultIdentityStoreProvider),
    config: ref.watch(firebaseConfigProvider),
    authClient: ref.watch(firebaseAuthRestClientProvider),
    firestoreClient: ref.watch(firestoreRestClientProvider),
    cursorStore: PrefsSyncCursorStore(ref.watch(sharedPreferencesProvider)),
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
