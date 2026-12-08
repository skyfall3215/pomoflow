import 'package:flutter/material.dart';

enum AppThemeFamily {
  defaultTheme('default'),
  catppuccin('catppuccin'),
  dracula('dracula'),
  nord('nord'),
  gruvbox('gruvbox'),
  tokyoNight('tokyo_night');

  const AppThemeFamily(this.storageKey);
  final String storageKey;

  AppThemePreset get lightPreset => switch (this) {
        AppThemeFamily.defaultTheme => AppThemePreset.warmPaper,
        AppThemeFamily.catppuccin => AppThemePreset.catppuccinLatte,
        AppThemeFamily.dracula => AppThemePreset.draculaLight,
        AppThemeFamily.nord => AppThemePreset.nordLight,
        AppThemeFamily.gruvbox => AppThemePreset.gruvboxLight,
        AppThemeFamily.tokyoNight => AppThemePreset.tokyoNightLight,
      };

  AppThemePreset get darkPreset => switch (this) {
        AppThemeFamily.defaultTheme => AppThemePreset.pureCharcoal,
        AppThemeFamily.catppuccin => AppThemePreset.catppuccinMocha,
        AppThemeFamily.dracula => AppThemePreset.dracula,
        AppThemeFamily.nord => AppThemePreset.nord,
        AppThemeFamily.gruvbox => AppThemePreset.gruvboxDark,
        AppThemeFamily.tokyoNight => AppThemePreset.tokyoNight,
      };

  AppThemePreset presetFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkPreset : lightPreset;

  static AppThemeFamily fromKey(String? key) => switch (key) {
        'catppuccin' => AppThemeFamily.catppuccin,
        'dracula' => AppThemeFamily.dracula,
        'nord' => AppThemeFamily.nord,
        'gruvbox' => AppThemeFamily.gruvbox,
        'tokyo_night' => AppThemeFamily.tokyoNight,
        _ => AppThemeFamily.defaultTheme,
      };
}

enum AppThemePreset {
  system('system'),
  warmPaper('warm_paper'),
  pureCharcoal('pure_charcoal'),
  catppuccinLatte('catppuccin_latte'),
  catppuccinMocha('catppuccin_mocha'),
  draculaLight('dracula_light'),
  dracula('dracula'),
  nordLight('nord_light'),
  nord('nord'),
  gruvboxLight('gruvbox_light'),
  gruvboxDark('gruvbox_dark'),
  tokyoNightLight('tokyo_night_light'),
  tokyoNight('tokyo_night');

  const AppThemePreset(this.storageKey);
  final String storageKey;

  AppThemeFamily get family => switch (this) {
        AppThemePreset.system ||
        AppThemePreset.warmPaper ||
        AppThemePreset.pureCharcoal =>
          AppThemeFamily.defaultTheme,
        AppThemePreset.catppuccinLatte ||
        AppThemePreset.catppuccinMocha =>
          AppThemeFamily.catppuccin,
        AppThemePreset.draculaLight ||
        AppThemePreset.dracula =>
          AppThemeFamily.dracula,
        AppThemePreset.nordLight ||
        AppThemePreset.nord =>
          AppThemeFamily.nord,
        AppThemePreset.gruvboxLight ||
        AppThemePreset.gruvboxDark =>
          AppThemeFamily.gruvbox,
        AppThemePreset.tokyoNightLight ||
        AppThemePreset.tokyoNight =>
          AppThemeFamily.tokyoNight,
      };

  ThemeMode get themeMode => switch (this) {
        AppThemePreset.system => ThemeMode.system,
        AppThemePreset.warmPaper ||
        AppThemePreset.catppuccinLatte ||
        AppThemePreset.draculaLight ||
        AppThemePreset.nordLight ||
        AppThemePreset.gruvboxLight ||
        AppThemePreset.tokyoNightLight =>
          ThemeMode.light,
        AppThemePreset.pureCharcoal ||
        AppThemePreset.catppuccinMocha ||
        AppThemePreset.dracula ||
        AppThemePreset.nord ||
        AppThemePreset.gruvboxDark ||
        AppThemePreset.tokyoNight =>
          ThemeMode.dark,
      };

  static AppThemePreset fromKey(String? key) => switch (key) {
        'warm_paper' => AppThemePreset.warmPaper,
        'pure_charcoal' => AppThemePreset.pureCharcoal,
        'dracula_light' => AppThemePreset.draculaLight,
        'dracula' => AppThemePreset.dracula,
        'catppuccin_mocha' => AppThemePreset.catppuccinMocha,
        'catppuccin_latte' => AppThemePreset.catppuccinLatte,
        'nord_light' => AppThemePreset.nordLight,
        'nord' => AppThemePreset.nord,
        'gruvbox_light' => AppThemePreset.gruvboxLight,
        'gruvbox_dark' => AppThemePreset.gruvboxDark,
        'tokyo_night_light' => AppThemePreset.tokyoNightLight,
        'tokyo_night' => AppThemePreset.tokyoNight,
        _ => AppThemePreset.system,
      };
}

enum FocusMode {
  flowtime('flowtime'),
  pomodoro('pomodoro');

  const FocusMode(this.storageKey);
  final String storageKey;

  static FocusMode fromKey(String? key) => switch (key) {
        'pomodoro' => FocusMode.pomodoro,
        _ => FocusMode.flowtime,
      };
}

