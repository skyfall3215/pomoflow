import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/pomoflow_theme.dart';
import '../../../core/theme/pomoflow_tokens.dart';
import '../../../data/db/app_database.dart';
import '../../../data/providers.dart';
import '../../../data/settings/app_settings.dart';
import '../../../l10n/app_localizations.dart';
import 'sync_section.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _newTagController = TextEditingController();

  @override
  void dispose() {
    _newTagController.dispose();
    super.dispose();
  }

  Future<void> _addTag(int currentCount) async {
    final name = _newTagController.text.trim();
    if (name.isEmpty) return;
    await ref.read(appDatabaseProvider).upsertTag(
          id: const Uuid().v4(),
          name: name,
          sortOrder: currentCount,
          updatedAtMs: ref.read(clockProvider).nowUtc().millisecondsSinceEpoch,
        );
    _newTagController.clear();
  }

  Future<void> _deleteTag(BuildContext context, Tag tag) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tagDeleteConfirmTitle),
        content: Text(l10n.tagDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: tokens.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(appDatabaseProvider).softDeleteTag(
            tag.id,
            ref.read(clockProvider).nowUtc().millisecondsSinceEpoch,
          );
      if (ref.read(settingsProvider).selectedTagId == tag.id) {
        await ref.read(settingsProvider.notifier).setSelectedTagId(null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final settingsCtrl = ref.read(settingsProvider.notifier);
    final tags = ref.watch(activeTagsProvider).valueOrNull ?? const <Tag>[];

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
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsThemeLabel,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text(l10n.settingsThemeSystem),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text(l10n.settingsThemeLight),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text(l10n.settingsThemeDark),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (set) =>
                          settingsCtrl.setThemeMode(set.first),
                    ),
                  ],
                ),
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
                    SegmentedButton<PomodoroPreset>(
                      showSelectedIcon: false,
                      segments: [
                        for (final preset in PomodoroPreset.values)
                          ButtonSegment(
                            value: preset,
                            label: Text(
                              preset.label,
                              style: const TextStyle(
                                fontFeatures: PomoflowTheme.tabularFeatures,
                              ),
                            ),
                          ),
                      ],
                      selected: {settings.pomodoroPreset},
                      onSelectionChanged: (set) =>
                          settingsCtrl.setPomodoroPreset(set.first),
                    ),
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
                      value: settings.pomodoroLongBreakMinutes.toDouble(),
                      min: 15,
                      max: 30,
                      divisions: 3,
                      activeColor: tokens.focus,
                      onChanged: (v) => settingsCtrl
                          .setPomodoroLongBreakMinutes(v.round()),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Tags
            _SectionHeader(title: l10n.settingsSectionTags),
            _SettingsCard(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newTagController,
                            onSubmitted: (_) => _addTag(tags.length),
                            decoration: InputDecoration(
                              hintText: l10n.tagAddHint,
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: () => _addTag(tags.length),
                          child: Text(l10n.actionAdd),
                        ),
                      ],
                    ),
                    if (tags.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final tag in tags)
                            InputChip(
                              label: Text(tag.name),
                              backgroundColor: tokens.surface2,
                              side: BorderSide(color: tokens.border, width: 1),
                              onDeleted: () => _deleteTag(context, tag),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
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
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.border, width: 1),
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
