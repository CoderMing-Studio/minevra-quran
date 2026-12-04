import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// User-selectable theme options: 4 palettes + system follow.
enum AppThemeMode {
  system,
  paper,
  dark,
  amoled,
  sepia,
}

abstract final class AppTheme {
  static const double cardRadius = 22;
  static const double pillRadius = 999;
  static const double sheetRadius = 28;

  static ThemeData build(AppColors colors, {required Brightness brightness}) {
    final typography = AppTypography.fromColors(colors);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: colors.bg,
      canvasColor: colors.bg,
      dividerColor: colors.border,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.accent,
        onPrimary: Colors.white,
        secondary: colors.primaryActionBg,
        onSecondary: colors.primaryActionFg,
        error: colors.accent,
        onError: Colors.white,
        surface: colors.surface,
        onSurface: colors.text,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.bg,
        foregroundColor: colors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: typography.titleSerif,
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: 1,
        space: 1,
      ),
      extensions: <ThemeExtension<dynamic>>[
        colors,
        typography,
      ],
    );
  }

  static ThemeData paper() =>
      build(AppColors.paper, brightness: Brightness.light);

  static ThemeData dark() =>
      build(AppColors.dark, brightness: Brightness.dark);

  static ThemeData amoled() =>
      build(AppColors.amoled, brightness: Brightness.dark);

  static ThemeData sepia() =>
      build(AppColors.sepia, brightness: Brightness.light);
}
