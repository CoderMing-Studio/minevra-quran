import 'package:flutter/foundation.dart';

/// Base token for parsed inline markup in translations and tafsirs.
@immutable
sealed class InlineMarkupToken {
  const InlineMarkupToken();
}

/// Plain text segment (never mutated).
@immutable
class PlainTextToken extends InlineMarkupToken {
  const PlainTextToken(this.text);

  final String text;
}

/// Footnote marker `{{fn:ID}}`.
@immutable
class FootnoteToken extends InlineMarkupToken {
  const FootnoteToken(this.footnoteId);

  final String footnoteId;
}

/// Cross-reference marker `[[sura:ayah]]` or `[[sura:start-end]]`.
@immutable
class CrossRefToken extends InlineMarkupToken {
  const CrossRefToken({
    required this.sura,
    required this.startAyah,
    required this.endAyah,
    required this.rawLabel,
  });

  final int sura;
  final int startAyah;
  final int endAyah;
  final String rawLabel;
}

/// Parses `{{fn:ID}}` and `[[sura:ayah]]` / `[[sura:start-end]]` markers
/// defined in `docs/PACK_SPEC.md` without altering the underlying text.
abstract final class InlineMarkupParser {
  static final RegExp _tokenRegex = RegExp(
    r'\{\{fn:([^}]+)\}\}|\[\[(\d+):(\d+)(?:-(\d+))?\]\]',
  );

  static List<InlineMarkupToken> parse(String input) {
    if (input.isEmpty) return const <InlineMarkupToken>[];
    final tokens = <InlineMarkupToken>[];
    var cursor = 0;

    for (final match in _tokenRegex.allMatches(input)) {
      if (match.start > cursor) {
        tokens.add(PlainTextToken(input.substring(cursor, match.start)));
      }

      final fnId = match.group(1);
      if (fnId != null) {
        tokens.add(FootnoteToken(fnId.trim()));
      } else {
        final sura = int.parse(match.group(2)!);
        final start = int.parse(match.group(3)!);
        final endRaw = match.group(4);
        final end = endRaw != null ? int.parse(endRaw) : start;
        final label = end != start ? '$sura:$start-$end' : '$sura:$start';
        tokens.add(
          CrossRefToken(
            sura: sura,
            startAyah: start,
            endAyah: end >= start ? end : start,
            rawLabel: label,
          ),
        );
      }
      cursor = match.end;
    }

    if (cursor < input.length) {
      tokens.add(PlainTextToken(input.substring(cursor)));
    }
    return tokens;
  }
}
