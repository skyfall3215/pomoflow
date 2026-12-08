import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/pomoflow_tokens.dart';
import '../../../data/providers.dart';
import '../../../data/settings/app_settings.dart';
import '../../../l10n/app_localizations.dart';

String themePresetLabel(AppLocalizations l10n, AppThemePreset preset) =>
    switch (preset) {
      AppThemePreset.system => l10n.settingsThemeSystem,
      AppThemePreset.warmPaper => l10n.settingsThemeLight,
      AppThemePreset.pureCharcoal => l10n.settingsThemeDark,
      AppThemePreset.draculaLight => l10n.settingsThemeDraculaLight,
      AppThemePreset.dracula => l10n.settingsThemeDracula,
      AppThemePreset.catppuccinMocha => l10n.settingsThemeCatppuccinMocha,
      AppThemePreset.catppuccinLatte => l10n.settingsThemeCatppuccinLatte,
      AppThemePreset.nordLight => l10n.settingsThemeNordLight,
      AppThemePreset.nord => l10n.settingsThemeNord,
      AppThemePreset.gruvboxLight => l10n.settingsThemeGruvboxLight,
      AppThemePreset.gruvboxDark => l10n.settingsThemeGruvboxDark,
      AppThemePreset.tokyoNightLight => l10n.settingsThemeTokyoNightLight,
      AppThemePreset.tokyoNight => l10n.settingsThemeTokyoNight,
    };

String themeFamilyLabel(AppLocalizations l10n, AppThemeFamily family) =>
    switch (family) {
      AppThemeFamily.defaultTheme => l10n.settingsThemeFamilyDefault,
      AppThemeFamily.catppuccin => l10n.settingsThemeFamilyCatppuccin,
      AppThemeFamily.dracula => l10n.settingsThemeFamilyDracula,
      AppThemeFamily.nord => l10n.settingsThemeFamilyNord,
      AppThemeFamily.gruvbox => l10n.settingsThemeFamilyGruvbox,
      AppThemeFamily.tokyoNight => l10n.settingsThemeFamilyTokyoNight,
    };

String activeThemeSummary(AppLocalizations l10n, AppSettings settings) =>
    switch (settings.themeMode) {
      ThemeMode.system => l10n.settingsThemeSystemSummary(
          themeFamilyLabel(l10n, settings.themeFamily),
        ),
      ThemeMode.light =>
        themePresetLabel(l10n, settings.themeFamily.lightPreset),
      ThemeMode.dark => themePresetLabel(l10n, settings.themeFamily.darkPreset),
    };

class ThemeSwatchPreview extends StatelessWidget {
  const ThemeSwatchPreview({
    super.key,
    required this.preset,
    this.family,
  });

  final AppThemePreset preset;
  final AppThemeFamily? family;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (preset == AppThemePreset.system) {
      return _SplitSystemSwatch(
        family: family ?? AppThemeFamily.defaultTheme,
        borderColor: tokens.border,
      );
    }
    final (previewTokens, _) = PomoflowTokens.resolvePreset(preset);
    return _PaletteSwatches(
      palette: previewTokens,
      borderColor: tokens.border,
    );
  }
}

