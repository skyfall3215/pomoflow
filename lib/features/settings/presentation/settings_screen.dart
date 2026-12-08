import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/pomoflow_theme.dart';
import '../../../core/theme/pomoflow_tokens.dart';
import '../../../data/providers.dart';
import '../../../data/settings/app_settings.dart';
import '../../../l10n/app_localizations.dart';
import '../../timer/domain/timer_controller.dart';
import 'sync_section.dart';
import 'theme_picker_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final settingsCtrl = ref.read(settingsProvider.notifier);

    Future<void> updateCustomDurations({
      required int focusMinutes,
      required int shortBreakMinutes,
    }) async {
      await settingsCtrl.setCustomPomodoroDurations(
        focusMinutes: focusMinutes,
        shortBreakMinutes: shortBreakMinutes,
      );
      ref.read(timerControllerProvider.notifier).refreshIdleDuration();
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            // Appearance
            _SectionHeader(title: l10n.settingsSectionAppearance),
            _SettingsCard(
              child: Column(
                children: [
                  InkWell(
                    key: const Key('open_theme_picker_button'),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(10),
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ThemePickerScreen(),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          ThemeSwatchPreview(
                            preset: settings.themePreset,
                            family: settings.themeFamily,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.settingsThemeLabel,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  activeThemeSummary(l10n, settings),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.settingsThemeChangeAction,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: tokens.muted,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right,
                            size: 18,
                            color: tokens.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Divider(height: 1, color: tokens.border),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        key: const Key('quick_theme_mode_segment'),
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.system,
                            label: Text(l10n.settingsThemeSystem),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.light,
                            label: Text(l10n.settingsThemeModeLight),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.dark,
                            label: Text(l10n.settingsThemeModeDark),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (set) {
                          settingsCtrl.setThemeMode(set.first);
                        },
                      ),
                    ),
                  ),
                  Divider(height: 1, color: tokens.border),
                  SwitchListTile(
                    key: const Key('settings_amoled_switch'),
                    title: Text(
                      l10n.settingsAmoledModeLabel,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    subtitle: Text(
                      l10n.settingsAmoledModeDesc,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    value: settings.amoledMode,
                    activeTrackColor: tokens.focus,
                    onChanged: settingsCtrl.setAmoledMode,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Flowtime
            _SectionHeader(title: l10n.settingsSectionFlowtime),
            _SettingsCard(
              child: Column(
                children: [
                  _RadioRow<FlowtimeBreakFormula>(
                    title: l10n.settingsBreakFormulaRatio20,
                    value: FlowtimeBreakFormula.ratio20,
                    groupValue: settings.flowtimeFormula,
                    onChanged: settingsCtrl.setFlowtimeFormula,
                  ),
                  Divider(height: 1, color: tokens.border),
                  _RadioRow<FlowtimeBreakFormula>(
                    title: l10n.settingsBreakFormulaReadBivens,
                    subtitle: l10n.settingsBreakFormulaReadBivensDesc,
                    value: FlowtimeBreakFormula.readBivens,
                    groupValue: settings.flowtimeFormula,
                    onChanged: settingsCtrl.setFlowtimeFormula,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Pomodoro
            _SectionHeader(title: l10n.settingsSectionPomodoro),
            _SettingsCard(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsPomodoroPresetLabel,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in PomodoroPreset.values)
                          _PresetChip(
                            key: Key('pomodoro_preset_${preset.label}'),
                            label: preset == PomodoroPreset.custom
                                ? l10n.settingsPomodoroCustom
                                : preset.label,
                            selected: settings.pomodoroPreset == preset,
                            onTap: () async {
                              await settingsCtrl.setPomodoroPreset(preset);
                              ref
                                  .read(timerControllerProvider.notifier)
                                  .refreshIdleDuration();
                            },
                          ),
                      ],
                    ),
                    if (settings.pomodoroPreset == PomodoroPreset.custom) ...[
                      const SizedBox(height: 14),
                      Container(
                        key: const Key('custom_pomodoro_controls'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tokens.surface2,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: tokens.border, width: 1),
                        ),
                        child: Column(
                          children: [
                            _DurationControlRow(
                              label: l10n.settingsPomodoroFocusMinutesLabel,
                              value: settings.customPomodoroFocusMinutes,
                              min: 5,
                              max: 120,
                              minusKey: const Key('custom_focus_minus_button'),
                              plusKey: const Key('custom_focus_plus_button'),
                              valueKey: const Key('custom_focus_value_button'),
                              sliderKey: const Key('custom_focus_slider'),
                              onChanged: (v) => updateCustomDurations(
                                focusMinutes: v,
                                shortBreakMinutes:
                                    settings.customPomodoroShortBreakMinutes,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _DurationControlRow(
                              label:
                                  l10n.settingsPomodoroShortBreakMinutesLabel,
                              value: settings.customPomodoroShortBreakMinutes,
                              min: 1,
                              max: 45,
                              minusKey:
                                  const Key('custom_short_break_minus_button'),
                              plusKey:
                                  const Key('custom_short_break_plus_button'),
                              valueKey:
                                  const Key('custom_short_break_value_button'),
                              sliderKey: const Key('custom_short_break_slider'),
                              onChanged: (v) => updateCustomDurations(
                                focusMinutes:
                                    settings.customPomodoroFocusMinutes,
                                shortBreakMinutes: v,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.settingsPomodoroLongBreakLabel,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          l10n.settingsMinutesUnit(
                            settings.pomodoroLongBreakMinutes,
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: tokens.text,
                            fontFeatures: PomoflowTheme.tabularFeatures,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      key: const Key('pomodoro_long_break_slider'),
                      value: settings.pomodoroLongBreakMinutes
                          .clamp(5, 60)
                          .toDouble(),
                      min: 5,
                      max: 60,
                      divisions: 55,
                      activeColor: tokens.focus,
                      onChanged: (v) => settingsCtrl
                          .setPomodoroLongBreakMinutes(v.round()),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Sound & Alarm
            _SectionHeader(title: l10n.settingsSectionSound),
            _SettingsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    key: const Key('settings_alarm_sound_switch'),
                    title: Text(
                      l10n.settingsAlarmSoundLabel,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    subtitle: Text(
                      l10n.settingsAlarmSoundDesc,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    value: settings.alarmSoundEnabled,
                    activeTrackColor: tokens.focus,
                    onChanged: settingsCtrl.setAlarmSoundEnabled,
                  ),
                  Divider(height: 1, color: tokens.border),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: OutlinedButton.icon(
                      key: const Key('settings_alarm_sound_test_button'),
                      icon: const Icon(Icons.volume_up_outlined, size: 18),
                      label: Text(l10n.settingsAlarmSoundTestAction),
                      onPressed: () {
                        unawaited(
                          ref.read(alarmSoundServiceProvider).playChime(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Zero-knowledge E2EE Sync
            _SectionHeader(title: l10n.settingsSectionSync),
            const _SettingsCard(
              child: SyncSection(),
            ),
            if (Platform.isWindows) ...[
              const SizedBox(height: 24),
              _SectionHeader(title: l10n.settingsSectionDesktop),
              _SettingsCard(
                child: SwitchListTile(
                  title: Text(
                    l10n.settingsCloseToTrayLabel,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  subtitle: Text(
                    l10n.settingsCloseToTrayDesc,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  value: settings.closeToTray,
                  activeTrackColor: tokens.focus,
                  onChanged: settingsCtrl.setCloseToTray,
                ),
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: selected ? tokens.focus : tokens.surface2,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? tokens.focus : tokens.border,
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? tokens.onColor(tokens.focus) : tokens.text,
              fontFeatures: PomoflowTheme.tabularFeatures,
            ),
          ),
        ),
      ),
    );
  }
}

class _DurationControlRow extends StatelessWidget {
  const _DurationControlRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.minusKey,
    required this.plusKey,
    required this.valueKey,
    required this.sliderKey,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final Key minusKey;
  final Key plusKey;
  final Key valueKey;
  final Key sliderKey;
  final ValueChanged<int> onChanged;

  Future<void> _editNumberDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: value.toString());
    final entered = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: '$min–$max',
          ),
          onSubmitted: (raw) {
            final parsed = int.tryParse(raw.trim());
            if (parsed != null) {
              Navigator.of(ctx).pop(parsed.clamp(min, max));
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null) {
                Navigator.of(ctx).pop(parsed.clamp(min, max));
              }
            },
            child: Text(l10n.actionSave),
          ),
        ],
      ),
    );
    controller.dispose();
    if (entered != null && entered != value) {
      onChanged(entered);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final clamped = value.clamp(min, max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            IconButton(
              key: minusKey,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.remove, size: 18),
              onPressed: clamped > min ? () => onChanged(clamped - 1) : null,
            ),
            InkWell(
              key: valueKey,
              onTap: () => _editNumberDialog(context),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: tokens.border, width: 1),
                ),
                child: Text(
                  l10n.settingsMinutesUnit(clamped),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.text,
                    fontFeatures: PomoflowTheme.tabularFeatures,
                  ),
                ),
              ),
            ),
            IconButton(
              key: plusKey,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.add, size: 18),
              onPressed: clamped < max ? () => onChanged(clamped + 1) : null,
            ),
          ],
        ),
        Slider(
          key: sliderKey,
          value: clamped.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          activeColor: tokens.focus,
          onChanged: (v) => onChanged(v.round()),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w600,
          color: tokens.muted,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: tokens.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: tokens.border, width: 1),
      ),
      child: child,
    );
  }
}

class _RadioRow<T> extends StatelessWidget {
  const _RadioRow({
    required this.title,
    this.subtitle,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final T value;
  final T groupValue;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final selected = value == groupValue;

    return InkWell(
      onTap: () => onChanged(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? tokens.focus : tokens.border,
                  width: selected ? 5 : 1.5,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.muted,
                        fontFeatures: PomoflowTheme.tabularFeatures,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
