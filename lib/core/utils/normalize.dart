/// Deterministic text normalization helpers for search indexing and querying.
///
/// The exact same rules are documented in `docs/NORMALIZATION.md` and shared
/// with the `minevra-quran-data` pack generator via `test/fixtures/normalize_cases.json`.
/// Displayed text is NEVER altered by these functions.
abstract final class TextNormalizer {
  static final RegExp _arabicRemoveRegex = RegExp(
    r'[\u0610-\u061A\u0640\u064B-\u065F\u0670\u06D6-\u06ED\u08D3-\u08FF]',
  );

  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  /// Normalizes Arabic text for search:
  /// - Removes tatweel (`ـ`), harakat, and Quranic annotation marks.
  /// - Normalizes Alef variants (`أ إ آ ٱ` -> `ا`).
  /// - Normalizes `ى` -> `ي`, `ؤ` -> `و`, `ئ` -> `ي`.
  /// - Collapses consecutive whitespace and trims.
  static String normalizeArabic(String input) {
    if (input.isEmpty) return '';

    final stripped = input.replaceAll(_arabicRemoveRegex, '');
    final buffer = StringBuffer();

    for (var i = 0; i < stripped.length; i++) {
      final code = stripped.codeUnitAt(i);
      switch (code) {
        case 0x0622: // آ
        case 0x0623: // أ
        case 0x0625: // إ
        case 0x0671: // ٱ
          buffer.writeCharCode(0x0627); // ا
        case 0x0649: // ى
        case 0x0626: // ئ
          buffer.writeCharCode(0x064A); // ي
        case 0x0624: // ؤ
          buffer.writeCharCode(0x0648); // و
        default:
          buffer.writeCharCode(code);
      }
    }

    return buffer.toString().replaceAll(_whitespaceRegex, ' ').trim();
  }

  /// Normalizes Turkish text for search:
  /// - Turkish-aware lowercasing (`I` -> `ı`, `İ` -> `i`).
  /// - Circumflex folding (`â` -> `a`, `î` -> `i`, `û` -> `u`).
  /// - When [loose] is true, folds `ç ğ ı ö ş ü` to ASCII (`c g i o s u`).
  /// - Collapses consecutive whitespace and trims.
  static String normalizeTurkish(String input, {bool loose = false}) {
    if (input.isEmpty) return '';

    final turkLower = input
        .replaceAll('I\u0307', 'i')
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase()
        .replaceAll('\u0307', '');

    final buffer = StringBuffer();
    for (var i = 0; i < turkLower.length; i++) {
      final ch = turkLower[i];
      switch (ch) {
        case 'â':
          buffer.write('a');
        case 'î':
          buffer.write('i');
        case 'û':
          buffer.write('u');
        case 'ç':
          buffer.write(loose ? 'c' : 'ç');
        case 'ğ':
          buffer.write(loose ? 'g' : 'ğ');
        case 'ı':
          buffer.write(loose ? 'i' : 'ı');
        case 'ö':
          buffer.write(loose ? 'o' : 'ö');
        case 'ş':
          buffer.write(loose ? 's' : 'ş');
        case 'ü':
          buffer.write(loose ? 'u' : 'ü');
        default:
          buffer.write(ch);
      }
    }

    return buffer.toString().replaceAll(_whitespaceRegex, ' ').trim();
  }

  /// Dispatches normalization based on ISO language code (`ar`, `tr`, or fallback).
  static String normalizeForLang(
    String input, {
    required String lang,
    bool loose = false,
  }) {
    final code = lang.toLowerCase();
    if (code == 'ar') {
      return normalizeArabic(input);
    }
    if (code == 'tr') {
      return normalizeTurkish(input, loose: loose);
    }
    return input.toLowerCase().replaceAll(_whitespaceRegex, ' ').trim();
  }
}