class ThemePickerScreen extends ConsumerWidget {
  const ThemePickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final settingsCtrl = ref.read(settingsProvider.notifier);
    final activeBrightness = Theme.of(context).brightness;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsThemePickerTitle),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            children: [
              // Quick Light / Dark / System selector that preserves theme family
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tokens.border, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.settingsThemeModeLabel,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: tokens.muted,
                              ),
                        ),
                        const Spacer(),
                        Text(
                          activeThemeSummary(l10n, settings),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        key: const Key('picker_theme_mode_segment'),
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
                        onSelectionChanged: (set) =>
                            settingsCtrl.setThemeMode(set.first),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final family in AppThemeFamily.values) ...[
                _ThemeFamilyGroup(
                  family: family,
                  isActiveFamily: settings.themeFamily == family,
                  themeMode: settings.themeMode,
                  activeBrightness: activeBrightness,
                  onSelectFamily: () => settingsCtrl.setThemeFamily(family),
                  onSelectPreset: settingsCtrl.setThemePreset,
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeFamilyGroup extends StatelessWidget {
  const _ThemeFamilyGroup({
    required this.family,
    required this.isActiveFamily,
    required this.themeMode,
    required this.activeBrightness,
    required this.onSelectFamily,
    required this.onSelectPreset,
  });

  final AppThemeFamily family;
  final bool isActiveFamily;
  final ThemeMode themeMode;
  final Brightness activeBrightness;
  final VoidCallback onSelectFamily;
  final ValueChanged<AppThemePreset> onSelectPreset;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final isSystem = isActiveFamily && themeMode == ThemeMode.system;

    final lightSelected = isActiveFamily &&
        (themeMode == ThemeMode.light ||
            (themeMode == ThemeMode.system &&
                activeBrightness == Brightness.light));
    final darkSelected = isActiveFamily &&
        (themeMode == ThemeMode.dark ||
            (themeMode == ThemeMode.system &&
                activeBrightness == Brightness.dark));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSystem ? tokens.focus : tokens.border,
          width: isSystem ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            key: Key('theme_family_${family.storageKey}'),
            onTap: onSelectFamily,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: Row(
                children: [
                  Text(
                    themeFamilyLabel(l10n, family),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: isActiveFamily
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                  ),
                  const Spacer(),
                  if (isSystem)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surface2,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: tokens.focus, width: 1),
                      ),
                      child: Text(
                        l10n.settingsThemeTypeAuto,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: tokens.focus,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ThemePresetCard(
                  preset: family.lightPreset,
                  label: themePresetLabel(l10n, family.lightPreset),
                  selected: lightSelected,
                  onTap: () => onSelectPreset(family.lightPreset),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ThemePresetCard(
                  preset: family.darkPreset,
                  label: themePresetLabel(l10n, family.darkPreset),
                  selected: darkSelected,
                  onTap: () => onSelectPreset(family.darkPreset),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemePresetCard extends StatelessWidget {
  const _ThemePresetCard({
    required this.preset,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreset preset;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final isSystem = preset == AppThemePreset.system;
    final (_, previewBrightness) = PomoflowTokens.resolvePreset(preset);

    final typeLabel = isSystem
        ? l10n.settingsThemeTypeAuto
        : previewBrightness == Brightness.dark
            ? l10n.settingsThemeTypeDark
            : l10n.settingsThemeTypeLight;

    return InkWell(
      key: Key('theme_preset_${preset.storageKey}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? tokens.surface2 : tokens.bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? tokens.focus : tokens.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ThemeSwatchPreview(preset: preset),
                const Spacer(),
                if (selected)
                  Icon(Icons.check_circle, size: 15, color: tokens.focus),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: tokens.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              typeLabel,
              style: TextStyle(fontSize: 11, color: tokens.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplitSystemSwatch extends StatelessWidget {
  const _SplitSystemSwatch({
    required this.family,
    required this.borderColor,
  });

  final AppThemeFamily family;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final (lightPalette, darkPalette) = PomoflowTokens.resolveFamily(family);
    return Container(
      width: 56,
      height: 16,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Row(
          children: [
            Expanded(
              child: Container(
                color: lightPalette.bg,
                alignment: Alignment.center,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: lightPalette.focus,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Container(
                color: darkPalette.bg,
                alignment: Alignment.center,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: darkPalette.focus,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteSwatches extends StatelessWidget {
  const _PaletteSwatches({
    required this.palette,
    required this.borderColor,
  });

  final PomoflowTokens palette;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = [
      palette.bg,
      palette.surface,
      palette.focus,
      palette.breakAccent,
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < colors.length; i++)
          Container(
            width: 12,
            height: 12,
            margin: EdgeInsets.only(right: i < colors.length - 1 ? 4 : 0),
            decoration: BoxDecoration(
              color: colors[i],
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 0.8),
            ),
          ),
      ],
    );
  }
}
