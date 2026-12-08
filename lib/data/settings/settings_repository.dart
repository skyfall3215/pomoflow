import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _kThemeFamily = 'settings.theme_family';
  static const _kThemeMode = 'settings.theme_mode';
  static const _kThemePreset = 'settings.theme_preset';
  static const _kDefaultMode = 'settings.default_mode';
  static const _kFlowtimeFormula = 'settings.flowtime_formula';
  static const _kPomodoroPreset = 'settings.pomodoro_preset';
  static const _kPomodoroLongBreak = 'settings.pomodoro_long_break_minutes';
  static const _kCustomPomodoroFocus = 'settings.custom_pomodoro_focus_minutes';
  static const _kCustomPomodoroShortBreak =
      'settings.custom_pomodoro_short_break_minutes';
  static const _kAmoledMode = 'settings.amoled_mode';
  static const _kAlarmSoundEnabled = 'settings.alarm_sound_enabled';
  static const _kSelectedTagId = 'settings.selected_tag_id';
  static const _kCloseToTray = 'settings.close_to_tray';
  static const _kFirebaseProjectId = 'settings.firebase_project_id';
  static const _kFirebaseApiKey = 'settings.firebase_api_key';

  static ThemeMode _themeModeFromKey(String? key) => switch (key) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  static String _themeModeToKey(ThemeMode mode) => switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };

  AppSettings load() {
    final familyStr = _prefs.getString(_kThemeFamily);
    final AppThemeFamily themeFamily;
    final ThemeMode themeMode;

    if (familyStr != null) {
      themeFamily = AppThemeFamily.fromKey(familyStr);
      themeMode = _themeModeFromKey(_prefs.getString(_kThemeMode));
    } else {
      final presetStr = _prefs.getString(_kThemePreset);
      if (presetStr != null) {
        final legacyPreset = AppThemePreset.fromKey(presetStr);
        themeFamily = legacyPreset.family;
        themeMode = legacyPreset.themeMode;
      } else {
        themeFamily = AppThemeFamily.defaultTheme;
        themeMode = _themeModeFromKey(_prefs.getString(_kThemeMode));
      }
    }

    final projectId = _prefs.getString(_kFirebaseProjectId)?.trim();
    final apiKey = _prefs.getString(_kFirebaseApiKey)?.trim();

    return AppSettings(
      themeFamily: themeFamily,
      themeMode: themeMode,
      defaultMode: FocusMode.fromKey(_prefs.getString(_kDefaultMode)),
      flowtimeFormula:
          FlowtimeBreakFormula.fromKey(_prefs.getString(_kFlowtimeFormula)),
      pomodoroPreset:
          PomodoroPreset.fromKey(_prefs.getString(_kPomodoroPreset)),
      pomodoroLongBreakMinutes:
          (_prefs.getInt(_kPomodoroLongBreak) ?? 15).clamp(5, 60),
      customPomodoroFocusMinutes:
          (_prefs.getInt(_kCustomPomodoroFocus) ?? 25).clamp(5, 120),
      customPomodoroShortBreakMinutes:
          (_prefs.getInt(_kCustomPomodoroShortBreak) ?? 5).clamp(1, 45),
      amoledMode: _prefs.getBool(_kAmoledMode) ?? false,
      alarmSoundEnabled: _prefs.getBool(_kAlarmSoundEnabled) ?? true,
      selectedTagId: _prefs.getString(_kSelectedTagId),
      closeToTray: _prefs.getBool(_kCloseToTray) ?? true,
      firebaseProjectId:
          (projectId == null || projectId.isEmpty) ? null : projectId,
      firebaseApiKey: (apiKey == null || apiKey.isEmpty) ? null : apiKey,
    );
  }

  Future<void> save(AppSettings settings) async {
    await _prefs.setString(_kThemeFamily, settings.themeFamily.storageKey);
    await _prefs.setString(_kThemeMode, _themeModeToKey(settings.themeMode));
    await _prefs.setString(_kThemePreset, settings.themePreset.storageKey);
    await _prefs.setString(_kDefaultMode, settings.defaultMode.storageKey);
    await _prefs.setString(
      _kFlowtimeFormula,
      settings.flowtimeFormula.storageKey,
    );
    await _prefs.setString(_kPomodoroPreset, settings.pomodoroPreset.label);
    await _prefs.setInt(
      _kPomodoroLongBreak,
      settings.pomodoroLongBreakMinutes.clamp(5, 60),
    );
    await _prefs.setInt(
      _kCustomPomodoroFocus,
      settings.customPomodoroFocusMinutes.clamp(5, 120),
    );
    await _prefs.setInt(
      _kCustomPomodoroShortBreak,
      settings.customPomodoroShortBreakMinutes.clamp(1, 45),
    );
    await _prefs.setBool(_kAmoledMode, settings.amoledMode);
    await _prefs.setBool(_kAlarmSoundEnabled, settings.alarmSoundEnabled);
    await _prefs.setBool(_kCloseToTray, settings.closeToTray);
    if (settings.selectedTagId == null) {
      await _prefs.remove(_kSelectedTagId);
    } else {
      await _prefs.setString(_kSelectedTagId, settings.selectedTagId!);
    }

    final projectId = settings.firebaseProjectId?.trim();
    if (projectId == null || projectId.isEmpty) {
      await _prefs.remove(_kFirebaseProjectId);
    } else {
      await _prefs.setString(_kFirebaseProjectId, projectId);
    }

    final apiKey = settings.firebaseApiKey?.trim();
    if (apiKey == null || apiKey.isEmpty) {
      await _prefs.remove(_kFirebaseApiKey);
    } else {
      await _prefs.setString(_kFirebaseApiKey, apiKey);
    }
  }
}
