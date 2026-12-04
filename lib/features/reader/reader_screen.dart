import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/motion/app_motion.dart';
import '../../core/platform/reader_platform_services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/packs/pack_models.dart';
import '../../shared/widgets/widgets.dart';
import '../reference/reference_state.dart';
import '../reference/widgets/reference_entry_sheet.dart';
import '../study/study_state.dart';
import '../study/widgets/highlight_picker_sheet.dart';
import '../study/widgets/note_editor_sheet.dart';
import '../study/widgets/quote_card_sheet.dart';
import 'arabic_display_formatter.dart';
import 'ayah_action_handlers.dart';
import 'reader_state.dart';
import 'widgets/ayah_compare_sheet.dart';
import 'widgets/mushaf_page_view.dart';
import 'widgets/quick_jump_sheet.dart';
import 'widgets/reader_settings_sheet.dart';
import 'widgets/reading_tracks_sheet.dart';
import 'widgets/source_manager_sheet.dart';
import 'widgets/sura_info_sheet.dart';
import 'widgets/tafsir_accordion_card.dart';
import 'widgets/verse_stream_view.dart';
import 'widgets/word_analysis_sheet.dart';

/// Core Quran reading screen supporting Verse Stream and RTL Mushaf modes,
/// parallel translations & range-matched tafsirs, Focus (Zen) mode, quick jump,
/// multi-track hatim, comparison mode, and floating ayah actions.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key});

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(readerProvider.notifier).syncKeepScreenOn(isReaderVisible: true);
    });
  }

  void _openQuickJump() {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(readerProvider.notifier);
    final state = ref.read(readerProvider);
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.readerQuickJumpTitle,
        builder: (BuildContext sheetContext) => QuickJumpSheet(
          state: state,
          pageSummaries: controller.loadPageSummaries(),
          juzStarts: controller.loadJuzStarts(),
          hizbStarts: controller.loadHizbStarts(),
          onJumpToAyah: (int sura, int ayah) =>
              controller.goToAyah(sura, ayah, recordProgress: true),
          onJumpToPage: (int page) => controller.goToPage(page),
        ),
      ),
    );
  }

  void _openSourceManager() {
    final l10n = AppLocalizations.of(context);
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.sourcesManagerTitle,
        builder: (BuildContext sheetContext) => const SourceManagerSheet(),
      ),
    );
  }

  void _openReaderSettings() {
    final l10n = AppLocalizations.of(context);
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.readerSettingsTitle,
        builder: (BuildContext sheetContext) => const ReaderSettingsSheet(),
      ),
    );
  }

  void _openTracksSheet() {
    final l10n = AppLocalizations.of(context);
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.readerTracksTitle,
        builder: (BuildContext sheetContext) => const ReadingTracksSheet(),
      ),
    );
  }

  void _openWordAnalysis(WordRecord word) {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(readerProvider);
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.wordAnalysisTitle,
        builder: (BuildContext sheetContext) => WordAnalysisSheet(
          word: word,
          fontFamily: state.display.fontFamily.fontFamilyName,
          onTapRoot: (String root) {
            Navigator.of(sheetContext).pop();
            _openRootOccurrences(root);
          },
        ),
      ),
    );
  }

  void _openRootOccurrences(String root) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(readerProvider.notifier);
    final occurrences = controller.loadRootOccurrences(root);
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.wordRootOccurrencesTitle,
        builder: (BuildContext sheetContext) => RootOccurrencesSheet(
          root: root,
          occurrences: occurrences,
          onJumpToAyah: (int sura, int ayah) =>
              controller.goToAyah(sura, ayah, recordProgress: true),
        ),
      ),
    );
  }

  void _openSuraInfo(SuraInfo sura) {
    final l10n = AppLocalizations.of(context);
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.suraInfoTitle,
        builder: (BuildContext sheetContext) => SuraInfoSheet(sura: sura),
      ),
    );
  }

  void _openFootnotePreview(
    String packId,
    int sura,
    int ayah,
    String footnoteId,
  ) {
    final l10n = AppLocalizations.of(context);
    final typography = context.typography;
    final colors = context.colors;
    final fn = ref.read(readerProvider.notifier).resolveFootnote(
          packId: packId,
          sura: sura,
          ayah: ayah,
          footnoteId: footnoteId,
        );

    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: '${l10n.footnoteTitle} ($footnoteId)',
        builder: (BuildContext sheetContext) => Text(
          fn?.text ?? l10n.footnoteNotFound,
          style: typography.translation.copyWith(color: colors.text),
        ),
      ),
    );
  }

  void _openCrossRefPreview(int sura, int startAyah, int endAyah) {
    final l10n = AppLocalizations.of(context);
    final typography = context.typography;
    final state = ref.read(readerProvider);
    final controller = ref.read(readerProvider.notifier);
    final previews = controller.loadCrossRefPreview(
      sura: sura,
      startAyah: startAyah,
      endAyah: endAyah,
    );
    final rangeLabel =
        startAyah == endAyah ? '$sura:$startAyah' : '$sura:$startAyah–$endAyah';

    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: '${l10n.crossRefTitle} ($rangeLabel)',
        builder: (BuildContext sheetContext) {
          if (previews.isEmpty) {
            return Text(l10n.crossRefNotFound, style: typography.uiBody);
          }
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.65,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (final item in previews) ...<Widget>[
                          Text(
                            ArabicDisplayFormatter.formatAyahText(
                              ayah: item.ayah,
                              script: state.display.script,
                              showHarakat: state.display.showHarakat,
                              showPauseMarks: state.display.showPauseMarks,
                            ),
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.right,
                            style: typography.arabicQuran.copyWith(
                              fontFamily:
                                  state.display.fontFamily.fontFamilyName,
                              fontSize: 22,
                              height: 1.9,
                            ),
                          ),
                          if (item.translationText != null) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              item.translationText!,
                              style: typography.translation,
                            ),
                          ],
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ),
                PrimaryPillButton(
                  label: '${l10n.crossRefGoToAyah} $sura:$startAyah',
                  icon: Icons.arrow_forward_rounded,
                  expanded: true,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    controller.goToAyah(sura, startAyah, recordProgress: true);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openFullTafsir(
    InstalledPack pack,
    TafsirBlock block,
    int originSura,
    int originAyah,
  ) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (BuildContext routeContext) => TafsirFullReaderScreen(
            pack: pack,
            block: block,
            originSura: originSura,
            originAyah: originAyah,
            onReturnToAyah: () {
              ref
                  .read(readerProvider.notifier)
                  .goToAyah(originSura, originAyah);
            },
            onTapFootnote: (String fnId) => _openFootnotePreview(
              pack.packId,
              originSura,
              originAyah,
              fnId,
            ),
            onTapCrossRef: _openCrossRefPreview,
            referenceTerms: ref.read(readerProvider).referenceTerms,
            onTapReferenceTerm: _openReferenceTermPreview,
            onAddNote: () {
              final l10n = AppLocalizations.of(context);
              unawaited(
                showAppBottomSheet<void>(
                  context: context,
                  title: '${l10n.studyNoteTitle} (${pack.title})',
                  builder: (BuildContext sheetContext) => NoteEditorSheet(
                    sura: originSura,
                    startAyah: block.startAyah,
                    endAyah: block.endAyah,
                    sourcePackId: pack.packId,
                    tafsirBlockId: block.id,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _openReferenceTermPreview(ReferenceTermTarget target) {
    final detail = ref.read(referenceProvider.notifier).loadEntryDetail(
          packId: target.packId,
          entryId: target.entryId,
        );
    if (detail == null) return;
    unawaited(
      showReferenceEntrySheet(
        context: context,
        entry: detail.entry,
        ayahs: detail.ayahs,
        onJumpToAyah: (int sura, int ayah) {
          ref.read(readerProvider.notifier).goToAyah(sura, ayah);
        },
      ),
    );
  }

  void _openCompareSheet(AyahRef ayahRef) {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(readerProvider);
    final controller = ref.read(readerProvider.notifier);
    AyahRecord? ayah;
    for (final a in state.currentSuraAyahs) {
      if (a.sura == ayahRef.sura && a.ayah == ayahRef.ayah) {
        ayah = a;
        break;
      }
    }
    if (ayah == null) return;
    final entries =
        controller.loadAllTranslationsForAyah(ayahRef.sura, ayahRef.ayah);

    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.compareTitle,
        builder: (BuildContext sheetContext) => AyahCompareSheet(
          ayah: ayah!,
          display: state.display,
          entries: entries,
          onTapFootnote: (String packId, String fnId) => _openFootnotePreview(
            packId,
            ayahRef.sura,
            ayahRef.ayah,
            fnId,
          ),
          onTapCrossRef: _openCrossRefPreview,
        ),
      ),
    );
  }

  Future<void> _copySelectedAyah(AyahRef ayahRef) async {
    final l10n = AppLocalizations.of(context);
    final langCode = Localizations.localeOf(context).languageCode;
    final text = ref
        .read(readerProvider.notifier)
        .buildShareText(ayahRef, languageCode: langCode);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.readerCopied)),
    );
  }

  Future<void> _shareSelectedAyah(AyahRef ayahRef) async {
    final l10n = AppLocalizations.of(context);
    final langCode = Localizations.localeOf(context).languageCode;
    final state = ref.read(readerProvider);
    final ctrl = ref.read(readerProvider.notifier);
    final cleanText = ctrl.buildShareText(ayahRef, languageCode: langCode);

    AyahRecord? ayah;
    for (final a in state.currentSuraAyahs) {
      if (a.sura == ayahRef.sura && a.ayah == ayahRef.ayah) {
        ayah = a;
        break;
      }
    }
    if (ayah == null) {
      await ref.read(ayahShareServiceProvider).shareText(cleanText);
      return;
    }

    final arabicText = ArabicDisplayFormatter.formatAyahText(
      ayah: ayah,
      script: state.display.script,
      showHarakat: state.display.showHarakat,
      showPauseMarks: state.display.showPauseMarks,
    );
    final translations = <String>[
      for (final pack in state.orderedSelectedTranslations)
        if (state.currentSuraTranslations[pack.packId]?[ayah.ayah] != null)
          state.currentSuraTranslations[pack.packId]![ayah.ayah]!.text,
    ];
    final suraName =
        state.currentSuraInfo?.localizedName(langCode) ?? '${ayah.sura}';
    final referenceText = '$suraName ${ayah.sura}:${ayah.ayah}';

    await showAppBottomSheet<void>(
      context: context,
      title: l10n.studyQuoteCardTitle,
      builder: (BuildContext sheetContext) => QuoteCardSheet(
        arabicText: arabicText,
        translationTexts: translations,
        referenceText: referenceText,
        cleanShareText: cleanText,
        fontFamily: state.display.fontFamily.fontFamilyName,
        shareService: ref.read(ayahShareServiceProvider),
      ),
    );
  }

  void _openHighlightSheet(AyahRef ayahRef) {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(readerProvider);
    String? trPackId;
    String? trText;
    if (state.orderedSelectedTranslations.isNotEmpty) {
      trPackId = state.orderedSelectedTranslations.first.packId;
      trText = state.currentSuraTranslations[trPackId]?[ayahRef.ayah]?.text;
    }
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: '${l10n.actionHighlight} (${ayahRef.key})',
        builder: (BuildContext sheetContext) => HighlightPickerSheet(
          sura: ayahRef.sura,
          ayah: ayahRef.ayah,
          translationPackId: trPackId,
          translationText: trText,
        ),
      ),
    );
  }

  void _toggleBookmark(AyahRef ayahRef) {
    final l10n = AppLocalizations.of(context);
    final langCode = Localizations.localeOf(context).languageCode;
    final state = ref.read(readerProvider);
    final suraTitle =
        state.currentSuraInfo?.localizedName(langCode) ?? '${ayahRef.sura}';
    final added = ref.read(readerProvider.notifier).toggleBookmarkForAyah(
          ayahRef,
          title: '$suraTitle ${ayahRef.sura}:${ayahRef.ayah}',
        );
    ref.read(studyProvider.notifier).refresh();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added ? l10n.readerBookmarkAdded : l10n.readerBookmarkRemoved,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = ref.watch(readerProvider);
    final studyState = ref.watch(studyProvider);
    final controller = ref.read(readerProvider.notifier);
    final langCode = Localizations.localeOf(context).languageCode;

    if (state.errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.navQuran)),
        body: ErrorStateView(
          title: l10n.errorDefaultTitle,
          message: state.errorMessage,
        ),
      );
    }

    if (!state.hasQuranPack) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.navQuran)),
        body: EmptyStateView(
          title: l10n.readerNoPackTitle,
          message: l10n.readerNoPackMessage,
          icon: Icons.auto_stories_outlined,
          actionLabel: l10n.readerGoToLibrary,
          onAction: () => context.go('/library'),
        ),
      );
    }

    final suraName =
        state.currentSuraInfo?.localizedName(langCode) ?? '${state.currentSura}';
    final selectedAyah = state.selectedAyah;

    return Scaffold(
      appBar: state.isZenMode
          ? null
          : AppBar(
              titleSpacing: 12,
              title: InkWell(
                onTap: _openQuickJump,
                borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          '${state.currentSura}. $suraName',
                          overflow: TextOverflow.ellipsis,
                          style: typography.titleSerif.copyWith(fontSize: 18),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: colors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                IconButton(
                  tooltip: l10n.sourcesManagerTitle,
                  icon: const Icon(Icons.layers_outlined),
                  onPressed: _openSourceManager,
                ),
                IconButton(
                  tooltip: state.mode == ReaderMode.stream
                      ? l10n.readerModeMushaf
                      : l10n.readerModeStream,
                  icon: Icon(
                    state.mode == ReaderMode.stream
                        ? Icons.menu_book_rounded
                        : Icons.view_agenda_outlined,
                  ),
                  onPressed: () => controller.setMode(
                    state.mode == ReaderMode.stream
                        ? ReaderMode.mushaf
                        : ReaderMode.stream,
                  ),
                ),
                IconButton(
                  tooltip: l10n.readerTracksTitle,
                  icon: const Icon(Icons.flag_outlined),
                  onPressed: _openTracksSheet,
                ),
                IconButton(
                  tooltip: l10n.readerZenMode,
                  icon: const Icon(Icons.fullscreen_rounded),
                  onPressed: () => controller.toggleZenMode(true),
                ),
                IconButton(
                  tooltip: l10n.readerSettingsTitle,
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: _openReaderSettings,
                ),
              ],
            ),
      body: SafeArea(
        top: state.isZenMode,
        bottom: false,
        child: Stack(
          children: <Widget>[
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: state.mode == ReaderMode.stream
                  ? (DragEndDetails details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity < -450) {
                        controller.goToNextSura();
                      } else if (velocity > 450) {
                        controller.goToPreviousSura();
                      }
                    }
                  : null,
              child: state.mode == ReaderMode.stream
                  ? VerseStreamView(
                      state: state,
                      onSelectAyah: controller.selectAyah,
                      onNextSura: controller.goToNextSura,
                      onPreviousSura: controller.goToPreviousSura,
                      onOpenSuraInfo: _openSuraInfo,
                      onTapFootnote: _openFootnotePreview,
                      onTapCrossRef: _openCrossRefPreview,
                      onTapReferenceTerm: _openReferenceTermPreview,
                      onOpenFullTafsir: _openFullTafsir,
                      onTapWord: _openWordAnalysis,
                      highlightColorsByAyah: <String, String>{
                        for (final e in studyState.ayahHighlights.entries)
                          e.key: e.value.color,
                      },
                    )
                  : MushafPageView(
                      state: state,
                      loadPageAyahs: controller.loadAyahsForPage,
                      onPageChanged: (int page) => controller.goToPage(page),
                      onSelectAyah: controller.selectAyah,
                    ),
            ),
            if (state.isZenMode)
              Positioned(
                top: 12,
                right: 12,
                child: Material(
                  color: colors.surface.withValues(alpha: 0.92),
                  shape: StadiumBorder(
                    side: BorderSide(color: colors.border),
                  ),
                  child: InkWell(
                    onTap: () => controller.toggleZenMode(false),
                    customBorder: const StadiumBorder(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.fullscreen_exit_rounded,
                            size: 18,
                            color: colors.text,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.readerExitZen,
                            style: typography.uiLabel.copyWith(
                              color: colors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (selectedAyah != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 16,
                child: AnimatedSlide(
                  duration: AppMotion.effective(context, AppMotion.fast),
                  curve: AppMotion.easeOut,
                  offset: Offset.zero,
                  child: Center(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: FloatingActionPill(
                        actions: <FloatingPillAction>[
                          FloatingPillAction(
                            icon: Icons.compare_arrows_rounded,
                            label: l10n.actionCompare,
                            onPressed: () => _openCompareSheet(selectedAyah),
                          ),
                          FloatingPillAction(
                            icon: Icons.copy_rounded,
                            label: l10n.actionCopy,
                            onPressed: () =>
                                unawaited(_copySelectedAyah(selectedAyah)),
                          ),
                          FloatingPillAction(
                            icon: Icons.share_outlined,
                            label: l10n.actionShare,
                            onPressed: () =>
                                unawaited(_shareSelectedAyah(selectedAyah)),
                          ),
                          FloatingPillAction(
                            icon: state.isBookmarked(
                              selectedAyah.sura,
                              selectedAyah.ayah,
                            )
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            label: l10n.actionBookmark,
                            onPressed: () => _toggleBookmark(selectedAyah),
                          ),
                          FloatingPillAction(
                            icon: Icons.edit_note_rounded,
                            label: l10n.actionNote,
                            onPressed: () => unawaited(
                              ref
                                  .read(ayahNoteActionHandlerProvider)
                                  .openNoteForAyah(context, selectedAyah),
                            ),
                          ),
                          FloatingPillAction(
                            icon: Icons.sell_outlined,
                            label: l10n.actionTag,
                            onPressed: () => unawaited(
                              ref
                                  .read(ayahTagActionHandlerProvider)
                                  .openTagsForAyah(context, selectedAyah),
                            ),
                          ),
                          FloatingPillAction(
                            icon: Icons.border_color_outlined,
                            label: l10n.actionHighlight,
                            onPressed: () => _openHighlightSheet(selectedAyah),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
