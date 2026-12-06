import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _kThemeMode = 'settings.theme_mode';
  static const _kDefaultMode = 'settings.default_mode';
  static const _kFlowtimeFormula = 'settings.flowtime_formula';
  static const _kPomodoroPreset = 'settings.pomodoro_preset';
  static const _kPomodoroLongBreak = 'settings.pomodoro_long_break_minutes';
  static const _kSelectedTagId = 'settings.selected_tag_id';
  static const _kCloseToTray = 'settings.close_to_tray';

  AppSettings load() {
    final themeStr = _prefs.getString(_kThemeMode);
    final themeMode = switch (themeStr) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    return AppSettings(
      themeMode: themeMode,
      defaultMode: FocusMode.fromKey(_prefs.getString(_kDefaultMode)),
      flowtimeFormula:
          FlowtimeBreakFormula.fromKey(_prefs.getString(_kFlowtimeFormula)),
      pomodoroPreset:
          PomodoroPreset.fromKey(_prefs.getString(_kPomodoroPreset)),
      pomodoroLongBreakMinutes:
          (_prefs.getInt(_kPomodoroLongBreak) ?? 15).clamp(15, 30),
      selectedTagId: _prefs.getString(_kSelectedTagId),
      closeToTray: _prefs.getBool(_kCloseToTray) ?? true,
    );
  }

  Future<void> save(AppSettings settings) async {
    await _prefs.setString(_kThemeMode, switch (settings.themeMode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
    await _prefs.setString(_kDefaultMode, settings.defaultMode.storageKey);
    await _prefs.setString(
      _kFlowtimeFormula,
      settings.flowtimeFormula.storageKey,
    );
    await _prefs.setString(_kPomodoroPreset, settings.pomodoroPreset.label);
    await _prefs.setInt(_kPomodoroLongBreak, settings.pomodoroLongBreakMinutes);
    await _prefs.setBool(_kCloseToTray, settings.closeToTray);
    if (settings.selectedTagId == null) {
      await _prefs.remove(_kSelectedTagId);
    } else {
      await _prefs.setString(_kSelectedTagId, settings.selectedTagId!);
    }
  }
}
