import 'package:flutter/foundation.dart';

import '../../data/packs/pack_models.dart';

/// A plain or matched reference-term segment within a text span.
@immutable
class ReferenceTextSegment {
  const ReferenceTextSegment({
    required this.text,
    this.target,
  });

  final String text;
  final ReferenceTermTarget? target;

  bool get isMatch => target != null;
}

/// Finds occurrences of installed reference titles (concepts, persons, etc.)
/// inside translation or tafsir text without mutating the original text.
abstract final class ReferenceTermMatcher {
  static final RegExp _wordChar = RegExp(
    r'[A-Za-z0-9\u00C0-\u024F\u0600-\u06FF]',
  );

  /// Splits [text] into plain and matched segments for [targets].
  /// Returns a single plain segment immediately if [targets] is empty.
  static List<ReferenceTextSegment> splitSegments({
    required String text,
    required List<ReferenceTermTarget> targets,
  }) {
    if (text.isEmpty || targets.isEmpty) {
      return <ReferenceTextSegment>[ReferenceTextSegment(text: text)];
    }

    final candidates = targets
        .where((ReferenceTermTarget t) => t.title.trim().length >= 3)
        .toList(growable: false);
    if (candidates.isEmpty) {
      return <ReferenceTextSegment>[ReferenceTextSegment(text: text)];
    }

    final lowerText = text.toLowerCase();
    final matches = <({int start, int end, ReferenceTermTarget target})>[];

    for (final target in candidates) {
      final needle = target.title.trim().toLowerCase();
      if (needle.isEmpty) continue;
      var searchFrom = 0;
      while (searchFrom < lowerText.length) {
        final idx = lowerText.indexOf(needle, searchFrom);
        if (idx < 0) break;
        final end = idx + needle.length;
        if (_isWordBoundary(text, idx, end)) {
          matches.add((start: idx, end: end, target: target));
        }
        searchFrom = end;
      }
    }

    if (matches.isEmpty) {
      return <ReferenceTextSegment>[ReferenceTextSegment(text: text)];
    }

    matches.sort((
      ({int start, int end, ReferenceTermTarget target}) a,
      ({int start, int end, ReferenceTermTarget target}) b,
    ) {
      final byStart = a.start.compareTo(b.start);
      if (byStart != 0) return byStart;
      return (b.end - b.start).compareTo(a.end - a.start);
    });

    final accepted = <({int start, int end, ReferenceTermTarget target})>[];
    var lastEnd = 0;
    for (final m in matches) {
      if (m.start >= lastEnd) {
        accepted.add(m);
        lastEnd = m.end;
      }
    }

    final segments = <ReferenceTextSegment>[];
    var cursor = 0;
    for (final m in accepted) {
      if (m.start > cursor) {
        segments.add(
          ReferenceTextSegment(text: text.substring(cursor, m.start)),
        );
      }
      segments.add(
        ReferenceTextSegment(
          text: text.substring(m.start, m.end),
          target: m.target,
        ),
      );
      cursor = m.end;
    }
    if (cursor < text.length) {
      segments.add(ReferenceTextSegment(text: text.substring(cursor)));
    }
    return segments;
  }

  static bool _isWordBoundary(String text, int start, int end) {
    final prevOk = start == 0 || !_wordChar.hasMatch(text[start - 1]);
    final nextOk = end >= text.length || !_wordChar.hasMatch(text[end]);
    return prevOk && nextOk;
  }
}
