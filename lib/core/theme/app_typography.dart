import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typography scale with dedicated styles for Arabic, translation, tafsir, and UI.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.displaySerif,
    required this.titleSerif,
    required this.arabicQuran,
    required this.arabicAlt,
    required this.translation,
    required this.tafsir,
    required this.uiBody,
    required this.uiLabel,
    required this.tagMono,
  });

  final TextStyle displaySerif;
  final TextStyle titleSerif;
  final TextStyle arabicQuran;
  final TextStyle arabicAlt;
  final TextStyle translation;
  final TextStyle tafsir;
  final TextStyle uiBody;
  final TextStyle uiLabel;
  final TextStyle tagMono;

  static AppTypography fromColors(AppColors colors) {
    return AppTypography(
      displaySerif: TextStyle(
        fontFamily: 'Literata',
        fontSize: 26,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: colors.text,
      ),
      titleSerif: TextStyle(
        fontFamily: 'Literata',
        fontSize: 20,
        height: 1.35,
        fontWeight: FontWeight.w600,
        color: colors.text,
      ),
      arabicQuran: TextStyle(
        fontFamily: 'AmiriQuran',
        fontSize: 28,
        height: 2.0,
        fontWeight: FontWeight.w400,
        color: colors.text,
      ),
      arabicAlt: TextStyle(
        fontFamily: 'NotoNaskhArabic',
        fontSize: 22,
        height: 1.85,
        fontWeight: FontWeight.w400,
        color: colors.text,
      ),
      translation: TextStyle(
        fontFamily: 'Literata',
        fontSize: 16.5,
        height: 1.65,
        fontWeight: FontWeight.w400,
        color: colors.text,
      ),
      tafsir: TextStyle(
        fontFamily: 'Literata',
        fontSize: 15.5,
        height: 1.75,
        fontWeight: FontWeight.w400,
        color: colors.text,
      ),
      uiBody: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14.5,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: colors.text,
      ),
      uiLabel: TextStyle(
        fontFamily: 'Inter',
        fontSize: 12.5,
        height: 1.3,
        fontWeight: FontWeight.w500,
        color: colors.textMuted,
      ),
      tagMono: TextStyle(
        fontFamily: 'monospace',
        fontSize: 12,
        height: 1.2,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: colors.textMuted,
      ),
    );
  }

  @override
  AppTypography copyWith({
    TextStyle? displaySerif,
    TextStyle? titleSerif,
    TextStyle? arabicQuran,
    TextStyle? arabicAlt,
    TextStyle? translation,
    TextStyle? tafsir,
    TextStyle? uiBody,
    TextStyle? uiLabel,
    TextStyle? tagMono,
  }) {
    return AppTypography(
      displaySerif: displaySerif ?? this.displaySerif,
      titleSerif: titleSerif ?? this.titleSerif,
      arabicQuran: arabicQuran ?? this.arabicQuran,
      arabicAlt: arabicAlt ?? this.arabicAlt,
      translation: translation ?? this.translation,
      tafsir: tafsir ?? this.tafsir,
      uiBody: uiBody ?? this.uiBody,
      uiLabel: uiLabel ?? this.uiLabel,
      tagMono: tagMono ?? this.tagMono,
    );
  }

  @override
  AppTypography lerp(covariant ThemeExtension<AppTypography>? other, double t) {
    if (other is! AppTypography) return this;
    return AppTypography(
      displaySerif:
          TextStyle.lerp(displaySerif, other.displaySerif, t) ?? displaySerif,
      titleSerif: TextStyle.lerp(titleSerif, other.titleSerif, t) ?? titleSerif,
      arabicQuran:
          TextStyle.lerp(arabicQuran, other.arabicQuran, t) ?? arabicQuran,
      arabicAlt: TextStyle.lerp(arabicAlt, other.arabicAlt, t) ?? arabicAlt,
      translation:
          TextStyle.lerp(translation, other.translation, t) ?? translation,
      tafsir: TextStyle.lerp(tafsir, other.tafsir, t) ?? tafsir,
      uiBody: TextStyle.lerp(uiBody, other.uiBody, t) ?? uiBody,
      uiLabel: TextStyle.lerp(uiLabel, other.uiLabel, t) ?? uiLabel,
      tagMono: TextStyle.lerp(tagMono, other.tagMono, t) ?? tagMono,
    );
  }
}

extension AppTypographyContext on BuildContext {
  AppTypography get typography =>
      Theme.of(this).extension<AppTypography>() ??
      AppTypography.fromColors(AppColors.paper);
}
