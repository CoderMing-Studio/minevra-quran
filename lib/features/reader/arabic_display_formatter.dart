import '../../data/packs/pack_models.dart';

/// User-selectable Arabic font families bundled offline under `assets/fonts/`.
enum ArabicFontFamily {
  amiriQuran('AmiriQuran'),
  notoNaskh('NotoNaskhArabic');

  const ArabicFontFamily(this.fontFamilyName);

  final String fontFamilyName;

  static ArabicFontFamily fromWire(String? raw) {
    for (final value in ArabicFontFamily.values) {
      if (value.name == raw || value.fontFamilyName == raw) {
        return value;
      }
    }
    return ArabicFontFamily.amiriQuran;
  }
}

/// Display-only formatting helper for Arabic Quranic text.
///
/// Underlying database rows are NEVER modified; stripping diacritics or pause
/// marks happens strictly on the rendered copy when toggled by the user.
abstract final class ArabicDisplayFormatter {
  // Arabic harakat / vowel marks (fatha, damma, kasra, tanwin, shadda, sukun,
  // superscript alef, etc.).
  static final RegExp _harakatRegex = RegExp(r'[ً-ٰٟ]');

  // Quranic pause / waqf and annotation signs (U+06D6..U+06ED, U+0615..U+061A).
  static final RegExp _pauseMarksRegex = RegExp(r'[ؕ-ؚۖ-ۭ]');

  static final RegExp _multiSpaceRegex = RegExp(r'\s{2,}');

  static const List<String> _arabicIndicDigits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  static String formatAyahText({
    required AyahRecord ayah,
    required ArabicScriptOption script,
    required bool showHarakat,
    required bool showPauseMarks,
  }) {
    var text = ayah.rawTextForScript(script);
    if (!showHarakat) {
      text = text.replaceAll(_harakatRegex, '');
    }
    if (!showPauseMarks) {
      text = text.replaceAll(_pauseMarksRegex, '');
    }
    if (!showHarakat || !showPauseMarks) {
      text = text.replaceAll(_multiSpaceRegex, ' ').trim();
    }
    return text;
  }

  /// Formats an integer into Arabic-Indic digits enclosed in an ornate marker
  /// for inline Mushaf rendering (e.g. `﴿١﴾`).
  static String formatAyahOrnament(int ayahNumber) {
    final digits = ayahNumber.toString();
    final buffer = StringBuffer('﴿');
    for (var i = 0; i < digits.length; i++) {
      final code = digits.codeUnitAt(i) - 0x30;
      if (code >= 0 && code <= 9) {
        buffer.write(_arabicIndicDigits[code]);
      } else {
        buffer.write(digits[i]);
      }
    }
    buffer.write('﴾');
    return buffer.toString();
  }
}
