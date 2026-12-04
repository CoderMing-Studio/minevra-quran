import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../reference/reference_term_matcher.dart';
import '../inline_markup_parser.dart';

typedef FootnoteTapCallback = void Function(String footnoteId);
typedef CrossRefTapCallback = void Function(
  int sura,
  int startAyah,
  int endAyah,
);
typedef ReferenceTermTapCallback = void Function(ReferenceTermTarget target);

/// Renders translation or tafsir text with clickable `{{fn:ID}}` footnote pills,
/// `[[s:a]]` cross-reference pills, and optional inline reference term links
/// (only active when a `reference` pack is installed).
class RichMarkupText extends StatelessWidget {
  const RichMarkupText({
    super.key,
    required this.text,
    required this.style,
    this.onTapFootnote,
    this.onTapCrossRef,
    this.referenceTerms = const <ReferenceTermTarget>[],
    this.onTapReferenceTerm,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle style;
  final FootnoteTapCallback? onTapFootnote;
  final CrossRefTapCallback? onTapCrossRef;
  final List<ReferenceTermTarget> referenceTerms;
  final ReferenceTermTapCallback? onTapReferenceTerm;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final tokens = InlineMarkupParser.parse(text);
    final hasRefTerms =
        referenceTerms.isNotEmpty && onTapReferenceTerm != null;

    if (!hasRefTerms &&
        tokens.length == 1 &&
        tokens.first is PlainTextToken) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final colors = context.colors;
    final typography = context.typography;
    final spans = <InlineSpan>[];

    for (final token in tokens) {
      switch (token) {
        case PlainTextToken(:final text):
          if (!hasRefTerms) {
            spans.add(TextSpan(text: text));
          } else {
            final segments = ReferenceTermMatcher.splitSegments(
              text: text,
              targets: referenceTerms,
            );
            for (final seg in segments) {
              if (!seg.isMatch) {
                spans.add(TextSpan(text: seg.text));
              } else {
                final target = seg.target!;
                spans.add(
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: InkWell(
                      onTap: () => onTapReferenceTerm!(target),
                      borderRadius: BorderRadius.circular(4),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: colors.accent.withValues(alpha: 0.7),
                              width: 1.2,
                            ),
                          ),
                        ),
                        child: Text(
                          seg.text,
                          style: style.copyWith(color: colors.accent),
                        ),
                      ),
                    ),
                  ),
                );
              }
            }
          }
        case FootnoteToken(:final footnoteId):
          spans.add(
            WidgetSpan(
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
          );
        case CrossRefToken(
            :final sura,
            :final startAyah,
            :final endAyah,
            :final rawLabel,
          ):
          spans.add(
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
          );
      }
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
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
