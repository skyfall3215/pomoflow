import 'package:flutter/material.dart';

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
