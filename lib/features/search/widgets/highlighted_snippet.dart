import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/normalize.dart';

/// Displays a search result snippet with normalized-aware match highlighting
/// (e.g., searching `hikaye` highlights `hikâye`, searching `كتاب` highlights `كِتَـٰب`).
class HighlightedSnippet extends StatelessWidget {
  const HighlightedSnippet({
    super.key,
    required this.text,
    required this.query,
    required this.lang,
    required this.style,
    this.maxLines = 3,
    this.textDirection,
  });

  final String text;
  final String query;
  final String lang;
  final TextStyle style;
  final int maxLines;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final normQuery = TextNormalizer.normalizeForLang(
      query,
      lang: lang,
      loose: lang.toLowerCase() == 'tr',
    );
    final queryTokens = normQuery
        .split(RegExp(r'\s+'))
        .where((String t) => t.isNotEmpty)
        .toList(growable: false);

    if (queryTokens.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textDirection: textDirection,
      );
    }

    // Tokenize display text by whitespace while keeping delimiters so
    // underlying displayed text is never altered.
    final spans = <TextSpan>[];
    final wordRegex = RegExp(r'\S+|\s+');
    final highlightStyle = style.copyWith(
      backgroundColor: colors.accent.withValues(alpha: 0.18),
      color: colors.text,
      fontWeight: FontWeight.w600,
    );

    for (final match in wordRegex.allMatches(text)) {
      final segment = match.group(0)!;
      if (segment.trim().isEmpty) {
        spans.add(TextSpan(text: segment));
        continue;
      }
      final normWord = TextNormalizer.normalizeForLang(
        segment,
        lang: lang,
        loose: lang.toLowerCase() == 'tr',
      );
      final isHit = queryTokens.any((String q) => normWord.contains(q));
      spans.add(
        TextSpan(
          text: segment,
          style: isHit ? highlightStyle : null,
        ),
      );
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textDirection: textDirection,
    );
  }
}
