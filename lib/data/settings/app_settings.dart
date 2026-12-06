import 'package:flutter/material.dart';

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
  p90_20('90/20', 90, 20);

  const PomodoroPreset(this.label, this.focusMinutes, this.shortBreakMinutes);
  final String label;
  final int focusMinutes;
  final int shortBreakMinutes;

  static PomodoroPreset fromKey(String? key) => switch (key) {
        '50/10' => PomodoroPreset.p50_10,
        '90/20' => PomodoroPreset.p90_20,
        _ => PomodoroPreset.p25_5,
      };
}

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.defaultMode = FocusMode.flowtime,
    this.flowtimeFormula = FlowtimeBreakFormula.ratio20,
    this.pomodoroPreset = PomodoroPreset.p25_5,
    this.pomodoroLongBreakMinutes = 15,
    this.selectedTagId,
    this.closeToTray = true,
  });

  final ThemeMode themeMode;
  final FocusMode defaultMode;
  final FlowtimeBreakFormula flowtimeFormula;
  final PomodoroPreset pomodoroPreset;
  final int pomodoroLongBreakMinutes; // 15..30
  final String? selectedTagId;
  final bool closeToTray;

  AppSettings copyWith({
    ThemeMode? themeMode,
    FocusMode? defaultMode,
    FlowtimeBreakFormula? flowtimeFormula,
    PomodoroPreset? pomodoroPreset,
    int? pomodoroLongBreakMinutes,
    String? Function()? selectedTagId,
    bool? closeToTray,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      defaultMode: defaultMode ?? this.defaultMode,
      flowtimeFormula: flowtimeFormula ?? this.flowtimeFormula,
      pomodoroPreset: pomodoroPreset ?? this.pomodoroPreset,
      pomodoroLongBreakMinutes:
          pomodoroLongBreakMinutes ?? this.pomodoroLongBreakMinutes,
      selectedTagId:
          selectedTagId != null ? selectedTagId() : this.selectedTagId,
      closeToTray: closeToTray ?? this.closeToTray,
    );
  }
}
