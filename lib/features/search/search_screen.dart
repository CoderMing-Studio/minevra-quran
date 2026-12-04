import 'dart:async';

import 'package:flutter/material.dart' hide SearchController;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/packs/pack_models.dart';
import '../../shared/widgets/widgets.dart';
import '../reader/reader_state.dart';
import '../reference/reference_state.dart';
import '../reference/widgets/reference_entry_sheet.dart';
import 'search_engine.dart';
import 'search_models.dart';
import 'search_state.dart';
import 'widgets/highlighted_snippet.dart';
import 'widgets/topics_index_view.dart';

enum _SearchTabMode {
  fullText,
  topics,
}

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _queryController = TextEditingController();
  _SearchTabMode _tabMode = _SearchTabMode.fullText;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _runQuery(String value) {
    unawaited(ref.read(searchProvider.notifier).submitSearch(value));
  }

  void _openResult(SearchResultItem item) {
    if (item.packType == PackType.reference && item.itemId != null) {
      final detail = ref.read(referenceProvider.notifier).loadEntryDetail(
            packId: item.packId,
            entryId: item.itemId!,
          );
      if (detail != null) {
        unawaited(
          showReferenceEntrySheet(
            context: context,
            entry: detail.entry,
            ayahs: detail.ayahs,
            onJumpToAyah: _openAyah,
          ),
        );
      }
      return;
    }
    if (item.packType == PackType.hadith && item.itemId != null) {
      final detail = ref.read(referenceProvider.notifier).loadHadithDetail(
            packId: item.packId,
            hadithId: item.itemId!,
          );
      if (detail != null) {
        unawaited(
          showHadithDetailSheet(
            context: context,
            hadith: detail.hadith,
            ayahs: detail.ayahs,
            onJumpToAyah: _openAyah,
          ),
        );
      }
      return;
    }
    if (item.hasAyahReference) {
      _openAyah(item.sura, item.ayah);
    }
  }

  void _openAyah(int sura, int ayah) {
    ref.read(readerProvider.notifier).goToAyah(sura, ayah);
    context.go('/quran');
  }

  void _openSuraFilterSheet(List<SuraInfo> suras, int? currentSura) {
    final l10n = AppLocalizations.of(context);
    final langCode = Localizations.localeOf(context).languageCode;
    final state = ref.read(searchProvider);
    final controller = ref.read(searchProvider.notifier);

    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.searchFilterSura,
        builder: (BuildContext sheetContext) => SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.65,
          child: ListView(
            children: <Widget>[
              ListTile(
                title: Text(l10n.libraryFilterAll),
                trailing: currentSura == null
                    ? Icon(Icons.check_rounded, color: context.colors.accent)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  unawaited(
                    controller.updateFilters(
                      state.filters.copyWith(clearSuraFilter: true),
                    ),
                  );
                },
              ),
              for (final sura in suras)
                ListTile(
                  title: Text('${sura.sura}. ${sura.localizedName(langCode)}'),
                  trailing: currentSura == sura.sura
                      ? Icon(Icons.check_rounded, color: context.colors.accent)
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(
                      controller.updateFilters(
                        state.filters.copyWith(suraFilter: sura.sura),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final langCode = Localizations.localeOf(context).languageCode;
    final state = ref.watch(searchProvider);
    final controller = ref.read(searchProvider.notifier);
    final suras = ref.watch(readerProvider.select((ReaderState s) => s.suras));
    final hasWordsPack = ref.watch(
      readerProvider.select((ReaderState s) => s.hasWordsPack),
    );
    final hasHadithPack = ref.watch(
      readerProvider.select((ReaderState s) => s.hasHadithPacks),
    );
    final hasReferencePack = ref.watch(
      readerProvider.select((ReaderState s) => s.hasReferencePacks),
    );

    final directJumps = SearchEngine.resolveDirectJumps(
      rawQuery: _queryController.text,
      suras: suras,
      languageCode: langCode,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSearch)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: <Widget>[
                FilterCountChip(
                  label: l10n.searchTabFullText,
                  selected: _tabMode == _SearchTabMode.fullText,
                  onTap: () =>
                      setState(() => _tabMode = _SearchTabMode.fullText),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.searchTabTopics,
                  selected: _tabMode == _SearchTabMode.topics,
                  onTap: () => setState(() => _tabMode = _SearchTabMode.topics),
                ),
              ],
            ),
          ),
          if (_tabMode == _SearchTabMode.topics)
            const Expanded(child: TopicsIndexView())
          else ...<Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _queryController,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: _runQuery,
                      decoration: InputDecoration(
                        isDense: true,
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: colors.textMuted,
                        ),
                        suffixIcon: _queryController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: colors.textMuted,
                                ),
                                onPressed: () {
                                  _queryController.clear();
                                  controller.clearQuery();
                                  setState(() {});
                                },
                              )
                            : null,
                        hintText: l10n.searchInputHint,
                        hintStyle: typography.uiLabel,
                        filled: true,
                        fillColor: colors.surface,
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.pillRadius),
                          borderSide: BorderSide(color: colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.pillRadius),
                          borderSide: BorderSide(color: colors.border),
                        ),
                      ),
                    ),
                  ),
                  if (state.query.isNotEmpty) ...<Widget>[
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: l10n.searchSaveAction,
                      icon: Icon(
                        Icons.bookmark_add_outlined,
                        color: colors.accent,
                      ),
                      onPressed: () {
                        controller.saveCurrentSearch();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.searchSavedNotice)),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: <Widget>[
                  FilterCountChip(
                    label: l10n.libraryTypeQuran,
                    selected: state.filters.includeQuran,
                    onTap: () => unawaited(
                      controller.updateFilters(
                        state.filters.copyWith(
                          includeQuran: !state.filters.includeQuran,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilterCountChip(
                    label: l10n.libraryTypeTranslation,
                    selected: state.filters.includeTranslations,
                    onTap: () => unawaited(
                      controller.updateFilters(
                        state.filters.copyWith(
                          includeTranslations:
                              !state.filters.includeTranslations,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilterCountChip(
                    label: l10n.libraryTypeTafsir,
                    selected: state.filters.includeTafsirs,
                    onTap: () => unawaited(
                      controller.updateFilters(
                        state.filters.copyWith(
                          includeTafsirs: !state.filters.includeTafsirs,
                        ),
                      ),
                    ),
                  ),
                  if (hasWordsPack) ...<Widget>[
                    const SizedBox(width: 6),
                    FilterCountChip(
                      label: l10n.searchFilterRootWords,
                      selected: state.filters.includeWords,
                      onTap: () => unawaited(
                        controller.updateFilters(
                          state.filters.copyWith(
                            includeWords: !state.filters.includeWords,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (hasHadithPack) ...<Widget>[
                    const SizedBox(width: 6),
                    FilterCountChip(
                      label: l10n.libraryTypeHadith,
                      selected: state.filters.includeHadiths,
                      onTap: () => unawaited(
                        controller.updateFilters(
                          state.filters.copyWith(
                            includeHadiths: !state.filters.includeHadiths,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (hasReferencePack) ...<Widget>[
                    const SizedBox(width: 6),
                    FilterCountChip(
                      label: l10n.libraryTypeReference,
                      selected: state.filters.includeReferences,
                      onTap: () => unawaited(
                        controller.updateFilters(
                          state.filters.copyWith(
                            includeReferences: !state.filters.includeReferences,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  FilterCountChip(
                    label: state.filters.revelationFilter ==
                            RevelationFilter.meccan
                        ? l10n.readerMeccan
                        : state.filters.revelationFilter ==
                                RevelationFilter.medinan
                            ? l10n.readerMedinan
                            : l10n.searchRevelationAll,
                    selected:
                        state.filters.revelationFilter != RevelationFilter.all,
                    onTap: () {
                      final next = switch (state.filters.revelationFilter) {
                        RevelationFilter.all => RevelationFilter.meccan,
                        RevelationFilter.meccan => RevelationFilter.medinan,
                        RevelationFilter.medinan => RevelationFilter.all,
                      };
                      unawaited(
                        controller.updateFilters(
                          state.filters.copyWith(revelationFilter: next),
                        ),
                      );
                    },
                  ),
                  if (suras.isNotEmpty) ...<Widget>[
                    const SizedBox(width: 6),
                    FilterCountChip(
                      label: state.filters.suraFilter != null
                          ? '${l10n.readerJumpSura} ${state.filters.suraFilter}'
                          : l10n.searchFilterSura,
                      selected: state.filters.suraFilter != null,
                      onTap: () => _openSuraFilterSheet(
                        suras,
                        state.filters.suraFilter,
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  FilterCountChip(
                    label: switch (state.groupBy) {
                      SearchGroupBy.none => l10n.searchGroupFlat,
                      SearchGroupBy.sura => l10n.searchGroupBySura,
                      SearchGroupBy.source => l10n.searchGroupBySource,
                    },
                    selected: state.groupBy != SearchGroupBy.none,
                    onTap: () {
                      final next = switch (state.groupBy) {
                        SearchGroupBy.none => SearchGroupBy.sura,
                        SearchGroupBy.sura => SearchGroupBy.source,
                        SearchGroupBy.source => SearchGroupBy.none,
                      };
                      controller.setGroupBy(next);
                    },
                  ),
                ],
              ),
            ),
            if (state.isSearching)
              LinearProgressIndicator(
                minHeight: 2,
                color: colors.accent,
                backgroundColor: colors.surfaceAlt,
              ),
            if (directJumps.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final jump in directJumps)
                      PrimaryPillButton(
                        label: '${l10n.searchDirectJump}: ${jump.label}',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: () => _openAyah(jump.sura, jump.ayah),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: state.query.isEmpty
                  ? _buildHistoryAndSaved(context, state, controller)
                  : _buildResults(context, state, controller),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryAndSaved(
    BuildContext context,
    SearchState state,
    SearchController controller,
  ) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    if (state.recentSearches.isEmpty && state.savedSearches.isEmpty) {
      return EmptyStateView(
        title: l10n.searchEmptyPromptTitle,
        message: l10n.searchEmptyPromptMessage,
        icon: Icons.search_rounded,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: <Widget>[
        if (state.savedSearches.isNotEmpty) ...<Widget>[
          Text(l10n.searchSavedTitle, style: typography.titleSerif),
          const SizedBox(height: 8),
          for (final saved in state.savedSearches)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                onTap: () {
                  _queryController.text = saved.query;
                  unawaited(controller.applySavedSearch(saved));
                },
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.bookmark_rounded,
                      size: 18,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        saved.title,
                        style: typography.uiBody.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: colors.textMuted,
                      ),
                      onPressed: () => controller.deleteSavedSearch(saved.id),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
        ],
        if (state.recentSearches.isNotEmpty) ...<Widget>[
          Row(
            children: <Widget>[
              Text(l10n.searchRecentTitle, style: typography.titleSerif),
              const Spacer(),
              TextButton(
                onPressed: controller.clearRecentSearches,
                child: Text(
                  l10n.searchClearRecent,
                  style: typography.uiLabel.copyWith(color: colors.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final item in state.recentSearches)
                FilterCountChip(
                  label: item.query,
                  onTap: () {
                    _queryController.text = item.query;
                    _runQuery(item.query);
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildResults(
    BuildContext context,
    SearchState state,
    SearchController controller,
  ) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    if (state.errorMessage != null) {
      return ErrorStateView(
        title: l10n.errorDefaultTitle,
        message: state.errorMessage,
      );
    }

    if (!state.isSearching && state.results.isEmpty) {
      return EmptyStateView(
        title: l10n.searchNoResults,
        icon: Icons.search_off_rounded,
      );
    }

    if (state.groupBy == SearchGroupBy.none) {
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        itemCount: state.results.length + 1,
        itemBuilder: (BuildContext context, int index) {
          if (index == state.results.length) {
            if (!state.hasMore) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: PrimaryPillButton(
                label: l10n.searchLoadMore,
                expanded: true,
                onPressed: state.isSearching
                    ? null
                    : () => unawaited(controller.loadMore()),
              ),
            );
          }
          return _ResultCard(
            item: state.results[index],
            query: state.query,
            onTap: () => _openAyah(
              state.results[index].sura,
              state.results[index].ayah,
            ),
          );
        },
      );
    }

    // Grouped view (by Sura or by Source)
    final grouped = <String, List<SearchResultItem>>{};
    for (final item in state.results) {
      final key = state.groupBy == SearchGroupBy.sura
          ? '${l10n.readerJumpSura} ${item.sura}'
          : item.packTitle;
      grouped.putIfAbsent(key, () => <SearchResultItem>[]).add(item);
    }
    final groupEntries = grouped.entries.toList(growable: false);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: groupEntries.length + 1,
      itemBuilder: (BuildContext context, int index) {
        if (index == groupEntries.length) {
          if (!state.hasMore) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: PrimaryPillButton(
              label: l10n.searchLoadMore,
              expanded: true,
              onPressed: state.isSearching
                  ? null
                  : () => unawaited(controller.loadMore()),
            ),
          );
        }
        final entry = groupEntries[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
              child: Row(
                children: <Widget>[
                  Text(
                    entry.key,
                    style: typography.uiBody.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.accent,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '(${entry.value.length})',
                    style: typography.uiLabel,
                  ),
                ],
              ),
            ),
            for (final item in entry.value)
              _ResultCard(
                item: item,
                query: state.query,
                onTap: () => _openResult(item),
              ),
          ],
        );
      },
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.item,
    required this.query,
    required this.onTap,
  });

  final SearchResultItem item;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isArabic = item.lang.toLowerCase() == 'ar';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                TagPill(label: item.referenceLabel),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.packTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.uiLabel.copyWith(color: colors.accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            HighlightedSnippet(
              text: item.text,
              query: query,
              lang: item.lang,
              textDirection: isArabic ? TextDirection.rtl : null,
              style: isArabic
                  ? typography.arabicAlt.copyWith(fontSize: 20, height: 1.7)
                  : typography.translation,
            ),
          ],
        ),
      ),
    );
  }
}
