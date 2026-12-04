import 'package:flutter/material.dart';

import '../../../data/packs/pack_models.dart';
import '../tajweed_palette.dart';

/// Renders Arabic ayah text with optional Tajweed rule color spans.
/// Never alters the underlying text; safely clamps out-of-bounds offsets.
class TajweedText extends StatelessWidget {
  const TajweedText({
    super.key,
    required this.text,
    required this.style,
    required this.spans,
    this.textAlign = TextAlign.right,
  });

  final String text;
  final TextStyle style;
  final List<TajweedSpan> spans;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    if (spans.isEmpty || text.isEmpty) {
      return Text(
        text,
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
        style: style,
      );
    }

    final brightness = Theme.of(context).brightness;
    final sorted = List<TajweedSpan>.from(spans)
      ..sort(
        (TajweedSpan a, TajweedSpan b) =>
            a.startOffset.compareTo(b.startOffset),
      );

    final children = <TextSpan>[];
    var cursor = 0;

    for (final span in sorted) {
      final start = span.startOffset.clamp(0, text.length);
      final end = span.endOffset.clamp(start, text.length);
      if (start < cursor || start >= end) continue;

      if (start > cursor) {
        children.add(TextSpan(text: text.substring(cursor, start)));
      }
      children.add(
        TextSpan(
          text: text.substring(start, end),
          style: style.copyWith(
            color: TajweedPalette.colorForRule(
              span.rule,
              brightness: brightness,
            ),
          ),
        ),
      );
      cursor = end;
    }

    if (cursor < text.length) {
      children.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: style, children: children),
      textDirection: TextDirection.rtl,
      textAlign: textAlign,
    );
  }
}
