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
import '../../data/user_db/study_repository.dart';
import '../../shared/widgets/widgets.dart';
import '../memorize/memorize_state.dart';
import '../reader/reader_state.dart';
import '../reference/reference_state.dart';
import 'highlight_palette.dart';
import 'study_state.dart';
import 'widgets/note_editor_sheet.dart';
import 'widgets/reading_stats_chart.dart';
import 'widgets/simple_markdown_view.dart';

enum _StudySection {
  notes,
  tags,
  highlights,
  bookmarks,
  collections,
  history,
}

class MeScreen extends ConsumerStatefulWidget {
  const MeScreen({super.key});

  @override
  ConsumerState<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends ConsumerState<MeScreen> {
  _StudySection _section = _StudySection.notes;
  final TextEditingController _collectionTitleController =
      TextEditingController();

  @override
  void dispose() {
    _collectionTitleController.dispose();
    super.dispose();
  }

  void _openAyah(int sura, int ayah) {
    ref.read(readerProvider.notifier).goToAyah(sura, ayah);
    context.go('/quran');
  }

  void _openExportSheet() {
    final l10n = AppLocalizations.of(context);
    final ctrl = ref.read(studyProvider.notifier);
    final shareService = ref.read(ayahShareServiceProvider);

    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.studyExportTitle,
        builder: (BuildContext sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.studyExportSubtitle,
              style: context.typography.uiBody.copyWith(
                color: context.colors.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            PrimaryPillButton(
              label: l10n.studyExportMarkdown,
              icon: Icons.description_outlined,
              expanded: true,
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                final file = await ctrl.writeExportFile(asJson: false);
                if (file != null) {
                  await shareService.shareFile(
                    file.path,
                    subject: l10n.studyExportTitle,
                  );
                }
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                final file = await ctrl.writeExportFile(asJson: true);
                if (file != null) {
                  await shareService.shareFile(
                    file.path,
                    subject: l10n.studyExportTitle,
                  );
                }
              },
              icon: const Icon(Icons.data_object_rounded, size: 18),
              label: Text(l10n.studyExportJson),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () async {
                final md = ctrl.buildExportContent(asJson: false);
                await Clipboard.setData(ClipboardData(text: md));
                if (!sheetContext.mounted) return;
                Navigator.of(sheetContext).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.studyExportCopied)),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: Text(l10n.actionCopy),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = ref.watch(studyProvider);
    final stats = state.stats;
    final memSummary = ref.watch(memorizeProvider).summary;
    final refState = ref.watch(referenceProvider);

    final totalHighlights =
        state.ayahHighlights.length + state.passageHighlights.length;
    final totalBookmarksFavs =
        state.bookmarks.length + state.favorites.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navMe),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.studyExportTitle,
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: _openExportSheet,
          ),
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
          _StatsSummaryCard(stats: stats),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => context.push('/memorize'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.border),
                  ),
                  child: Icon(
                    Icons.psychology_alt_outlined,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.memorizeTitle,
                        style: typography.uiBody.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${l10n.memorizeDueWaiting}: ${memSummary.dueCount} · '
                        '${l10n.memorizeTabMemorized}: ${memSummary.memorizedTotal}',
                        style: typography.uiLabel,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: colors.textMuted),
              ],
            ),
          ),
          if (refState.hasAnyResourcePacks) ...<Widget>[
            const SizedBox(height: 12),
            AppCard(
              onTap: () => context.push('/reference'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(
                      Icons.auto_stories_outlined,
                      color: colors.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.referenceScreenTitle,
                          style: typography.uiBody.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${l10n.referenceTabEntries}: ${refState.entries.length} · '
                          '${l10n.referenceTabHadiths}: ${refState.hadiths.length}',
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
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                FilterCountChip(
                  label: l10n.studyTabNotes,
                  count: state.notes.length,
                  selected: _section == _StudySection.notes,
                  onTap: () => setState(() => _section = _StudySection.notes),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.studyTabTags,
                  count: state.tags.length,
                  selected: _section == _StudySection.tags,
                  onTap: () => setState(() => _section = _StudySection.tags),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.studyTabHighlights,
                  count: totalHighlights,
                  selected: _section == _StudySection.highlights,
                  onTap: () =>
                      setState(() => _section = _StudySection.highlights),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.studyTabBookmarks,
                  count: totalBookmarksFavs,
                  selected: _section == _StudySection.bookmarks,
                  onTap: () =>
                      setState(() => _section = _StudySection.bookmarks),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.studyTabCollections,
                  count: state.collections.length,
                  selected: _section == _StudySection.collections,
                  onTap: () =>
                      setState(() => _section = _StudySection.collections),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.studyTabHistory,
                  count: state.history.length,
                  selected: _section == _StudySection.history,
                  onTap: () => setState(() => _section = _StudySection.history),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          switch (_section) {
            _StudySection.notes => _buildNotesSection(state),
            _StudySection.tags => _buildTagsSection(state),
            _StudySection.highlights => _buildHighlightsSection(state),
            _StudySection.bookmarks => _buildBookmarksSection(state),
            _StudySection.collections => _buildCollectionsSection(state),
            _StudySection.history => _buildHistorySection(state),
          },
          const SizedBox(height: 16),
          AppCard(
            onTap: () => context.push('/settings'),
            child: Row(
              children: <Widget>[
                Icon(Icons.tune_rounded, color: colors.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.settingsTitle,
                        style: typography.uiBody.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${l10n.settingsTheme} · ${l10n.settingsLanguage}',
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
      ),
    );
  }

  Widget _buildNotesSection(StudyState state) {
    final l10n = AppLocalizations.of(context);
    final typography = context.typography;
    final colors = context.colors;

    if (state.notes.isEmpty) {
      return EmptyStateView(
        title: l10n.studyEmptyNotes,
        icon: Icons.edit_note_rounded,
      );
    }

    return Column(
      children: <Widget>[
        for (final note in state.notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () => _openAyah(note.sura, note.startAyah),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      TagPill(label: note.referenceLabel),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          note.title ?? l10n.studyNoteTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.uiBody.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: colors.textMuted,
                        ),
                        onPressed: () {
                          unawaited(
                            showAppBottomSheet<void>(
                              context: context,
                              title:
                                  '${l10n.studyNoteTitle} (${note.referenceLabel})',
                              builder: (BuildContext ctx) => NoteEditorSheet(
                                sura: note.sura,
                                startAyah: note.startAyah,
                                endAyah: note.endAyah,
                                existingNote: note,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SimpleMarkdownView(markdown: note.bodyMd),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTagsSection(StudyState state) {
    final l10n = AppLocalizations.of(context);
    final ctrl = ref.read(studyProvider.notifier);

    if (state.tags.isEmpty) {
      return EmptyStateView(
        title: l10n.studyEmptyTags,
        icon: Icons.sell_outlined,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilterCountChip(
              label: l10n.libraryFilterAll,
              selected: state.selectedTagFilterId == null,
              onTap: () => ctrl.setTagFilter(null),
            ),
            for (final tag in state.tags)
              FilterCountChip(
                label: '#${tag.name}',
                count: tag.usageCount,
                selected: state.selectedTagFilterId == tag.id,
                onTap: () => ctrl.setTagFilter(tag.id),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (state.taggedAyahs.isEmpty)
          EmptyStateView(
            title: l10n.emptyDefaultTitle,
            icon: Icons.sell_outlined,
          )
        else
          for (final item in state.taggedAyahs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                onTap: () => _openAyah(item.sura, item.ayah),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    TagPill(label: item.referenceLabel),
                    const SizedBox(width: 8),
                    TagPill(label: item.tagName),
                    const Spacer(),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.colors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildHighlightsSection(StudyState state) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final ctrl = ref.read(studyProvider.notifier);
    final ayahHighlights = state.ayahHighlights.values.toList(growable: false);

    if (ayahHighlights.isEmpty && state.passageHighlights.isEmpty) {
      return EmptyStateView(
        title: l10n.studyEmptyHighlights,
        icon: Icons.border_color_outlined,
      );
    }

    return Column(
      children: <Widget>[
        for (final h in ayahHighlights)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: () => _openAyah(h.sura, h.ayah),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: HighlightPalette.swatchFor(h.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    h.key,
                    style: typography.uiBody.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: colors.textMuted,
                    ),
                    onPressed: () => ctrl.setAyahHighlight(h.sura, h.ayah, null),
                  ),
                ],
              ),
            ),
          ),
        for (final ph in state.passageHighlights)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: () => _openAyah(ph.sura, ph.ayah),
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: HighlightPalette.swatchFor(ph.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(ph.referenceLabel, style: typography.tagMono),
                        const SizedBox(height: 4),
                        Text(
                          '"${ph.excerpt}"',
                          style: typography.translation,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: colors.textMuted,
                    ),
                    onPressed: () => ctrl.deletePassageHighlight(ph.id),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBookmarksSection(StudyState state) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final ctrl = ref.read(studyProvider.notifier);
    final favs = state.favorites.values.toList(growable: false);

    if (state.bookmarks.isEmpty && favs.isEmpty) {
      return EmptyStateView(
        title: l10n.studyEmptyBookmarks,
        icon: Icons.bookmark_border_rounded,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final bm in state.bookmarks)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: () => _openAyah(bm.sura, bm.ayah),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: <Widget>[
                  Icon(Icons.bookmark_rounded, size: 18, color: colors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          bm.title,
                          style: typography.uiBody.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${bm.sura}:${bm.ayah}',
                          style: typography.uiLabel,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: colors.textMuted,
                    ),
                    onPressed: () => ctrl.deleteBookmark(bm.id),
                  ),
                ],
              ),
            ),
          ),
        if (favs.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            l10n.studyFavoritesTitle,
            style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final fav in favs)
                FilterCountChip(
                  label: fav.key,
                  onTap: () => _openAyah(fav.sura, fav.ayah),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCollectionsSection(StudyState state) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final ctrl = ref.read(studyProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _collectionTitleController,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l10n.studyNewCollectionHint,
                  hintStyle: typography.uiLabel,
                  filled: true,
                  fillColor: colors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                    borderSide: BorderSide(color: colors.border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            PrimaryPillButton(
              label: l10n.studyAddCollection,
              onPressed: () {
                ctrl.createCollection(_collectionTitleController.text);
                _collectionTitleController.clear();
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (state.collections.isEmpty)
          EmptyStateView(
            title: l10n.studyEmptyCollections,
            icon: Icons.collections_bookmark_outlined,
          )
        else
          for (final col in state.collections)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            col.title,
                            style: typography.uiBody.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${col.itemCount}',
                          style: typography.tagMono.copyWith(
                            color: colors.accent,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: colors.textMuted,
                          ),
                          onPressed: () => ctrl.deleteCollection(col.id),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final item in ctrl.listCollectionItems(col.id))
                          FilterCountChip(
                            label: item.referenceLabel,
                            onTap: () => _openAyah(item.sura, item.startAyah),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildHistorySection(StudyState state) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    if (state.history.isEmpty) {
      return EmptyStateView(
        title: l10n.studyEmptyHistory,
        icon: Icons.history_rounded,
      );
    }

    return Column(
      children: <Widget>[
        for (final h in state.history.take(25))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              onTap: () => _openAyah(h.sura, h.ayah),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: <Widget>[
                  Icon(Icons.history_rounded, size: 18, color: colors.textMuted),
                  const SizedBox(width: 10),
                  Text(
                    h.referenceLabel,
                    style: typography.uiBody.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (h.page != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Text(
                      '${l10n.readerPageShort} ${h.page}',
                      style: typography.uiLabel,
                    ),
                  ],
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded, color: colors.textMuted),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _StatsSummaryCard extends StatelessWidget {
  const _StatsSummaryCard({required this.stats});

  final StudyStats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(l10n.studyStatsTitle, style: typography.titleSerif),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                ),
                child: Text(
                  '${l10n.studyStreakLabel}: ${stats.currentStreakDays}',
                  style: typography.uiLabel.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _StatMetric(
                label: l10n.studyStatsToday,
                value: '${stats.todayAyahs}/${stats.dailyTargetAyahs}',
              ),
              _StatMetric(
                label: l10n.studyStatsWeek,
                value: '${stats.weekAyahs}',
              ),
              _StatMetric(
                label: l10n.studyStatsMonth,
                value: '${stats.monthAyahs}',
              ),
              _StatMetric(
                label: l10n.studyStatsPagesJuz,
                value: '${stats.distinctPagesRead}/${stats.completedJuzCount}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          ReadingStatsBarChart(
            points: stats.last7Days,
            dailyTarget: stats.dailyTargetAyahs,
          ),
        ],
      ),
    );
  }
}

class _StatMetric extends StatelessWidget {
  const _StatMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: typography.titleSerif.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.uiLabel.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
