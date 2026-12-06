import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/clock/clock.dart';
import 'db/app_database.dart';
import 'settings/app_settings.dart';
import 'settings/settings_repository.dart';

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
}

final settingsProvider =
    StateNotifierProvider<SettingsController, AppSettings>((ref) {
  return SettingsController(ref.watch(settingsRepositoryProvider));
});

final activeTagsProvider = StreamProvider<List<Tag>>((ref) {
  return ref.watch(appDatabaseProvider).watchActiveTags();
});
