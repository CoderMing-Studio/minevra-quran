import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/platform/reader_platform_services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/packs/pack_reader.dart';
import '../../data/user_db/memorization_repository.dart';
import '../../data/user_db/reading_repository.dart';
import '../../shared/widgets/widgets.dart';
import '../library/library_state.dart';
import '../memorize/memorize_state.dart';
import '../reader/arabic_display_formatter.dart';
import '../reader/ayah_action_handlers.dart';
import '../reader/reader_state.dart';
import '../reader/widgets/reading_tracks_sheet.dart';
import '../reference/reference_state.dart';
import 'daily_ayah_service.dart';

/// Overridable clock provider so deterministic daily-ayah tests can pin dates.
final Provider<DateTime Function()> todayClockProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  String _greeting(AppLocalizations l10n, DateTime now) {
    final hour = now.hour;
    if (hour >= 5 && hour < 12) return l10n.todayGreetingMorning;
    if (hour >= 12 && hour < 18) return l10n.todayGreetingAfternoon;
    return l10n.todayGreetingEvening;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final langCode = Localizations.localeOf(context).languageCode;
    final now = ref.watch(todayClockProvider)();
    final readerState = ref.watch(readerProvider);
    final registry = ref.watch(packRegistryProvider);
    final readingRepo = ref.watch(readingRepositoryProvider);
    final memorizeState = ref.watch(memorizeProvider);
    final referenceState = ref.watch(referenceProvider);

    DailyAyahPick? dailyPick;
    if (readerState.hasQuranPack &&
        readerState.activeQuranPack != null &&
        registry != null) {
      try {
        final quranReader =
            registry.openReader(readerState.activeQuranPack!.packId);
        PackReader? translationReader;
        final preferredTrId = readerState.defaultTranslationId ??
            (readerState.selectedTranslationIds.isNotEmpty
                ? readerState.selectedTranslationIds.first
                : null);
        if (preferredTrId != null) {
          translationReader = registry.openReader(preferredTrId);
        }
        dailyPick = DailyAyahService.pickForDate(
          date: now,
          quranReader: quranReader,
          translationReader: translationReader,
        );
      } on Object {
        dailyPick = null;
      }
    }

    final recentNotes = readingRepo?.listRecentNotes(limit: 3) ??
        const <RecentNoteSummary>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navToday),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          Text(
            _greeting(l10n, now),
            style: typography.displaySerif,
          ),
          const SizedBox(height: 14),
          if (dailyPick != null)
            _DailyAyahCard(
              pick: dailyPick,
              readerState: readerState,
              langCode: langCode,
              onOpenInReader: () {
                ref.read(readerProvider.notifier).goToAyah(
                      dailyPick!.ayah.sura,
                      dailyPick.ayah.ayah,
                    );
                context.go('/quran');
              },
              onToggleBookmark: () {
                final suraTitle =
                    dailyPick!.suraInfo?.localizedName(langCode) ??
                        '${dailyPick.ayah.sura}';
                ref.read(readerProvider.notifier).toggleBookmarkForAyah(
                      AyahRef(
                        sura: dailyPick.ayah.sura,
                        ayah: dailyPick.ayah.ayah,
                      ),
                      title:
                          '$suraTitle ${dailyPick.ayah.sura}:${dailyPick.ayah.ayah}',
                    );
              },
              onShare: () {
                final text = ref.read(readerProvider.notifier).buildShareText(
                      AyahRef(
                        sura: dailyPick!.ayah.sura,
                        ayah: dailyPick.ayah.ayah,
                      ),
                      languageCode: langCode,
                    );
                unawaited(ref.read(ayahShareServiceProvider).shareText(text));
              },
            )
          else
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.todayDailyAyahTitle, style: typography.titleSerif),
                  const SizedBox(height: 8),
                  Text(
                    l10n.readerNoPackMessage,
                    style: typography.uiBody.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  PrimaryPillButton(
                    label: l10n.readerGoToLibrary,
                    icon: Icons.collections_bookmark_outlined,
                    onPressed: () => context.go('/library'),
                  ),
                ],
              ),
            ),
          if (readerState.hasQuranPack) ...<Widget>[
            const SizedBox(height: 14),
            _ContinueReadingCard(
              state: readerState,
              langCode: langCode,
              onContinue: () => context.go('/quran'),
            ),
            const SizedBox(height: 14),
            _HatimTrackCard(
              state: readerState,
              onManageTracks: () {
                unawaited(
                  showAppBottomSheet<void>(
                    context: context,
                    title: l10n.readerTracksTitle,
                    builder: (BuildContext sheetContext) =>
                        const ReadingTracksSheet(),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            _MemorizeProgressCard(
              summary: memorizeState.summary,
              onOpenMemorize: () => context.push('/memorize'),
            ),
          ],
          if (referenceState.hasAnyResourcePacks) ...<Widget>[
            const SizedBox(height: 14),
            AppCard(
              onTap: () => context.push('/reference'),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(
                      Icons.auto_stories_outlined,
                      color: colors.accent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.referenceScreenTitle,
                          style: typography.titleSerif.copyWith(fontSize: 17),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${l10n.referenceTabEntries}: ${referenceState.entries.length} · '
                          '${l10n.referenceTabHadiths}: ${referenceState.hadiths.length}',
                          style: typography.uiLabel,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: colors.textMuted),
                ],
              ),
            ),
          ],
          if (recentNotes.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.todayRecentNotesTitle, style: typography.titleSerif),
                  const SizedBox(height: 10),
                  for (final note in recentNotes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () {
                          ref
                              .read(readerProvider.notifier)
                              .goToAyah(note.sura, note.startAyah);
                          context.go('/quran');
                        },
                        child: Row(
                          children: <Widget>[
                            TagPill(label: '${note.sura}:${note.startAyah}'),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                (note.title != null && note.title!.isNotEmpty)
                                    ? note.title!
                                    : note.bodyMd,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typography.uiBody,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyAyahCard extends StatelessWidget {
  const _DailyAyahCard({
    required this.pick,
    required this.readerState,
    required this.langCode,
    required this.onOpenInReader,
    required this.onToggleBookmark,
    required this.onShare,
  });

  final DailyAyahPick pick;
  final ReaderState readerState;
  final String langCode;
  final VoidCallback onOpenInReader;
  final VoidCallback onToggleBookmark;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final radius = BorderRadius.circular(AppTheme.cardRadius);

    final arabicText = ArabicDisplayFormatter.formatAyahText(
      ayah: pick.ayah,
      script: readerState.display.script,
      showHarakat: readerState.display.showHarakat,
      showPauseMarks: readerState.display.showPauseMarks,
    );
    final suraLabel =
        pick.suraInfo?.localizedName(langCode) ?? '${pick.ayah.sura}';
    final bookmarked = readerState.isBookmarked(pick.ayah.sura, pick.ayah.ayah);

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: colors.border, width: 1),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              colors.surface,
              colors.surfaceAlt,
            ],
          ),
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  l10n.todayDailyAyahTitle,
                  style: typography.uiLabel.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '$suraLabel ${pick.ayah.sura}:${pick.ayah.ayah}',
                  style: typography.tagMono,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              arabicText,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: typography.arabicQuran.copyWith(
                fontFamily: readerState.display.fontFamily.fontFamilyName,
                fontSize: 24,
                height: 1.9,
              ),
            ),
            if (pick.translationText != null &&
                pick.translationText!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                pick.translationText!,
                style: typography.translation,
              ),
            ],
            const SizedBox(height: 14),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: l10n.actionBookmark,
                  icon: Icon(
                    bookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: bookmarked ? colors.accent : colors.text,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onToggleBookmark();
                  },
                ),
                IconButton(
                  tooltip: l10n.actionShare,
                  icon: Icon(Icons.share_outlined, color: colors.text),
                  onPressed: onShare,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onOpenInReader,
                  icon: Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: colors.accent,
                  ),
                  label: Text(
                    l10n.todayOpenAyah,
                    style: typography.uiLabel.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({
    required this.state,
    required this.langCode,
    required this.onContinue,
  });

  final ReaderState state;
  final String langCode;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final suraName =
        state.currentSuraInfo?.localizedName(langCode) ?? '${state.currentSura}';

    return AppCard(
      onTap: onContinue,
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Icon(Icons.menu_book_rounded, color: colors.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.todayContinueReading,
                  style: typography.uiLabel,
                ),
                const SizedBox(height: 2),
                Text(
                  '$suraName · ${state.currentSura}:${state.currentAyah}',
                  style: typography.titleSerif.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.readerPageLabel} ${state.currentPage} · '
                  '${l10n.readerJuzLabel} ${state.currentJuz}',
                  style: typography.uiLabel,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: colors.textMuted),
        ],
      ),
    );
  }
}

