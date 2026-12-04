import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../study/highlight_palette.dart';
import '../arabic_display_formatter.dart';
import '../ayah_action_handlers.dart';
import '../reader_state.dart';
import 'hadith_ayah_card.dart';
import 'rich_markup_text.dart';
import 'tafsir_accordion_card.dart';
import 'tajweed_text.dart';

typedef AyahFootnoteCallback = void Function(
  String packId,
  int sura,
  int ayah,
  String footnoteId,
);

typedef OpenFullTafsirCallback = void Function(
  InstalledPack pack,
  TafsirBlock block,
  int originSura,
  int originAyah,
);

/// Lazy-loaded (`SliverList.builder`) verse-by-verse reader for the active sura,
/// rendering parallel translations and range-matched tafsir accordion cards.
class VerseStreamView extends StatefulWidget {
  const VerseStreamView({
    super.key,
    required this.state,
    required this.onSelectAyah,
    required this.onNextSura,
    required this.onPreviousSura,
    required this.onOpenSuraInfo,
    required this.onTapFootnote,
    required this.onTapCrossRef,
    this.onTapReferenceTerm,
    required this.onOpenFullTafsir,
    this.onTapWord,
    this.highlightColorsByAyah = const <String, String>{},
  });

  final ReaderState state;
  final ValueChanged<AyahRecord> onSelectAyah;
  final VoidCallback onNextSura;
  final VoidCallback onPreviousSura;
  final ValueChanged<SuraInfo> onOpenSuraInfo;
  final AyahFootnoteCallback onTapFootnote;
  final CrossRefTapCallback onTapCrossRef;
  final ReferenceTermTapCallback? onTapReferenceTerm;
  final OpenFullTafsirCallback onOpenFullTafsir;
  final ValueChanged<WordRecord>? onTapWord;
  final Map<String, String> highlightColorsByAyah;

  @override
  State<VerseStreamView> createState() => _VerseStreamViewState();
}

