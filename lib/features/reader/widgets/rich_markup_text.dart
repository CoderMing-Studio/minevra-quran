import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../inline_markup_parser.dart';

typedef FootnoteTapCallback = void Function(String footnoteId);
typedef CrossRefTapCallback = void Function(
  int sura,
  int startAyah,
  int endAyah,
);

/// Renders translation or tafsir text with clickable `{{fn:ID}}` footnote pills
/// and `[[s:a]]` cross-reference pills.
class RichMarkupText extends StatelessWidget {
  const RichMarkupText({
    super.key,
    required this.text,
    required this.style,
    this.onTapFootnote,
    this.onTapCrossRef,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle style;
  final FootnoteTapCallback? onTapFootnote;
  final CrossRefTapCallback? onTapCrossRef;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final tokens = InlineMarkupParser.parse(text);
    if (tokens.length == 1 && tokens.first is PlainTextToken) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final colors = context.colors;
    final typography = context.typography;

    return Text.rich(
      TextSpan(
        style: style,
        children: <InlineSpan>[
          for (final token in tokens)
            switch (token) {
              PlainTextToken(:final text) => TextSpan(text: text),
              FootnoteToken(:final footnoteId) => WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: _InlinePill(
                    label: footnoteId,
                    icon: Icons.info_outline_rounded,
                    colors: colors,
                    typography: typography,
                    onTap: onTapFootnote != null
                        ? () => onTapFootnote!(footnoteId)
                        : null,
                  ),
                ),
              CrossRefToken(
                :final sura,
                :final startAyah,
                :final endAyah,
                :final rawLabel,
              ) =>
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: _InlinePill(
                    label: rawLabel,
                    icon: Icons.menu_book_outlined,
                    colors: colors,
                    typography: typography,
                    onTap: onTapCrossRef != null
                        ? () => onTapCrossRef!(sura, startAyah, endAyah)
                        : null,
                  ),
                ),
            },
        ],
      ),
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
    );
  }
}

class _InlinePill extends StatelessWidget {
  const _InlinePill({
    required this.label,
    required this.icon,
    required this.colors,
    required this.typography,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final AppColors colors;
  final AppTypography typography;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: colors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.pillRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.pillRadius),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 12, color: colors.accent),
                const SizedBox(width: 3),
                Text(
                  label,
                  style: typography.tagMono.copyWith(
                    color: colors.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