class _HatimTrackCard extends StatelessWidget {
  const _HatimTrackCard({
    required this.state,
    required this.onManageTracks,
  });

  final ReaderState state;
  final VoidCallback onManageTracks;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final track = state.activeTrack;
    final goal = state.dailyGoal;
    final trackRatio =
        track?.progressRatio(state.totalAyahCount) ?? 0.0;

    return AppCard(
      onTap: onManageTracks,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                track?.title ?? l10n.readerTracksTitle,
                style: typography.titleSerif.copyWith(fontSize: 17),
              ),
              const Spacer(),
              Text(
                '${(trackRatio * 100).round()}%',
                style: typography.tagMono.copyWith(color: colors.accent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.pillRadius),
            child: LinearProgressIndicator(
              value: trackRatio,
              minHeight: 7,
              backgroundColor: colors.surfaceAlt,
              color: colors.accent,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text(
                '${l10n.readerDailyGoalTitle}: '
                '${goal.ayahsReadToday}/${goal.dailyTargetAyahs}',
                style: typography.uiLabel,
              ),
              const Spacer(),
              Text(
                l10n.todayManageTracks,
                style: typography.uiLabel.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MemorizeProgressCard extends StatelessWidget {
  const _MemorizeProgressCard({
    required this.summary,
    required this.onOpenMemorize,
  });

  final MemorizationSummary summary;
  final VoidCallback onOpenMemorize;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    return AppCard(
      onTap: onOpenMemorize,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                l10n.memorizeTodayCardTitle,
                style: typography.titleSerif.copyWith(fontSize: 17),
              ),
              const Spacer(),
              Text(
                '${summary.reviewedToday}/${summary.dailyTargetAyahs}',
                style: typography.tagMono.copyWith(color: colors.accent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.pillRadius),
            child: LinearProgressIndicator(
              value: summary.dailyProgress,
              minHeight: 7,
              backgroundColor: colors.surfaceAlt,
              color: colors.accent,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text(
                '${l10n.memorizeDueWaiting}: ${summary.dueCount} · '
                '${l10n.memorizeTabMemorized}: ${summary.memorizedTotal}',
                style: typography.uiLabel,
              ),
              const Spacer(),
              Text(
                l10n.memorizeTodayStart,
                style: typography.uiLabel.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
