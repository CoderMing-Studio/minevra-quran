import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/utils/normalize.dart';

void main() {
  final raw = File('test/fixtures/normalize_cases.json').readAsStringSync();
  final data = jsonDecode(raw) as Map<String, Object?>;

  group('TextNormalizer golden vectors', () {
    test('normalizes Arabic cases', () {
      final cases = data['arabic']! as List<Object?>;
      for (final item in cases) {
        final entry = item! as Map<String, Object?>;
        final input = entry['input']! as String;
        final expected = entry['expected']! as String;
        expect(
          TextNormalizer.normalizeArabic(input),
          expected,
          reason: 'Arabic input: "$input"',
        );
      }
    });

    test('normalizes Turkish strict cases', () {
      final cases = data['turkish_strict']! as List<Object?>;
      for (final item in cases) {
        final entry = item! as Map<String, Object?>;
        final input = entry['input']! as String;
        final expected = entry['expected']! as String;
        expect(
          TextNormalizer.normalizeTurkish(input, loose: false),
          expected,
          reason: 'Turkish strict input: "$input"',
        );
      }
    });

    test('normalizes Turkish loose cases', () {
      final cases = data['turkish_loose']! as List<Object?>;
      for (final item in cases) {
        final entry = item! as Map<String, Object?>;
        final input = entry['input']! as String;
        final expected = entry['expected']! as String;
        expect(
          TextNormalizer.normalizeTurkish(input, loose: true),
          expected,
          reason: 'Turkish loose input: "$input"',
        );
      }
    });

    test('dispatches by language code', () {
      expect(
        TextNormalizer.normalizeForLang('İSTANBUL', lang: 'tr', loose: true),
        'istanbul',
      );
      expect(
        TextNormalizer.normalizeForLang('أَحمَد', lang: 'ar'),
        'احمد',
      );
      expect(
        TextNormalizer.normalizeForLang('  Hello   World  ', lang: 'en'),
        'hello world',
      );
    });
  });
}
