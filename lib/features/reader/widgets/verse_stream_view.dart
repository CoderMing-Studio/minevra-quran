import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../arabic_display_formatter.dart';
import '../ayah_action_handlers.dart';
import '../reader_state.dart';

/// Lazy-loaded (`SliverList.builder`) verse-by-verse reader for the active sura.
class VerseStreamView extends StatefulWidget {
  const VerseStreamView({
    super.key,
    required this.state,
    required this.onSelectAyah,
    required this.onNextSura,
    required this.onPreviousSura,
  });

  final ReaderState state;
  final ValueChanged<AyahRecord> onSelectAyah;
  final VoidCallback onNextSura;
  final VoidCallback onPreviousSura;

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
    // Lightweight estimated offset keeps long suras (e.g. 286 ayahs) smooth
    // without forcing layout of every preceding sliver item.
    final estimatedItemHeight =
        120.0 + (widget.state.selectedTranslationIds.length * 46.0);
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

    final selectedTranslationPacks = state.installedTranslations
        .where(
          (InstalledPack p) => state.selectedTranslationIds.contains(p.packId),
        )
        .toList(growable: false);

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
                  display: state.display,
                  selectedTranslations: selectedTranslationPacks,
                  translationsByPack: state.currentSuraTranslations,
                  isSelected: isSelected,
                  isBookmarked: isBookmarked,
                  onTap: () => widget.onSelectAyah(ayah),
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
    this.bismillahText,
  });

  final SuraInfo sura;
  final String langCode;
  final String fontFamily;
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
          Text(
            '$placeLabel · ${sura.ayahCount} ${l10n.readerAyahUnit}',
            style: typography.uiLabel.copyWith(color: colors.textMuted),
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
    required this.display,
    required this.selectedTranslations,
    required this.translationsByPack,
    required this.isSelected,
    required this.isBookmarked,
    required this.onTap,
  });

  final AyahRecord ayah;
  final ReaderDisplaySettings display;
  final List<InstalledPack> selectedTranslations;
  final Map<String, Map<int, TranslationVerse>> translationsByPack;
  final bool isSelected;
  final bool isBookmarked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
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
        color: isSelected ? colors.surfaceAlt : colors.surface,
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
                for (final pack in selectedTranslations)
                  if (translationsByPack[pack.packId]?[ayah.ayah] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (selectedTranslations.length > 1)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text(
                                pack.title,
                                style: typography.uiLabel.copyWith(
                                  color: colors.accent,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          Text(
                            translationsByPack[pack.packId]![ayah.ayah]!.text,
                            style: typography.translation.copyWith(
                              fontSize: display.translationFontSize,
                            ),
                          ),
                        ],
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
