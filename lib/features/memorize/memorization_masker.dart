import 'package:flutter/foundation.dart';

/// How much of an ayah text is masked during silent self-testing.
enum MemorizeMaskLevel {
  visible,
  partial,
  firstWordOnly,
  hidden,
}

/// Single word token rendered in the silent memorization card.
@immutable
class MaskedToken {
  const MaskedToken({
    required this.index,
    required this.text,
    required this.isHiddenByMask,
    required this.isRevealed,
  });

  final int index;
  final String text;
  final bool isHiddenByMask;
  final bool isRevealed;

  /// True when the token should currently render as a masked placeholder.
  bool get isCurrentlyHidden => isHiddenByMask && !isRevealed;
}

/// Pure text-masking utility for silent verse memorization.
/// Never mutates underlying script text; only hides/reveals whole whitespace tokens.
class MemorizationMasker {
  const MemorizationMasker._();

  static final RegExp _whitespace = RegExp(r'\s+');

  static List<String> tokenize(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const <String>[];
    return trimmed
        .split(_whitespace)
        .where((String part) => part.isNotEmpty)
        .toList(growable: false);
  }

  static bool shouldHideIndex(int index, int totalCount, MemorizeMaskLevel level) {
    if (totalCount <= 0) return false;
    switch (level) {
      case MemorizeMaskLevel.visible:
        return false;
      case MemorizeMaskLevel.partial:
        if (totalCount == 1) return true;
        return index.isOdd;
      case MemorizeMaskLevel.firstWordOnly:
        return index > 0;
      case MemorizeMaskLevel.hidden:
        return true;
    }
  }

  static List<MaskedToken> buildTokens({
    required String text,
    required MemorizeMaskLevel level,
    Set<int> revealedIndices = const <int>{},
  }) {
    final words = tokenize(text);
    final total = words.length;
    return List<MaskedToken>.generate(
      total,
      (int i) => MaskedToken(
        index: i,
        text: words[i],
        isHiddenByMask: shouldHideIndex(i, total, level),
        isRevealed: revealedIndices.contains(i),
      ),
      growable: false,
    );
  }

  /// Returns the index of the next still-hidden token, or `null` if all are visible.
  static int? nextHiddenIndex({
    required String text,
    required MemorizeMaskLevel level,
    Set<int> revealedIndices = const <int>{},
  }) {
    final tokens = buildTokens(
      text: text,
      level: level,
      revealedIndices: revealedIndices,
    );
    for (final token in tokens) {
      if (token.isCurrentlyHidden) return token.index;
    }
    return null;
  }
}
