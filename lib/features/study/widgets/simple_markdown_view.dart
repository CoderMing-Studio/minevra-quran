import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Lightweight offline Markdown preview renderer supporting headings, bold,
/// italic, inline code, bullet lists, and blockquotes without extra packages.
class SimpleMarkdownView extends StatelessWidget {
  const SimpleMarkdownView({
    super.key,
    required this.markdown,
  });

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final lines = markdown.split('\n');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final rawLine in lines)
          _buildLine(rawLine, colors, typography),
      ],
    );
  }

  Widget _buildLine(
    String rawLine,
    AppColors colors,
    AppTypography typography,
  ) {
    final line = rawLine.trimRight();
    if (line.trim().isEmpty) {
      return const SizedBox(height: 8);
    }

    if (line.startsWith('### ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Text(
          line.substring(4),
          style: typography.titleSerif.copyWith(fontSize: 16.5),
        ),
      );
    }
    if (line.startsWith('## ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 4),
        child: Text(
          line.substring(3),
          style: typography.titleSerif.copyWith(fontSize: 18.5),
        ),
      );
    }
    if (line.startsWith('# ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(
          line.substring(2),
          style: typography.displaySerif.copyWith(fontSize: 21),
        ),
      );
    }

    if (line.startsWith('> ')) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: colors.surfaceAlt,
          border: Border(
            left: BorderSide(color: colors.accent, width: 3),
          ),
        ),
        child: Text.rich(
          TextSpan(
            style: typography.translation.copyWith(
              fontStyle: FontStyle.italic,
              color: colors.textMuted,
            ),
            children: _parseInline(line.substring(2), colors, typography),
          ),
        ),
      );
    }

    if (line.startsWith('- ') || line.startsWith('* ')) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 7, right: 8),
              child: Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: colors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: typography.uiBody,
                  children: _parseInline(line.substring(2), colors, typography),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          style: typography.uiBody,
          children: _parseInline(line, colors, typography),
        ),
      ),
    );
  }

  List<TextSpan> _parseInline(
    String input,
    AppColors colors,
    AppTypography typography,
  ) {
    final regex = RegExp(r'(\*\*[^*]+\*\*|\*[^*]+\*|`[^`]+`)');
    final spans = <TextSpan>[];
    var cursor = 0;

    for (final m in regex.allMatches(input)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: input.substring(cursor, m.start)));
      }
      final token = m.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: typography.tagMono.copyWith(
              backgroundColor: colors.surfaceAlt,
              color: colors.accent,
            ),
          ),
        );
      }
      cursor = m.end;
    }

    if (cursor < input.length) {
      spans.add(TextSpan(text: input.substring(cursor)));
    }
    return spans;
  }
}
