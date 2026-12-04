import 'package:flutter/material.dart';

/// Semantic color tokens defined in Section 1.5.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.accent,
    required this.primaryActionBg,
    required this.primaryActionFg,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color accent;
  final Color primaryActionBg;
  final Color primaryActionFg;

  static const AppColors paper = AppColors(
    bg: Color(0xFFFAF7F2),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1ECE3),
    border: Color(0xFFE6DFD3),
    text: Color(0xFF1D1B18),
    textMuted: Color(0xFF7B746A),
    accent: Color(0xFFC2453D),
    primaryActionBg: Color(0xFF1D1B18),
    primaryActionFg: Color(0xFFFAF7F2),
  );

  static const AppColors dark = AppColors(
    bg: Color(0xFF121212),
    surface: Color(0xFF1C1C1D),
    surfaceAlt: Color(0xFF262627),
    border: Color(0xFF2C2C2E),
    text: Color(0xFFF3F1ED),
    textMuted: Color(0xFFA29D95),
    accent: Color(0xFFE5645C),
    primaryActionBg: Color(0xFFF3F1ED),
    primaryActionFg: Color(0xFF121212),
  );

  static const AppColors amoled = AppColors(
    bg: Color(0xFF000000),
    surface: Color(0xFF0E0E0E),
    surfaceAlt: Color(0xFF171717),
    border: Color(0xFF232323),
    text: Color(0xFFF3F1ED),
    textMuted: Color(0xFFA29D95),
    accent: Color(0xFFE5645C),
    primaryActionBg: Color(0xFFF3F1ED),
    primaryActionFg: Color(0xFF000000),
  );

  static const AppColors sepia = AppColors(
    bg: Color(0xFFF3E9D2),
    surface: Color(0xFFFAF2E0),
    surfaceAlt: Color(0xFFEADFC4),
    border: Color(0xFFE0D3B5),
    text: Color(0xFF3B2F20),
    textMuted: Color(0xFF8A7960),
    accent: Color(0xFFA4492E),
    primaryActionBg: Color(0xFF1D1B18),
    primaryActionFg: Color(0xFFFAF2E0),
  );

  @override
  AppColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? text,
    Color? textMuted,
    Color? accent,
    Color? primaryActionBg,
    Color? primaryActionFg,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      primaryActionBg: primaryActionBg ?? this.primaryActionBg,
      primaryActionFg: primaryActionFg ?? this.primaryActionFg,
    );
  }

  @override
  AppColors lerp(covariant ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t) ?? bg,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t) ?? surfaceAlt,
      border: Color.lerp(border, other.border, t) ?? border,
      text: Color.lerp(text, other.text, t) ?? text,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      primaryActionBg: Color.lerp(primaryActionBg, other.primaryActionBg, t) ??
          primaryActionBg,
      primaryActionFg: Color.lerp(primaryActionFg, other.primaryActionFg, t) ??
          primaryActionFg,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.paper;
}
