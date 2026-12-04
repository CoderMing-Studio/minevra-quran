import 'package:flutter/material.dart';

/// Theme-aware accessible color palette for Quranic Tajweed rules.
abstract final class TajweedPalette {
  static const List<String> knownRules = <String>[
    'ghunnah',
    'idgham',
    'ikhfa',
    'iqlab',
    'qalqalah',
    'madd',
  ];

  static Color colorForRule(String rule, {required Brightness brightness}) {
    final isDark = brightness == Brightness.dark;
    return switch (rule.toLowerCase()) {
      'ghunnah' => isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
      'idgham' => isDark ? const Color(0xFFC084FC) : const Color(0xFF7E22CE),
      'ikhfa' => isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D),
      'iqlab' => isDark ? const Color(0xFF38BDF8) : const Color(0xFF0369A1),
      'qalqalah' => isDark ? const Color(0xFFFB923C) : const Color(0xFFC2410C),
      'madd' => isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C),
      _ => isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
    };
  }
}
