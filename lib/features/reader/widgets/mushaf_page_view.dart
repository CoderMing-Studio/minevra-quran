import 'package:flutter/gestures.dart';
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

/// Page-by-page RTL Mushaf mode driven by `ayahs.page`.
///
/// Note: Pixel-exact 15-line Madinah Mushaf glyph pagination is intentionally
/// out of scope for this release; verses flow cleanly per `ayahs.page`.
class MushafPageView extends StatefulWidget {
  const MushafPageView({
    super.key,
    required this.state,
    required this.loadPageAyahs,
    required this.onPageChanged,
    required this.onSelectAyah,
  });

  final ReaderState state;
  final List<AyahRecord> Function(int page) loadPageAyahs;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<AyahRecord> onSelectAyah;

  @override
  State<MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<MushafPageView> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: widget.state.currentPageIndex,
    );
  }

  @override
  void didUpdateWidget(covariant MushafPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targetIdx = widget.state.currentPageIndex;
    if (_pageController.hasClients) {
      final currentPage = _pageController.page?.round();
      if (currentPage != targetIdx &&
          oldWidget.state.scrollRequestId != widget.state.scrollRequestId) {
        _pageController.jumpToPage(targetIdx);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = widget.state.availablePages;
    if (pages.isEmpty) {
      return const SizedBox.shrink();
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: PageView.builder(
        controller: _pageController,
        itemCount: pages.length,
        onPageChanged: (int index) {
          if (index >= 0 && index < pages.length) {
            widget.onPageChanged(pages[index]);
          }
        },
        itemBuilder: (BuildContext context, int index) {
          final pageNumber = pages[index];
          final ayahs = widget.loadPageAyahs(pageNumber);
          return _MushafSinglePage(
            pageNumber: pageNumber,
            ayahs: ayahs,
            state: widget.state,
            onSelectAyah: widget.onSelectAyah,
          );
        },
      ),
    );
  }
}

class _MushafSinglePage extends StatefulWidget {
  const _MushafSinglePage({
    required this.pageNumber,
    required this.ayahs,
    required this.state,
    required this.onSelectAyah,
  });

  final int pageNumber;
  final List<AyahRecord> ayahs;
  final ReaderState state;
  final ValueChanged<AyahRecord> onSelectAyah;

  @override
  State<_MushafSinglePage> createState() => _MushafSinglePageState();
}

class _MushafSinglePageState extends State<_MushafSinglePage> {
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final ayahs = widget.ayahs;
    final firstJuz = ayahs.isNotEmpty ? ayahs.first.juz : widget.state.currentJuz;

    // Group contiguous ayahs by sura so sura headers render inline on page.
    final groups = <_SuraPageGroup>[];
    for (final ayah in ayahs) {
      if (groups.isEmpty || groups.last.sura != ayah.sura) {
        groups.add(_SuraPageGroup(sura: ayah.sura, ayahs: <AyahRecord>[ayah]));
      } else {
        groups.last.ayahs.add(ayah);
      }
    }

    return Directionality(
      textDirection: Directionality.of(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '${l10n.readerPageLabel} ${widget.pageNumber}',
                  style: typography.uiLabel,
                ),
                Text(
                  '${l10n.readerJuzLabel} $firstJuz',
                  style: typography.uiLabel,
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final group in groups) ...<Widget>[
                    if (group.ayahs.first.ayah == 1)
                      _buildInlineSuraBanner(context, group.sura),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text.rich(
                        TextSpan(
                          children: _buildAyahSpans(
                            context,
                            group.ayahs,
                            colors,
                            typography,
                          ),
                        ),
                        textAlign: TextAlign.justify,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.readerMushafFlowNote,
              textAlign: TextAlign.center,
              style: typography.uiLabel.copyWith(fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineSuraBanner(BuildContext context, int suraNumber) {
    final colors = context.colors;
    final typography = context.typography;
    SuraInfo? info;
    for (final s in widget.state.suras) {
      if (s.sura == suraNumber) {
        info = s;
        break;
      }
    }
    if (info == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius - 6),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: <Widget>[
          Text(
            info.nameAr,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: typography.arabicAlt.copyWith(
              fontFamily: widget.state.display.fontFamily.fontFamilyName,
              fontSize: 20,
              height: 1.4,
            ),
          ),
          if (info.bismillahPre &&
              widget.state.bismillahText != null &&
              widget.state.bismillahText!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              widget.state.bismillahText!,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: typography.arabicAlt.copyWith(
                fontFamily: widget.state.display.fontFamily.fontFamilyName,
                fontSize: 18,
                height: 1.5,
                color: colors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<InlineSpan> _buildAyahSpans(
    BuildContext context,
    List<AyahRecord> ayahs,
    AppColors colors,
    AppTypography typography,
  ) {
    final spans = <InlineSpan>[];
    final display = widget.state.display;

    for (final ayah in ayahs) {
      final isSelected = widget.state.selectedAyah ==
          AyahRef(sura: ayah.sura, ayah: ayah.ayah);
      final recognizer = TapGestureRecognizer()
        ..onTap = () => widget.onSelectAyah(ayah);
      _recognizers.add(recognizer);

      final formatted = ArabicDisplayFormatter.formatAyahText(
        ayah: ayah,
        script: display.script,
        showHarakat: display.showHarakat,
        showPauseMarks: display.showPauseMarks,
      );
      final ornament = ArabicDisplayFormatter.formatAyahOrnament(ayah.ayah);
      final sajdaMark =
          (ayah.sajda != null && ayah.sajda!.isNotEmpty) ? ' ۩ ' : ' ';

      spans.add(
        TextSpan(
          text: '$formatted$sajdaMark',
          recognizer: recognizer,
          style: typography.arabicQuran.copyWith(
            fontFamily: display.fontFamily.fontFamilyName,
            fontSize: display.arabicFontSize,
            height: 2.0,
            backgroundColor:
                isSelected ? colors.accent.withValues(alpha: 0.16) : null,
          ),
        ),
      );
      spans.add(
        TextSpan(
          text: '$ornament ',
          recognizer: recognizer,
          style: typography.arabicAlt.copyWith(
            fontFamily: display.fontFamily.fontFamilyName,
            fontSize: display.arabicFontSize * 0.72,
            color: colors.accent,
            height: 2.0,
          ),
        ),
      );
    }

    return spans;
  }
}

class _SuraPageGroup {
  _SuraPageGroup({
    required this.sura,
    required this.ayahs,
  });

  final int sura;
  final List<AyahRecord> ayahs;
}
