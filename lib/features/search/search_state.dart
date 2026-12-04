import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/normalize.dart';
import '../../data/packs/pack_models.dart';
import '../../data/user_db/search_repository.dart';
import '../library/library_state.dart';
import '../reader/reader_state.dart';
import 'search_engine.dart';
import 'search_models.dart';

final Provider<SearchRepository?> searchRepositoryProvider =
    Provider<SearchRepository?>((Ref ref) {
  final userDb = ref.watch(userDatabaseProvider);
  if (userDb == null) return null;
  return SearchRepository(userDb.db);
});

@immutable
class SearchState {
  const SearchState({
    this.query = '',
    this.filters = const SearchFilters(),
    this.groupBy = SearchGroupBy.none,
    this.results = const <SearchResultItem>[],
    this.hasMore = false,
    this.isSearching = false,
    this.elapsedMs = 0,
    this.recentSearches = const <RecentSearchRecord>[],
    this.savedSearches = const <SavedSearchRecord>[],
    this.installedTopicsPacks = const <InstalledPack>[],
    this.activeTopicsPackId,
    this.topicBreadcrumb = const <TopicRecord>[],
    this.currentTopics = const <TopicRecord>[],
    this.selectedTopicAyahs = const <TopicAyahRange>[],
    this.topicSearchQuery = '',
    this.errorMessage,
  });

  final String query;
  final SearchFilters filters;
  final SearchGroupBy groupBy;
  final List<SearchResultItem> results;
  final bool hasMore;
  final bool isSearching;
  final int elapsedMs;
  final List<RecentSearchRecord> recentSearches;
  final List<SavedSearchRecord> savedSearches;
  final List<InstalledPack> installedTopicsPacks;
  final String? activeTopicsPackId;
  final List<TopicRecord> topicBreadcrumb;
  final List<TopicRecord> currentTopics;
  final List<TopicAyahRange> selectedTopicAyahs;
  final String topicSearchQuery;
  final String? errorMessage;

  bool get hasTopicsPack => installedTopicsPacks.isNotEmpty;

