import 'package:flutter/material.dart';

/// Theme-aware highlighter colors for ayahs and translation/tafsir passages.
abstract final class HighlightPalette {
  static const List<String> colorKeys = <String>[
    'amber',
    'mint',
    'rose',
    'sky',
  ];

  static Color backgroundFor(String key, {required Brightness brightness}) {
    final isDark = brightness == Brightness.dark;
    return switch (key) {
      'amber' => isDark
          ? const Color(0x44F59E0B)
          : const Color(0x4DFDE68A),
      'mint' => isDark
          ? const Color(0x4434D399)
          : const Color(0x4DA7F3D0),
      'rose' => isDark
          ? const Color(0x44FB7185)
          : const Color(0x4DFECDD3),
      'sky' => isDark
          ? const Color(0x4438BDF8)
          : const Color(0x4DBAE6FD),
      _ => isDark
          ? const Color(0x44F59E0B)
          : const Color(0x4DFDE68A),
    };
  }

  static Color swatchFor(String key) {
    return switch (key) {
      'amber' => const Color(0xFFF59E0B),
      'mint' => const Color(0xFF10B981),
      'rose' => const Color(0xFFF43F5E),
      'sky' => const Color(0xFF0EA5E9),
      _ => const Color(0xFFF59E0B),
    };
  }
}