enum FlowtimeBreakFormula {
  ratio20('ratio_20'),
  readBivens('read_bivens');

  const FlowtimeBreakFormula(this.storageKey);
  final String storageKey;

  static FlowtimeBreakFormula fromKey(String? key) => switch (key) {
        'read_bivens' => FlowtimeBreakFormula.readBivens,
        _ => FlowtimeBreakFormula.ratio20,
      };
}

enum PomodoroPreset {
  p25_5('25/5', 25, 5),
  p50_10('50/10', 50, 10),
  p90_20('90/20', 90, 20),
  custom('custom', 25, 5);

  const PomodoroPreset(this.label, this.focusMinutes, this.shortBreakMinutes);
  final String label;
  final int focusMinutes;
  final int shortBreakMinutes;

  static PomodoroPreset fromKey(String? key) => switch (key) {
        '50/10' => PomodoroPreset.p50_10,
        '90/20' => PomodoroPreset.p90_20,
        'custom' => PomodoroPreset.custom,
        _ => PomodoroPreset.p25_5,
      };
}

@immutable
class AppSettings {
  const AppSettings({
    this.themeFamily = AppThemeFamily.defaultTheme,
    this.themeMode = ThemeMode.system,
    this.defaultMode = FocusMode.flowtime,
    this.flowtimeFormula = FlowtimeBreakFormula.ratio20,
    this.pomodoroPreset = PomodoroPreset.p25_5,
    this.pomodoroLongBreakMinutes = 15,
    this.customPomodoroFocusMinutes = 25,
    this.customPomodoroShortBreakMinutes = 5,
    this.amoledMode = false,
    this.alarmSoundEnabled = true,
    this.selectedTagId,
    this.closeToTray = true,
    this.firebaseProjectId,
    this.firebaseApiKey,
  });

  final AppThemeFamily themeFamily;
  final ThemeMode themeMode;
  final FocusMode defaultMode;
  final FlowtimeBreakFormula flowtimeFormula;
  final PomodoroPreset pomodoroPreset;
  final int pomodoroLongBreakMinutes; // 5..60
  final int customPomodoroFocusMinutes; // 5..120
  final int customPomodoroShortBreakMinutes; // 1..45
  final bool amoledMode;
  final bool alarmSoundEnabled;
  final String? selectedTagId;
  final bool closeToTray;
  final String? firebaseProjectId;
  final String? firebaseApiKey;

  int get effectivePomodoroFocusMinutes =>
      pomodoroPreset == PomodoroPreset.custom
          ? customPomodoroFocusMinutes
          : pomodoroPreset.focusMinutes;

  int get effectivePomodoroShortBreakMinutes =>
      pomodoroPreset == PomodoroPreset.custom
          ? customPomodoroShortBreakMinutes
          : pomodoroPreset.shortBreakMinutes;

  String get effectivePomodoroLabel =>
      '$effectivePomodoroFocusMinutes/$effectivePomodoroShortBreakMinutes';

  AppThemePreset get themePreset => switch (themeMode) {
        ThemeMode.system => AppThemePreset.system,
        ThemeMode.light => themeFamily.lightPreset,
        ThemeMode.dark => themeFamily.darkPreset,
      };

  AppThemePreset effectivePreset(Brightness platformBrightness) =>
      switch (themeMode) {
        ThemeMode.light => themeFamily.lightPreset,
        ThemeMode.dark => themeFamily.darkPreset,
        ThemeMode.system => themeFamily.presetFor(platformBrightness),
      };

  AppSettings copyWith({
    AppThemeFamily? themeFamily,
    ThemeMode? themeMode,
    FocusMode? defaultMode,
    FlowtimeBreakFormula? flowtimeFormula,
    PomodoroPreset? pomodoroPreset,
    int? pomodoroLongBreakMinutes,
    int? customPomodoroFocusMinutes,
    int? customPomodoroShortBreakMinutes,
    bool? amoledMode,
    bool? alarmSoundEnabled,
    String? Function()? selectedTagId,
    bool? closeToTray,
    String? Function()? firebaseProjectId,
    String? Function()? firebaseApiKey,
  }) {
    return AppSettings(
      themeFamily: themeFamily ?? this.themeFamily,
      themeMode: themeMode ?? this.themeMode,
      defaultMode: defaultMode ?? this.defaultMode,
      flowtimeFormula: flowtimeFormula ?? this.flowtimeFormula,
      pomodoroPreset: pomodoroPreset ?? this.pomodoroPreset,
      pomodoroLongBreakMinutes:
          pomodoroLongBreakMinutes ?? this.pomodoroLongBreakMinutes,
      customPomodoroFocusMinutes:
          customPomodoroFocusMinutes ?? this.customPomodoroFocusMinutes,
      customPomodoroShortBreakMinutes: customPomodoroShortBreakMinutes ??
          this.customPomodoroShortBreakMinutes,
      amoledMode: amoledMode ?? this.amoledMode,
      alarmSoundEnabled: alarmSoundEnabled ?? this.alarmSoundEnabled,
      selectedTagId:
          selectedTagId != null ? selectedTagId() : this.selectedTagId,
      closeToTray: closeToTray ?? this.closeToTray,
      firebaseProjectId: firebaseProjectId != null
          ? firebaseProjectId()
          : this.firebaseProjectId,
      firebaseApiKey:
          firebaseApiKey != null ? firebaseApiKey() : this.firebaseApiKey,
    );
  }
}