  SearchState copyWith({
    String? query,
    SearchFilters? filters,
    SearchGroupBy? groupBy,
    List<SearchResultItem>? results,
    bool? hasMore,
    bool? isSearching,
    int? elapsedMs,
    List<RecentSearchRecord>? recentSearches,
    List<SavedSearchRecord>? savedSearches,
    List<InstalledPack>? installedTopicsPacks,
    String? activeTopicsPackId,
    bool clearActiveTopicsPack = false,
    List<TopicRecord>? topicBreadcrumb,
    List<TopicRecord>? currentTopics,
    List<TopicAyahRange>? selectedTopicAyahs,
    String? topicSearchQuery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      filters: filters ?? this.filters,
      groupBy: groupBy ?? this.groupBy,
      results: results ?? this.results,
      hasMore: hasMore ?? this.hasMore,
      isSearching: isSearching ?? this.isSearching,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      recentSearches: recentSearches ?? this.recentSearches,
      savedSearches: savedSearches ?? this.savedSearches,
      installedTopicsPacks: installedTopicsPacks ?? this.installedTopicsPacks,
      activeTopicsPackId: clearActiveTopicsPack
          ? null
          : (activeTopicsPackId ?? this.activeTopicsPackId),
      topicBreadcrumb: topicBreadcrumb ?? this.topicBreadcrumb,
      currentTopics: currentTopics ?? this.currentTopics,
      selectedTopicAyahs: selectedTopicAyahs ?? this.selectedTopicAyahs,
      topicSearchQuery: topicSearchQuery ?? this.topicSearchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SearchController extends Notifier<SearchState> {
  int _searchGeneration = 0;

  @override
  SearchState build() {
    ref.watch(libraryProvider.select((LibraryState s) => s.installedPacks));
    final registry = ref.watch(packRegistryProvider);
    final repo = ref.watch(searchRepositoryProvider);

    final recent = repo?.listRecent() ?? const <RecentSearchRecord>[];
    final saved = repo?.listSaved() ?? const <SavedSearchRecord>[];
    final topicsPacks = registry?.listByType(PackType.topics) ??
        const <InstalledPack>[];

    String? activeTopicsId;
    var rootTopics = const <TopicRecord>[];
    if (topicsPacks.isNotEmpty && registry != null) {
      activeTopicsId = topicsPacks.first.packId;
      try {
        rootTopics = registry.openReader(activeTopicsId).getTopics();
      } on Object {
        rootTopics = const <TopicRecord>[];
      }
    }

    return SearchState(
      recentSearches: recent,
      savedSearches: saved,
      installedTopicsPacks: topicsPacks,
      activeTopicsPackId: activeTopicsId,
      currentTopics: rootTopics,
    );
  }

  Future<void> submitSearch(
    String rawQuery, {
    bool recordHistory = true,
  }) async {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      clearQuery();
      return;
    }

    if (recordHistory) {
      final repo = ref.read(searchRepositoryProvider);
      repo?.recordRecent(trimmed);
      state = state.copyWith(
        recentSearches: repo?.listRecent() ?? state.recentSearches,
      );
    }

    await _runSearch(query: trimmed, offset: 0, append: false);
  }

  Future<void> loadMore() async {
    if (state.isSearching || !state.hasMore || state.query.trim().isEmpty) {
      return;
    }
    await _runSearch(
      query: state.query,
      offset: state.results.length,
      append: true,
    );
  }

  void clearQuery() {
    _searchGeneration++;
    state = state.copyWith(
      query: '',
      results: const <SearchResultItem>[],
      hasMore: false,
      isSearching: false,
      elapsedMs: 0,
      clearError: true,
    );
  }

  Future<void> updateFilters(SearchFilters filters) async {
    state = state.copyWith(filters: filters);
    if (state.query.trim().isNotEmpty) {
      await _runSearch(query: state.query, offset: 0, append: false);
    }
  }

  void setGroupBy(SearchGroupBy groupBy) {
    state = state.copyWith(groupBy: groupBy);
  }

  void saveCurrentSearch({String? title}) {
    final q = state.query.trim();
    final repo = ref.read(searchRepositoryProvider);
    if (q.isEmpty || repo == null) return;
    repo.saveSearch(
      title: title ?? q,
      query: q,
      filtersJson: jsonEncode(state.filters.toJson()),
    );
    state = state.copyWith(savedSearches: repo.listSaved());
  }

  Future<void> applySavedSearch(SavedSearchRecord record) async {
    var filters = state.filters;
    if (record.filtersJson != null && record.filtersJson!.isNotEmpty) {
      try {
        final decoded = jsonDecode(record.filtersJson!);
        if (decoded is Map<String, Object?>) {
          filters = SearchFilters.fromJson(decoded);
        }
      } on Object {
        // Keep current filters if stored JSON is malformed.
      }
    }
    state = state.copyWith(filters: filters);
    await submitSearch(record.query, recordHistory: true);
  }

  void deleteSavedSearch(String id) {
    final repo = ref.read(searchRepositoryProvider);
    if (repo == null) return;
    repo.deleteSaved(id);
    state = state.copyWith(savedSearches: repo.listSaved());
  }

  void deleteRecentSearch(String query) {
    final repo = ref.read(searchRepositoryProvider);
    if (repo == null) return;
    repo.deleteRecent(query);
    state = state.copyWith(recentSearches: repo.listRecent());
  }

  void clearRecentSearches() {
    final repo = ref.read(searchRepositoryProvider);
    if (repo == null) return;
    repo.clearRecent();
    state = state.copyWith(recentSearches: const <RecentSearchRecord>[]);
  }

  // --- Topics Index navigation ---

  void openTopic(TopicRecord topic) {
    final registry = ref.read(packRegistryProvider);
    final packId = state.activeTopicsPackId;
    if (registry == null || packId == null) return;

    try {
      final reader = registry.openReader(packId);
      final children = reader.getTopics(parentId: topic.id);
      final ayahs = reader.getTopicAyahs(topic.id);
      final nextBreadcrumb = <TopicRecord>[...state.topicBreadcrumb, topic];
      state = state.copyWith(
        topicBreadcrumb: nextBreadcrumb,
        currentTopics: children,
        selectedTopicAyahs: ayahs,
        topicSearchQuery: '',
      );
    } on Object {
      // Ignore read failure.
    }
  }

  void navigateTopicBreadcrumb(int depth) {
    final registry = ref.read(packRegistryProvider);
    final packId = state.activeTopicsPackId;
    if (registry == null || packId == null) return;

    try {
      final reader = registry.openReader(packId);
      if (depth < 0) {
        state = state.copyWith(
          topicBreadcrumb: const <TopicRecord>[],
          currentTopics: reader.getTopics(),
          selectedTopicAyahs: const <TopicAyahRange>[],
          topicSearchQuery: '',
        );
        return;
      }
      final sliced = state.topicBreadcrumb.take(depth + 1).toList();
      final current = sliced.last;
      state = state.copyWith(
        topicBreadcrumb: sliced,
        currentTopics: reader.getTopics(parentId: current.id),
        selectedTopicAyahs: reader.getTopicAyahs(current.id),
        topicSearchQuery: '',
      );
    } on Object {
      // Ignore read failure.
    }
  }

  void searchTopics(String query) {
    final registry = ref.read(packRegistryProvider);
    final packId = state.activeTopicsPackId;
    if (registry == null || packId == null) return;

    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      navigateTopicBreadcrumb(state.topicBreadcrumb.length - 1);
      return;
    }

    try {
      final pack = state.installedTopicsPacks.firstWhere(
        (InstalledPack p) => p.packId == packId,
      );
      final norm = TextNormalizer.normalizeForLang(
        trimmed,
        lang: pack.lang,
        loose: pack.lang.toLowerCase() == 'tr',
      );
      final matchExpr = SearchEngine.buildFtsMatchQuery(norm);
      final reader = registry.openReader(packId);
      final hits = matchExpr.isEmpty
          ? const <TopicRecord>[]
          : reader.searchTopics(matchExpr);
      state = state.copyWith(
        topicSearchQuery: trimmed,
        currentTopics: hits,
        selectedTopicAyahs: const <TopicAyahRange>[],
      );
    } on Object {
      // Ignore search failure.
    }
  }

  Future<void> _runSearch({
    required String query,
    required int offset,
    required bool append,
  }) async {
    final gen = ++_searchGeneration;
    state = state.copyWith(
      query: query,
      isSearching: true,
      clearError: true,
      results: append ? state.results : const <SearchResultItem>[],
    );

    final registry = ref.read(packRegistryProvider);
    if (registry == null) {
      state = state.copyWith(isSearching: false);
      return;
    }

    final targets = _buildPackTargets(registry.listAll(onlyEnabled: true));
    final allowedSuras = _resolveAllowedSuras();

    try {
      final page = await SearchEngine.searchInIsolate(
        query: query,
        targets: targets,
        allowedSuras: allowedSuras,
        offset: offset,
      );

      if (gen != _searchGeneration) return;

      state = state.copyWith(
        results: append
            ? <SearchResultItem>[...state.results, ...page.items]
            : page.items,
        hasMore: page.hasMore,
        isSearching: false,
        elapsedMs: page.elapsedMs,
      );
    } catch (e) {
      if (gen != _searchGeneration) return;
      state = state.copyWith(
        isSearching: false,
        errorMessage: e.toString(),
      );
    }
  }

  List<SearchPackTarget> _buildPackTargets(List<InstalledPack> allInstalled) {
    final filters = state.filters;
    final targets = <SearchPackTarget>[];
    for (final pack in allInstalled) {
      final typeAllowed = switch (pack.type) {
        PackType.quran => filters.includeQuran,
        PackType.translation => filters.includeTranslations,
        PackType.tafsir => filters.includeTafsirs,
        PackType.words => filters.includeWords,
        PackType.hadith => filters.includeHadiths,
        PackType.reference => filters.includeReferences,
        _ => false,
      };
      if (!typeAllowed) continue;
      if (filters.selectedPackIds.isNotEmpty &&
          !filters.selectedPackIds.contains(pack.packId)) {
        continue;
      }
      targets.add(
        SearchPackTarget(
          packId: pack.packId,
          title: pack.title,
          type: pack.type,
          lang: pack.lang,
          filePath: pack.filePath,
        ),
      );
    }
    return targets;
  }

  Set<int>? _resolveAllowedSuras() {
    final filters = state.filters;
    final suras = ref.read(readerProvider).suras;

    if (filters.suraFilter != null) {
      return <int>{filters.suraFilter!};
    }

    if (filters.revelationFilter == RevelationFilter.all || suras.isEmpty) {
      return null;
    }

    final wantPlace =
        filters.revelationFilter == RevelationFilter.meccan ? 'meccan' : 'medinan';
    return suras
        .where((SuraInfo s) => s.revelationPlace.toLowerCase() == wantPlace)
        .map((SuraInfo s) => s.sura)
        .toSet();
  }
}

final NotifierProvider<SearchController, SearchState> searchProvider =
    NotifierProvider<SearchController, SearchState>(SearchController.new);
