import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import 'rich_markup_text.dart';

/// Accordion card for a single range-matched tafsir block under an ayah.
class TafsirAccordionCard extends StatefulWidget {
  const TafsirAccordionCard({
    super.key,
    required this.pack,
    required this.block,
    required this.onOpenFullReader,
    this.onTapFootnote,
    this.onTapCrossRef,
    this.referenceTerms = const <ReferenceTermTarget>[],
    this.onTapReferenceTerm,
  });

  final InstalledPack pack;
  final TafsirBlock block;
  final VoidCallback onOpenFullReader;
  final FootnoteTapCallback? onTapFootnote;
  final CrossRefTapCallback? onTapCrossRef;
  final List<ReferenceTermTarget> referenceTerms;
  final ReferenceTermTapCallback? onTapReferenceTerm;

  @override
  State<TafsirAccordionCard> createState() => _TafsirAccordionCardState();
}

class _TafsirAccordionCardState extends State<TafsirAccordionCard> {
  bool _expanded = false;

  String _rangeLabel(AppLocalizations l10n) {
    final b = widget.block;
    if (b.startAyah == b.endAyah) {
      return '${b.sura}:${b.startAyah}';
    }
    return '${b.sura}:${b.startAyah}–${b.endAyah} ${l10n.tafsirRangeSuffix}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final radius = BorderRadius.circular(AppTheme.cardRadius - 6);

    final metaParts = <String>[
      if (widget.pack.author != null && widget.pack.author!.isNotEmpty)
        widget.pack.author!,
      'v${widget.pack.version}',
    ];

    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: radius,
        border: Border.all(color: colors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.auto_stories_outlined,
                    size: 16,
                    color: colors.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.pack.title,
                          style: typography.uiLabel.copyWith(
                            color: colors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_rangeLabel(l10n)} · ${metaParts.join(' · ')}',
                          style: typography.uiLabel.copyWith(fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.tafsirOpenFull,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.open_in_full_rounded,
                      size: 16,
                      color: colors.textMuted,
                    ),
                    onPressed: widget.onOpenFullReader,
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: AppMotion.effective(context, AppMotion.fast),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Divider(color: colors.border, height: 1),
                  const SizedBox(height: 10),
                  RichMarkupText(
                    text: widget.block.text,
                    style: typography.tafsir,
                    maxLines: 8,
                    overflow: TextOverflow.ellipsis,
                    onTapFootnote: widget.onTapFootnote,
                    onTapCrossRef: widget.onTapCrossRef,
                    referenceTerms: widget.referenceTerms,
                    onTapReferenceTerm: widget.onTapReferenceTerm,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: widget.onOpenFullReader,
                      icon: Icon(
                        Icons.chrome_reader_mode_outlined,
                        size: 16,
                        color: colors.accent,
                      ),
                      label: Text(
                        l10n.tafsirReadFull,
                        style: typography.uiLabel.copyWith(
                          color: colors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen lazy-scrolling tafsir reader for voluminous blocks with
/// one-tap return to the originating ayah.
class TafsirFullReaderScreen extends StatelessWidget {
  const TafsirFullReaderScreen({
    super.key,
    required this.pack,
    required this.block,
    required this.originSura,
    required this.originAyah,
    this.onReturnToAyah,
    this.onTapFootnote,
    this.onTapCrossRef,
    this.referenceTerms = const <ReferenceTermTarget>[],
    this.onTapReferenceTerm,
    this.onAddNote,
  });

  final InstalledPack pack;
  final TafsirBlock block;
  final int originSura;
  final int originAyah;
  final VoidCallback? onReturnToAyah;
  final FootnoteTapCallback? onTapFootnote;
  final CrossRefTapCallback? onTapCrossRef;
  final List<ReferenceTermTarget> referenceTerms;
  final ReferenceTermTapCallback? onTapReferenceTerm;
  final VoidCallback? onAddNote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    final paragraphs = block.text
        .split(RegExp(r'\n\s*\n'))
        .map((String p) => p.trim())
        .where((String p) => p.isNotEmpty)
        .toList(growable: false);
    final effectiveParagraphs =
        paragraphs.isEmpty ? <String>[block.text] : paragraphs;

    final rangeText = block.startAyah == block.endAyah
        ? '${block.sura}:${block.startAyah}'
        : '${block.sura}:${block.startAyah}–${block.endAyah} ${l10n.tafsirRangeSuffix}';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          pack.title,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          if (onAddNote != null)
            IconButton(
              tooltip: l10n.actionNote,
              icon: const Icon(Icons.edit_note_rounded),
              onPressed: onAddNote,
            ),
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              onReturnToAyah?.call();
            },
            icon: Icon(
              Icons.keyboard_return_rounded,
              size: 18,
              color: colors.accent,
            ),
            label: Text(
              '${l10n.tafsirBackToAyah} $originSura:$originAyah',
              style: typography.uiLabel.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
        itemCount: effectiveParagraphs.length + 1,
        itemBuilder: (BuildContext context, int index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius - 4),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      rangeText,
                      style: typography.titleSerif.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${pack.author ?? ''} · v${pack.version} · ${pack.license}',
                      style: typography.uiLabel,
                    ),
                  ],
                ),
              ),
            );
          }

          final paragraph = effectiveParagraphs[index - 1];
          return RepaintBoundary(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: RichMarkupText(
                text: paragraph,
                style: typography.tafsir.copyWith(fontSize: 16.5, height: 1.8),
                onTapFootnote: onTapFootnote,
                onTapCrossRef: onTapCrossRef,
                referenceTerms: referenceTerms,
                onTapReferenceTerm: onTapReferenceTerm,
              ),
            ),
          );
        },
      ),
    );
  }
}
