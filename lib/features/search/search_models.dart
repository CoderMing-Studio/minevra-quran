import 'package:flutter/foundation.dart';

import '../../data/packs/pack_models.dart';

enum SearchGroupBy {
  none,
  sura,
  source,
}

enum RevelationFilter {
  all,
  meccan,
  medinan,
}

@immutable
class SearchFilters {
  const SearchFilters({
    this.includeQuran = true,
    this.includeTranslations = true,
    this.includeTafsirs = true,
    this.includeWords = true,
    this.selectedPackIds = const <String>{},
    this.suraFilter,
    this.revelationFilter = RevelationFilter.all,
  });

  final bool includeQuran;
  final bool includeTranslations;
  final bool includeTafsirs;
  final bool includeWords;

  /// When non-empty, restricts search to only these pack IDs.
  final Set<String> selectedPackIds;

  /// When non-null, restricts search to this specific sura number.
  final int? suraFilter;

  final RevelationFilter revelationFilter;

  SearchFilters copyWith({
    bool? includeQuran,
    bool? includeTranslations,
    bool? includeTafsirs,
    bool? includeWords,
    Set<String>? selectedPackIds,
    int? suraFilter,
    bool clearSuraFilter = false,
    RevelationFilter? revelationFilter,
  }) {
    return SearchFilters(
      includeQuran: includeQuran ?? this.includeQuran,
      includeTranslations: includeTranslations ?? this.includeTranslations,
      includeTafsirs: includeTafsirs ?? this.includeTafsirs,
      includeWords: includeWords ?? this.includeWords,
      selectedPackIds: selectedPackIds ?? this.selectedPackIds,
      suraFilter: clearSuraFilter ? null : (suraFilter ?? this.suraFilter),
      revelationFilter: revelationFilter ?? this.revelationFilter,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'includeQuran': includeQuran,
        'includeTranslations': includeTranslations,
        'includeTafsirs': includeTafsirs,
        'includeWords': includeWords,
        'selectedPackIds': selectedPackIds.toList(growable: false),
        'suraFilter': suraFilter,
        'revelationFilter': revelationFilter.name,
      };

  static SearchFilters fromJson(Map<String, Object?> map) {
    final rawIds = map['selectedPackIds'];
    final ids = rawIds is List<Object?>
        ? rawIds.whereType<String>().toSet()
        : const <String>{};
    final revRaw = map['revelationFilter'] as String?;
    var rev = RevelationFilter.all;
    for (final v in RevelationFilter.values) {
      if (v.name == revRaw) rev = v;
    }
    return SearchFilters(
      includeQuran: map['includeQuran'] as bool? ?? true,
      includeTranslations: map['includeTranslations'] as bool? ?? true,
      includeTafsirs: map['includeTafsirs'] as bool? ?? true,
      includeWords: map['includeWords'] as bool? ?? true,
      selectedPackIds: ids,
      suraFilter: map['suraFilter'] as int?,
      revelationFilter: rev,
    );
  }
}

@immutable
class SearchResultItem {
  const SearchResultItem({
    required this.packId,
    required this.packTitle,
    required this.packType,
    required this.lang,
    required this.sura,
    required this.ayah,
    required this.endAyah,
    required this.text,
  });

  final String packId;
  final String packTitle;
  final PackType packType;
  final String lang;
  final int sura;
  final int ayah;
  final int endAyah;
  final String text;

  String get referenceLabel =>
      endAyah > ayah ? '$sura:$ayah-$endAyah' : '$sura:$ayah';
}

@immutable
class SearchPageResult {
  const SearchPageResult({
    required this.items,
    required this.hasMore,
    required this.elapsedMs,
  });

  final List<SearchResultItem> items;
  final bool hasMore;
  final int elapsedMs;
}

@immutable
class DirectJumpSuggestion {
  const DirectJumpSuggestion({
    required this.sura,
    required this.ayah,
    required this.label,
  });

  final int sura;
  final int ayah;
  final String label;
}
