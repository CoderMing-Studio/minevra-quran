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
import '../../shared/widgets/widgets.dart';
import 'ayah_action_handlers.dart';
import 'reader_state.dart';
import 'widgets/mushaf_page_view.dart';
import 'widgets/quick_jump_sheet.dart';
import 'widgets/reader_settings_sheet.dart';
import 'widgets/reading_tracks_sheet.dart';
import 'widgets/verse_stream_view.dart';

/// Core Quran reading screen supporting Verse Stream and RTL Mushaf modes,
/// Focus (Zen) mode, quick jump, multi-track hatim, and floating ayah actions.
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
    final langCode = Localizations.localeOf(context).languageCode;
    final text = ref
        .read(readerProvider.notifier)
        .buildShareText(ayahRef, languageCode: langCode);
    await ref.read(ayahShareServiceProvider).shareText(text);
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
