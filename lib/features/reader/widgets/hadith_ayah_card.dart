import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';

/// Expandable card displayed under an ayah ONLY when one or more hadiths
/// from installed `hadith` packs are linked to that ayah.
class HadithAyahCard extends StatefulWidget {
  const HadithAyahCard({
    super.key,
    required this.hadiths,
  });

  final List<HadithRecord> hadiths;

  @override
  State<HadithAyahCard> createState() => _HadithAyahCardState();
}

class _HadithAyahCardState extends State<HadithAyahCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.hadiths.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceAlt.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.format_quote_rounded,
                    size: 18,
                    color: colors.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${l10n.hadithRelatedTitle} (${widget.hadiths.length})',
                      style: typography.uiLabel.copyWith(
                        color: colors.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: AppMotion.effective(context, AppMotion.base),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (var i = 0; i < widget.hadiths.length; i++) ...<Widget>[
                    if (i > 0) ...<Widget>[
                      const SizedBox(height: 10),
                      Divider(color: colors.border, height: 1),
                      const SizedBox(height: 10),
                    ],
                    _SingleHadithView(hadith: widget.hadiths[i]),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SingleHadithView extends StatelessWidget {
  const _SingleHadithView({required this.hadith});

  final HadithRecord hadith;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            if (hadith.collectionTitle != null)
              TagPill(label: hadith.collectionTitle!),
            if (hadith.bookNo != null)
              TagPill(label: '${l10n.hadithBookLabel} ${hadith.bookNo}'),
            if (hadith.hadithNo != null)
              TagPill(label: '${l10n.hadithNumberLabel} ${hadith.hadithNo}'),
            if (hadith.grade != null)
              TagPill(label: '${l10n.hadithGradeLabel}: ${hadith.grade}'),
          ],
        ),
        if (hadith.textAr != null && hadith.textAr!.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            hadith.textAr!,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: typography.arabicQuran.copyWith(fontSize: 19, height: 1.75),
          ),
        ],
        const SizedBox(height: 6),
        Text(hadith.text, style: typography.translation),
        if (hadith.source != null && hadith.source!.isNotEmpty) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            '${l10n.referenceSourceLabel}: ${hadith.source!}',
            style: typography.uiLabel.copyWith(
              fontSize: 11,
              color: colors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}
