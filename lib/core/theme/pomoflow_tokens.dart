import 'package:flutter/material.dart';
import '../../data/settings/app_settings.dart';

/// Semantic design tokens for Pomoflow's Braun / Libadwaita anti-AI-slop system.
/// No gradients, no neon, no glassmorphism, no heavy shadows.
@immutable
class PomoflowTokens extends ThemeExtension<PomoflowTokens> {
  const PomoflowTokens({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.text,
    required this.muted,
    required this.focus,
    required this.breakAccent,
    required this.danger,
  });

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color border;
  final Color text;
  final Color muted;
  final Color focus;
  final Color breakAccent;
  final Color danger;

  /// Light theme — "Sıcak Kâğıt"
  static const light = PomoflowTokens(
    bg: Color(0xFFF6F5F1),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEDEBE4),
    border: Color(0xFFDCD9CF),
    text: Color(0xFF181816),
    muted: Color(0xFF6A6860),
    focus: Color(0xFFD95D39),
    breakAccent: Color(0xFF3D7A5A),
    danger: Color(0xFFB33A2E),
  );

  /// Dark theme — "Saf Kömür"
  static const dark = PomoflowTokens(
    bg: Color(0xFF141413),
    surface: Color(0xFF1C1C1A),
    surface2: Color(0xFF242421),
    border: Color(0xFF2E2E2A),
    text: Color(0xFFF2F0EB),
    muted: Color(0xFF8E8C84),
    focus: Color(0xFFE26B48),
    breakAccent: Color(0xFF519872),
    danger: Color(0xFFD45A4C),
  );

  /// Dracula Light (Alucard)
  static const draculaLight = PomoflowTokens(
    bg: Color(0xFFF8F8F2),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFECECE4),
    border: Color(0xFFD5D5CA),
    text: Color(0xFF282A36),
    muted: Color(0xFF5B6488),
    focus: Color(0xFF644AC9),
    breakAccent: Color(0xFF1F7A3E),
    danger: Color(0xFFCB3A2A),
  );

  /// Dracula
  static const dracula = PomoflowTokens(
    bg: Color(0xFF282A36),
    surface: Color(0xFF303342),
    surface2: Color(0xFF383B4D),
    border: Color(0xFF44475A),
    text: Color(0xFFF8F8F2),
    muted: Color(0xFF8B97BD),
    focus: Color(0xFFBD93F9),
    breakAccent: Color(0xFF50FA7B),
    danger: Color(0xFFFF5555),
  );

  /// Catppuccin Mocha
  static const catppuccinMocha = PomoflowTokens(
    bg: Color(0xFF181825),
    surface: Color(0xFF1E1E2E),
    surface2: Color(0xFF313244),
    border: Color(0xFF45475A),
    text: Color(0xFFCDD6F4),
    muted: Color(0xFFA6ADC8),
    focus: Color(0xFFFAB387),
    breakAccent: Color(0xFFA6E3A1),
    danger: Color(0xFFF38BA8),
  );

  /// Catppuccin Latte
  static const catppuccinLatte = PomoflowTokens(
    bg: Color(0xFFEFF1F5),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFE6E9EF),
    border: Color(0xFFCCD0DA),
    text: Color(0xFF4C4F69),
    muted: Color(0xFF6C6F85),
    focus: Color(0xFFFE640B),
    breakAccent: Color(0xFF40A02B),
    danger: Color(0xFFD20F39),
  );

  /// Nord Light (Snow Storm)
  static const nordLight = PomoflowTokens(
    bg: Color(0xFFECEFF4),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFE5E9F0),
    border: Color(0xFFCCD4E0),
    text: Color(0xFF2E3440),
    muted: Color(0xFF4C566A),
    focus: Color(0xFF4C709C),
    breakAccent: Color(0xFF4F7A4A),
    danger: Color(0xFFB54954),
  );

  /// Nord
  static const nord = PomoflowTokens(
    bg: Color(0xFF2E3440),
    surface: Color(0xFF3B4252),
    surface2: Color(0xFF434C5E),
    border: Color(0xFF4C566A),
    text: Color(0xFFECEFF4),
    muted: Color(0xFFA5B0C4),
    focus: Color(0xFF88C0D0),
    breakAccent: Color(0xFFA3BE8C),
    danger: Color(0xFFBF616A),
  );

  /// Gruvbox Light
  static const gruvboxLight = PomoflowTokens(
    bg: Color(0xFFFBF1C7),
    surface: Color(0xFFFFFBE8),
    surface2: Color(0xFFEBDBB2),
    border: Color(0xFFD5C4A1),
    text: Color(0xFF3C3836),
    muted: Color(0xFF665C54),
    focus: Color(0xFFAF3A03),
    breakAccent: Color(0xFF427B58),
    danger: Color(0xFFCC241D),
  );

  /// Gruvbox Dark
  static const gruvboxDark = PomoflowTokens(
    bg: Color(0xFF282828),
    surface: Color(0xFF32302F),
    surface2: Color(0xFF3C3836),
    border: Color(0xFF504945),
    text: Color(0xFFEBDBB2),
    muted: Color(0xFFA89984),
    focus: Color(0xFFFE8019),
    breakAccent: Color(0xFFB8BB26),
    danger: Color(0xFFFB4934),
  );

  /// Tokyo Night Day (Light)
  static const tokyoNightLight = PomoflowTokens(
    bg: Color(0xFFE1E2E7),
    surface: Color(0xFFF4F5F8),
    surface2: Color(0xFFD5D6DB),
    border: Color(0xFFBEC1CE),
    text: Color(0xFF343B58),
    muted: Color(0xFF565A6E),
    focus: Color(0xFF3760BF),
    breakAccent: Color(0xFF587539),
    danger: Color(0xFFC64343),
  );

  /// Tokyo Night
  static const tokyoNight = PomoflowTokens(
    bg: Color(0xFF1A1B26),
    surface: Color(0xFF24283B),
    surface2: Color(0xFF2F3549),
    border: Color(0xFF3B4261),
    text: Color(0xFFC0CAF5),
    muted: Color(0xFF8C96B8),
    focus: Color(0xFF7AA2F7),
    breakAccent: Color(0xFF9ECE6A),
    danger: Color(0xFFF7768E),
  );

  static (PomoflowTokens tokens, Brightness brightness) resolvePreset(
    AppThemePreset preset,
  ) =>
      switch (preset) {
        AppThemePreset.warmPaper || AppThemePreset.system => (
            light,
            Brightness.light,
          ),
        AppThemePreset.pureCharcoal => (dark, Brightness.dark),
        AppThemePreset.draculaLight => (draculaLight, Brightness.light),
        AppThemePreset.dracula => (dracula, Brightness.dark),
        AppThemePreset.catppuccinMocha => (catppuccinMocha, Brightness.dark),
        AppThemePreset.catppuccinLatte => (catppuccinLatte, Brightness.light),
        AppThemePreset.nordLight => (nordLight, Brightness.light),
        AppThemePreset.nord => (nord, Brightness.dark),
        AppThemePreset.gruvboxLight => (gruvboxLight, Brightness.light),
        AppThemePreset.gruvboxDark => (gruvboxDark, Brightness.dark),
        AppThemePreset.tokyoNightLight => (tokyoNightLight, Brightness.light),
        AppThemePreset.tokyoNight => (tokyoNight, Brightness.dark),
      };

  static (PomoflowTokens lightTokens, PomoflowTokens darkTokens) resolveFamily(
    AppThemeFamily family,
  ) =>
      switch (family) {
        AppThemeFamily.defaultTheme => (light, dark),
        AppThemeFamily.catppuccin => (catppuccinLatte, catppuccinMocha),
        AppThemeFamily.dracula => (draculaLight, dracula),
        AppThemeFamily.nord => (nordLight, nord),
        AppThemeFamily.gruvbox => (gruvboxLight, gruvboxDark),
        AppThemeFamily.tokyoNight => (tokyoNightLight, tokyoNight),
      };

  Color onColor(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
          ? const Color(0xFFFFFFFF)
          : const Color(0xFF141413);

  @override
  PomoflowTokens copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? border,
    Color? text,
    Color? muted,
    Color? focus,
    Color? breakAccent,
    Color? danger,
  }) {
    return PomoflowTokens(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      border: border ?? this.border,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      focus: focus ?? this.focus,
      breakAccent: breakAccent ?? this.breakAccent,
      danger: danger ?? this.danger,
    );
  }

  @override
  PomoflowTokens lerp(ThemeExtension<PomoflowTokens>? other, double t) {
    if (other is! PomoflowTokens) return this;
    return PomoflowTokens(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      border: Color.lerp(border, other.border, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      breakAccent: Color.lerp(breakAccent, other.breakAccent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

extension PomoflowTokensX on BuildContext {
  PomoflowTokens get tokens =>
      Theme.of(this).extension<PomoflowTokens>() ?? PomoflowTokens.light;
}
