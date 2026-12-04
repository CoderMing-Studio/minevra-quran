import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/normalize.dart';
import '../../data/packs/pack_models.dart';
import '../library/library_state.dart';

@immutable
class ReferenceState {
  const ReferenceState({
    this.installedReferencePacks = const <InstalledPack>[],
    this.installedHadithPacks = const <InstalledPack>[],
    this.entries = const <ReferenceEntryRecord>[],
    this.hadithCollections = const <HadithCollectionRecord>[],
    this.hadiths = const <HadithRecord>[],
    this.selectedCategory,
    this.selectedCollectionId,
    this.filterQuery = '',
  });

  final List<InstalledPack> installedReferencePacks;
  final List<InstalledPack> installedHadithPacks;
  final List<ReferenceEntryRecord> entries;
  final List<HadithCollectionRecord> hadithCollections;
  final List<HadithRecord> hadiths;
  final ReferenceCategory? selectedCategory;
  final String? selectedCollectionId;
  final String filterQuery;

  bool get hasReferencePacks => installedReferencePacks.isNotEmpty;
  bool get hasHadithPacks => installedHadithPacks.isNotEmpty;
  bool get hasAnyResourcePacks => hasReferencePacks || hasHadithPacks;

  List<ReferenceEntryRecord> get filteredEntries {
    final normQuery = TextNormalizer.normalizeTurkish(
      filterQuery,
      loose: true,
    );
    final arQuery = TextNormalizer.normalizeArabic(filterQuery);
    return entries.where((ReferenceEntryRecord e) {
      if (selectedCategory != null && e.category != selectedCategory) {
        return false;
      }
      if (filterQuery.trim().isEmpty) return true;
      final q = filterQuery.trim().toLowerCase();
      if (e.title.toLowerCase().contains(q) ||
          (e.summary?.toLowerCase().contains(q) ?? false)) {
        return true;
      }
      if (normQuery.isNotEmpty &&
          (e.titleNorm.contains(normQuery) || e.bodyNorm.contains(normQuery))) {
        return true;
      }
      if (arQuery.isNotEmpty &&
          (e.titleNorm.contains(arQuery) || e.bodyNorm.contains(arQuery))) {
        return true;
      }
      return false;
    }).toList(growable: false);
  }

  List<HadithRecord> get filteredHadiths {
    final normQuery = TextNormalizer.normalizeTurkish(
      filterQuery,
      loose: true,
    );
    final arQuery = TextNormalizer.normalizeArabic(filterQuery);
    return hadiths.where((HadithRecord h) {
      if (selectedCollectionId != null &&
          h.collectionId != selectedCollectionId) {
        return false;
      }
      if (filterQuery.trim().isEmpty) return true;
      final q = filterQuery.trim().toLowerCase();
      if (h.text.toLowerCase().contains(q) ||
          (h.hadithNo?.toLowerCase().contains(q) ?? false) ||
          (h.collectionTitle?.toLowerCase().contains(q) ?? false)) {
        return true;
      }
      if (normQuery.isNotEmpty && h.textNorm.contains(normQuery)) return true;
      if (arQuery.isNotEmpty && h.textNorm.contains(arQuery)) return true;
      return false;
    }).toList(growable: false);
  }

  Map<ReferenceCategory, int> get categoryCounts {
    final counts = <ReferenceCategory, int>{};
    for (final e in entries) {
      counts[e.category] = (counts[e.category] ?? 0) + 1;
    }
    return counts;
  }