class _VerseStreamViewState extends State<VerseStreamView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrentAyah());
  }

  @override
  void didUpdateWidget(covariant VerseStreamView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.scrollRequestId != widget.state.scrollRequestId ||
        oldWidget.state.currentSura != widget.state.currentSura) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToCurrentAyah(),
      );
    }
  }

  void _scrollToCurrentAyah() {
    if (!mounted || !_scrollController.hasClients) return;
    final ayahs = widget.state.currentSuraAyahs;
    final idx = ayahs.indexWhere(
      (AyahRecord a) => a.ayah == widget.state.currentAyah,
    );
    if (idx <= 0) {
      _scrollController.jumpTo(0);
      return;
    }
    final estimatedItemHeight = 120.0 +
        (widget.state.selectedTranslationIds.length * 52.0) +
        (widget.state.selectedTafsirIds.length * 56.0);
    final rawOffset = idx * estimatedItemHeight;
    final maxExtent = _scrollController.position.maxScrollExtent;
    _scrollController.jumpTo(rawOffset.clamp(0.0, maxExtent));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = widget.state;
    final sura = state.currentSuraInfo;
    final langCode = Localizations.localeOf(context).languageCode;

    final selectedTranslations = state.orderedSelectedTranslations;
    final selectedTafsirs = state.orderedSelectedTafsirs;

    final suraIndex = state.suras.indexWhere(
      (SuraInfo s) => s.sura == state.currentSura,
    );
    final hasPrev = suraIndex > 0;
    final hasNext = suraIndex >= 0 && suraIndex + 1 < state.suras.length;

    return CustomScrollView(
      controller: _scrollController,
      slivers: <Widget>[
        if (sura != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _SuraHeaderCard(
                sura: sura,
                langCode: langCode,
                bismillahText: sura.bismillahPre ? state.bismillahText : null,
                fontFamily: state.display.fontFamily.fontFamilyName,
                onTapInfo: () => widget.onOpenSuraInfo(sura),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          sliver: SliverList.builder(
            itemCount: state.currentSuraAyahs.length,
            itemBuilder: (BuildContext context, int index) {
              final ayah = state.currentSuraAyahs[index];
              final isSelected = state.selectedAyah ==
                  AyahRef(sura: ayah.sura, ayah: ayah.ayah);
              final isBookmarked = state.isBookmarked(ayah.sura, ayah.ayah);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _AyahStreamCard(
                  ayah: ayah,
                  state: state,
                  selectedTranslations: selectedTranslations,
                  selectedTafsirs: selectedTafsirs,
                  isSelected: isSelected,
                  isBookmarked: isBookmarked,
                  onTap: () => widget.onSelectAyah(ayah),
                  onTapFootnote: widget.onTapFootnote,
                  onTapCrossRef: widget.onTapCrossRef,
                  onTapReferenceTerm: widget.onTapReferenceTerm,
                  onOpenFullTafsir: widget.onOpenFullTafsir,
                  onTapWord: widget.onTapWord,
                  highlightColorKey:
                      widget.highlightColorsByAyah['${ayah.sura}:${ayah.ayah}'],
                ),
              );
            },
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: hasPrev ? widget.onPreviousSura : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.text,
                      side: BorderSide(color: colors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.pillRadius,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.chevron_left_rounded, size: 20),
                    label: Text(
                      l10n.readerPreviousSura,
                      style: typography.uiLabel.copyWith(color: colors.text),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: hasNext ? widget.onNextSura : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.text,
                      side: BorderSide(color: colors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.pillRadius,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.chevron_right_rounded, size: 20),
                    label: Text(
                      l10n.readerNextSura,
                      style: typography.uiLabel.copyWith(color: colors.text),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SuraHeaderCard extends StatelessWidget {
  const _SuraHeaderCard({
    required this.sura,
    required this.langCode,
    required this.fontFamily,
    required this.onTapInfo,
    this.bismillahText,
  });

  final SuraInfo sura;
  final String langCode;
  final String fontFamily;
  final VoidCallback onTapInfo;
  final String? bismillahText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final placeLabel = sura.revelationPlace.toLowerCase() == 'medinan'
        ? l10n.readerMedinan
        : l10n.readerMeccan;

    return AppCard(
      useAltSurface: true,
      onTap: onTapInfo,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        children: <Widget>[
          Text(
            sura.nameAr,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: typography.arabicAlt.copyWith(
              fontFamily: fontFamily,
              fontSize: 24,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${sura.sura}. ${sura.localizedName(langCode)}',
            style: typography.titleSerif,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                '$placeLabel · ${sura.ayahCount} ${l10n.readerAyahUnit} · #${sura.revelationOrder}',
                style: typography.uiLabel.copyWith(color: colors.textMuted),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: colors.accent,
              ),
            ],
          ),
          if (bismillahText != null && bismillahText!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 12),
            Text(
              bismillahText!,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: typography.arabicAlt.copyWith(
                fontFamily: fontFamily,
                fontSize: 21,
                height: 1.7,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AyahStreamCard extends StatelessWidget {
  const _AyahStreamCard({
    required this.ayah,
    required this.state,
    required this.selectedTranslations,
    required this.selectedTafsirs,
    required this.isSelected,
    required this.isBookmarked,
    required this.onTap,
    required this.onTapFootnote,
    required this.onTapCrossRef,
    this.onTapReferenceTerm,
    required this.onOpenFullTafsir,
    this.onTapWord,
    this.highlightColorKey,
  });

  final AyahRecord ayah;
  final ReaderState state;
  final List<InstalledPack> selectedTranslations;
  final List<InstalledPack> selectedTafsirs;
  final bool isSelected;
  final bool isBookmarked;
  final VoidCallback onTap;
  final AyahFootnoteCallback onTapFootnote;
  final CrossRefTapCallback onTapCrossRef;
  final ReferenceTermTapCallback? onTapReferenceTerm;
  final OpenFullTafsirCallback onOpenFullTafsir;
  final ValueChanged<WordRecord>? onTapWord;
  final String? highlightColorKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final display = state.display;
    final radius = BorderRadius.circular(AppTheme.cardRadius);

    final arabicText = ArabicDisplayFormatter.formatAyahText(
      ayah: ayah,
      script: display.script,
      showHarakat: display.showHarakat,
      showPauseMarks: display.showPauseMarks,
    );

    final hasSajda = ayah.sajda != null && ayah.sajda!.isNotEmpty;

    return RepaintBoundary(
      child: Material(
        color: highlightColorKey != null
            ? HighlightPalette.backgroundFor(
                highlightColorKey!,
                brightness: Theme.of(context).brightness,
              )
            : (isSelected ? colors.surfaceAlt : colors.surface),
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: isSelected ? colors.accent : colors.border,
                width: 1,
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceAlt,
                        borderRadius: BorderRadius.circular(
                          AppTheme.pillRadius,
                        ),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        '${ayah.sura}:${ayah.ayah}',
                        style: typography.tagMono.copyWith(color: colors.text),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${l10n.readerPageShort} ${ayah.page} · ${l10n.readerJuzShort} ${ayah.juz}',
                      style: typography.uiLabel,
                    ),
                    const Spacer(),
                    if (hasSajda)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(
                            AppTheme.pillRadius,
                          ),
                        ),
                        child: Text(
                          l10n.readerSajdaBadge,
                          style: typography.uiLabel.copyWith(
                            color: colors.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (isBookmarked)
                      Icon(
                        Icons.bookmark_rounded,
                        size: 18,
                        color: colors.accent,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (state.hasTajweedPack &&
                    display.showTajweed &&
                    display.script == ArabicScriptOption.uthmani &&
                    display.showHarakat &&
                    display.showPauseMarks)
                  TajweedText(
                    text: arabicText,
                    spans: state.currentSuraTajweed[ayah.ayah] ??
                        const <TajweedSpan>[],
                    style: typography.arabicQuran.copyWith(
                      fontFamily: display.fontFamily.fontFamilyName,
                      fontSize: display.arabicFontSize,
                      height: 1.95,
                    ),
                  )
                else
                  Text(
                    arabicText,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: typography.arabicQuran.copyWith(
                      fontFamily: display.fontFamily.fontFamilyName,
                      fontSize: display.arabicFontSize,
                      height: 1.95,
                    ),
                  ),
                if (state.hasWordsPack &&
                    display.showTransliteration &&
                    (state.currentSuraWords[ayah.ayah]?.any(
                          (WordRecord w) => w.transliteration != null,
                        ) ??
                        false))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      state.currentSuraWords[ayah.ayah]!
                          .where((WordRecord w) => w.transliteration != null)
                          .map((WordRecord w) => w.transliteration!)
                          .join(' '),
                      style: typography.uiBody.copyWith(
                        fontStyle: FontStyle.italic,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                if (state.hasWordsPack &&
                    display.showWordByWord &&
                    (state.currentSuraWords[ayah.ayah]?.isNotEmpty ?? false))
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          for (final word in state.currentSuraWords[ayah.ayah]!)
                            _WordInterlinearChip(
                              word: word,
                              fontFamily: display.fontFamily.fontFamilyName,
                              showTransliteration: display.showTransliteration,
                              colors: colors,
                              typography: typography,
                              onTap: onTapWord != null
                                  ? () => onTapWord!(word)
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                for (final pack in selectedTranslations)
                  if (state.currentSuraTranslations[pack.packId]?[ayah.ayah] !=
                      null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              _translationHeader(pack),
                              style: typography.uiLabel.copyWith(
                                color: colors.accent,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          RichMarkupText(
                            text: state.currentSuraTranslations[pack.packId]![
                                    ayah.ayah]!
                                .text,
                            style: typography.translation.copyWith(
                              fontSize: display.translationFontSize,
                            ),
                            onTapFootnote: (String fnId) => onTapFootnote(
                              pack.packId,
                              ayah.sura,
                              ayah.ayah,
                              fnId,
                            ),
                            onTapCrossRef: onTapCrossRef,
                            referenceTerms: state.referenceTerms,
                            onTapReferenceTerm: onTapReferenceTerm,
                          ),
                        ],
                      ),
                    ),
                for (final pack in selectedTafsirs)
                  for (final block
                      in state.tafsirBlocksForAyah(pack.packId, ayah.ayah))
                    TafsirAccordionCard(
                      pack: pack,
                      block: block,
                      onOpenFullReader: () => onOpenFullTafsir(
                        pack,
                        block,
                        ayah.sura,
                        ayah.ayah,
                      ),
                      onTapFootnote: (String fnId) => onTapFootnote(
                        pack.packId,
                        ayah.sura,
                        ayah.ayah,
                        fnId,
                      ),
                      onTapCrossRef: onTapCrossRef,
                      referenceTerms: state.referenceTerms,
                      onTapReferenceTerm: onTapReferenceTerm,
                    ),
                if (state.hadithsForAyah(ayah.ayah).isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  HadithAyahCard(
                    hadiths: state.hadithsForAyah(ayah.ayah),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _translationHeader(InstalledPack pack) {
    final parts = <String>[
      pack.title,
      if (pack.author != null && pack.author!.isNotEmpty) pack.author!,
      'v${pack.version}',
    ];
    return parts.join(' · ');
  }
}

class _WordInterlinearChip extends StatelessWidget {
  const _WordInterlinearChip({
    required this.word,
    required this.fontFamily,
    required this.showTransliteration,
    required this.colors,
    required this.typography,
    this.onTap,
  });

  final WordRecord word;
  final String fontFamily;
  final bool showTransliteration;
  final AppColors colors;
  final AppTypography typography;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Material(
      color: colors.surfaceAlt,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                word.textAr,
                textDirection: TextDirection.rtl,
                style: typography.arabicAlt.copyWith(
                  fontFamily: fontFamily,
                  fontSize: 18,
                  height: 1.4,
                ),
              ),
              if (showTransliteration && word.transliteration != null)
                Text(
                  word.transliteration!,
                  textDirection: TextDirection.ltr,
                  style: typography.uiLabel.copyWith(
                    fontSize: 10.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              if (word.gloss.trim().isNotEmpty)
                Text(
                  word.gloss.trim(),
                  textDirection: TextDirection.ltr,
                  style: typography.uiLabel.copyWith(
                    fontSize: 11.5,
                    color: colors.text,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