  ReferenceState copyWith({
    List<InstalledPack>? installedReferencePacks,
    List<InstalledPack>? installedHadithPacks,
    List<ReferenceEntryRecord>? entries,
    List<HadithCollectionRecord>? hadithCollections,
    List<HadithRecord>? hadiths,
    ReferenceCategory? selectedCategory,
    bool clearCategory = false,
    String? selectedCollectionId,
    bool clearCollection = false,
    String? filterQuery,
  }) {
    return ReferenceState(
      installedReferencePacks:
          installedReferencePacks ?? this.installedReferencePacks,
      installedHadithPacks: installedHadithPacks ?? this.installedHadithPacks,
      entries: entries ?? this.entries,
      hadithCollections: hadithCollections ?? this.hadithCollections,
      hadiths: hadiths ?? this.hadiths,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      selectedCollectionId: clearCollection
          ? null
          : (selectedCollectionId ?? this.selectedCollectionId),
      filterQuery: filterQuery ?? this.filterQuery,
    );
  }
}

class ReferenceController extends Notifier<ReferenceState> {
  @override
  ReferenceState build() {
    ref.watch(libraryProvider);
    final registry = ref.watch(packRegistryProvider);
    if (registry == null) return const ReferenceState();

    final refPacks = registry.listByType(PackType.reference);
    final hadithPacks = registry.listByType(PackType.hadith);

    final allEntries = <ReferenceEntryRecord>[];
    for (final pack in refPacks) {
      try {
        final reader = registry.openReader(pack.packId);
        allEntries.addAll(
          reader.getReferenceEntries(
            packTitle: pack.title,
            source: pack.source,
          ),
        );
      } on Object {
        // Ignore unreadable pack cleanly.
      }
    }

    final collectionsById = <String, HadithCollectionRecord>{};
    final allHadiths = <HadithRecord>[];
    for (final pack in hadithPacks) {
      try {
        final reader = registry.openReader(pack.packId);
        for (final col in reader.getHadithCollections()) {
          collectionsById.putIfAbsent(col.id, () => col);
        }
        allHadiths.addAll(
          reader.getHadiths(
            packTitle: pack.title,
            source: pack.source,
          ),
        );
      } on Object {
        // Ignore unreadable pack cleanly.
      }
    }

    return ReferenceState(
      installedReferencePacks: refPacks,
      installedHadithPacks: hadithPacks,
      entries: allEntries,
      hadithCollections: collectionsById.values.toList(growable: false),
      hadiths: allHadiths,
    );
  }

  void setCategory(ReferenceCategory? category) {
    state = state.copyWith(
      selectedCategory: category,
      clearCategory: category == null,
    );
  }

  void setCollection(String? collectionId) {
    state = state.copyWith(
      selectedCollectionId: collectionId,
      clearCollection: collectionId == null,
    );
  }

  void setFilterQuery(String query) {
    state = state.copyWith(filterQuery: query);
  }

  ({ReferenceEntryRecord entry, List<AyahLinkRecord> ayahs})? loadEntryDetail({
    required String packId,
    required String entryId,
  }) {
    final registry = ref.read(packRegistryProvider);
    if (registry == null) return null;
    final pack = registry.findById(packId);
    try {
      final reader = registry.openReader(packId);
      final entry = reader.getReferenceEntryById(
        entryId,
        packTitle: pack?.title,
        source: pack?.source,
      );
      if (entry == null) return null;
      final ayahs = reader.getReferenceEntryAyahs(entryId);
      return (entry: entry, ayahs: ayahs);
    } on Object {
      return null;
    }
  }

  ({HadithRecord hadith, List<AyahLinkRecord> ayahs})? loadHadithDetail({
    required String packId,
    required String hadithId,
  }) {
    final registry = ref.read(packRegistryProvider);
    if (registry == null) return null;
    final pack = registry.findById(packId);
    try {
      final reader = registry.openReader(packId);
      final hadith = reader.getHadithById(
        hadithId,
        packTitle: pack?.title,
        source: pack?.source,
      );
      if (hadith == null) return null;
      final ayahs = reader.getHadithAyahLinks(hadithId);
      return (hadith: hadith, ayahs: ayahs);
    } on Object {
      return null;
    }
  }
}

final NotifierProvider<ReferenceController, ReferenceState> referenceProvider =
    NotifierProvider<ReferenceController, ReferenceState>(
  ReferenceController.new,
);
