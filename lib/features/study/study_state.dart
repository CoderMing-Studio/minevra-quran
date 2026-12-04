import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../data/user_db/reading_repository.dart';
import '../../data/user_db/study_repository.dart';
import '../../shared/widgets/widgets.dart';
import '../library/library_state.dart';
import '../reader/ayah_action_handlers.dart';
import 'widgets/ayah_tag_picker_sheet.dart';
import 'widgets/note_editor_sheet.dart';

final Provider<StudyRepository?> studyRepositoryProvider =
    Provider<StudyRepository?>((Ref ref) {
  final userDb = ref.watch(userDatabaseProvider);
  if (userDb == null) return null;
  return StudyRepository(userDb.db);
});

@immutable
class StudyState {
  const StudyState({
    this.notes = const <StudyNote>[],
    this.tags = const <StudyTag>[],
    this.taggedAyahs = const <TaggedAyahRecord>[],
    this.selectedTagFilterId,
    this.collections = const <StudyCollection>[],
    this.ayahHighlights = const <String, AyahHighlightRecord>{},
    this.passageHighlights = const <PassageHighlightRecord>[],
    this.bookmarks = const <BookmarkItem>[],
    this.favorites = const <String, FavoriteAyahRecord>{},
    this.history = const <HistoryEntryRecord>[],
    this.stats = const StudyStats(),
  });

  final List<StudyNote> notes;
  final List<StudyTag> tags;
  final List<TaggedAyahRecord> taggedAyahs;
  final String? selectedTagFilterId;
  final List<StudyCollection> collections;
  final Map<String, AyahHighlightRecord> ayahHighlights;
  final List<PassageHighlightRecord> passageHighlights;
  final List<BookmarkItem> bookmarks;
  final Map<String, FavoriteAyahRecord> favorites;
  final List<HistoryEntryRecord> history;
  final StudyStats stats;

  String? highlightColorForAyah(int sura, int ayah) =>
      ayahHighlights['$sura:$ayah']?.color;

  bool isFavorite(int sura, int ayah) => favorites.containsKey('$sura:$ayah');

  bool hasNoteForAyah(int sura, int ayah) {
    for (final n in notes) {
      if (n.sura == sura && n.startAyah <= ayah && n.endAyah >= ayah) {
        return true;
      }
    }
    return false;
  }

  List<PassageHighlightRecord> passageHighlightsFor(
    int sura,
    int ayah,
    String packId,
  ) {
    return passageHighlights
        .where(
          (PassageHighlightRecord h) =>
              h.sura == sura && h.ayah == ayah && h.packId == packId,
        )
        .toList(growable: false);
  }

  StudyState copyWith({
    List<StudyNote>? notes,
    List<StudyTag>? tags,
    List<TaggedAyahRecord>? taggedAyahs,
    String? selectedTagFilterId,
    bool clearTagFilter = false,
    List<StudyCollection>? collections,
    Map<String, AyahHighlightRecord>? ayahHighlights,
    List<PassageHighlightRecord>? passageHighlights,
    List<BookmarkItem>? bookmarks,
    Map<String, FavoriteAyahRecord>? favorites,
    List<HistoryEntryRecord>? history,
    StudyStats? stats,
  }) {
    return StudyState(
      notes: notes ?? this.notes,
      tags: tags ?? this.tags,
      taggedAyahs: taggedAyahs ?? this.taggedAyahs,
      selectedTagFilterId: clearTagFilter
          ? null
          : (selectedTagFilterId ?? this.selectedTagFilterId),
      collections: collections ?? this.collections,
      ayahHighlights: ayahHighlights ?? this.ayahHighlights,
      passageHighlights: passageHighlights ?? this.passageHighlights,
      bookmarks: bookmarks ?? this.bookmarks,
      favorites: favorites ?? this.favorites,
      history: history ?? this.history,
      stats: stats ?? this.stats,
    );
  }
}

class StudyController extends Notifier<StudyState> {
  @override
  StudyState build() {
    final repo = ref.watch(studyRepositoryProvider);
    if (repo == null) return const StudyState();
    return _loadAll(repo, selectedTagFilterId: null);
  }

  StudyState _loadAll(
    StudyRepository repo, {
    required String? selectedTagFilterId,
  }) {
    final ayahHighlightsMap = <String, AyahHighlightRecord>{
      for (final h in repo.listAyahHighlights()) h.key: h,
    };
    final favoritesMap = <String, FavoriteAyahRecord>{
      for (final f in repo.listFavorites()) f.key: f,
    };
    return StudyState(
      notes: repo.listNotes(),
      tags: repo.listTags(),
      taggedAyahs: repo.listTaggedAyahs(tagId: selectedTagFilterId),
      selectedTagFilterId: selectedTagFilterId,
      collections: repo.listCollections(),
      ayahHighlights: ayahHighlightsMap,
      passageHighlights: repo.listPassageHighlights(),
      bookmarks: repo.listBookmarks(),
      favorites: favoritesMap,
      history: repo.listHistory(),
      stats: repo.computeStats(),
    );
  }

  void refresh() {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    state = _loadAll(repo, selectedTagFilterId: state.selectedTagFilterId);
  }

  // --- Notes ---

  void saveNote({
    String? id,
    required int sura,
    required int startAyah,
    int? endAyah,
    String? title,
    required String bodyMd,
    String? sourcePackId,
    int? tafsirBlockId,
  }) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null || bodyMd.trim().isEmpty) return;
    repo.saveNote(
      id: id,
      sura: sura,
      startAyah: startAyah,
      endAyah: endAyah,
      title: title,
      bodyMd: bodyMd,
      sourcePackId: sourcePackId,
      tafsirBlockId: tafsirBlockId,
    );
    refresh();
  }

  void deleteNote(String id) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.deleteNote(id);
    refresh();
  }

  // --- Tags ---

  StudyTag? createTag(String name) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null || name.trim().isEmpty) return null;
    final tag = repo.createOrGetTag(name);
    refresh();
    return tag;
  }

  void deleteTag(String tagId) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.deleteTag(tagId);
    final nextFilter =
        state.selectedTagFilterId == tagId ? null : state.selectedTagFilterId;
    state = _loadAll(repo, selectedTagFilterId: nextFilter);
  }

  void toggleTagForAyah({
    required int sura,
    required int ayah,
    required String tagId,
  }) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.toggleAyahTag(sura: sura, ayah: ayah, tagId: tagId);
    refresh();
  }

  Set<String> getTagIdsForAyah(int sura, int ayah) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return const <String>{};
    return repo.getTagIdsForAyah(sura, ayah);
  }

  void setTagFilter(String? tagId) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    state = _loadAll(repo, selectedTagFilterId: tagId);
  }

  // --- Collections ---

  void createCollection(String title, {String? description}) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null || title.trim().isEmpty) return;
    repo.createCollection(title, description: description);
    refresh();
  }

  void deleteCollection(String id) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.deleteCollection(id);
    refresh();
  }

  List<StudyCollectionItem> listCollectionItems(String collectionId) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return const <StudyCollectionItem>[];
    return repo.listCollectionItems(collectionId);
  }

  void addAyahToCollection({
    required String collectionId,
    required int sura,
    required int startAyah,
    int? endAyah,
    String? note,
  }) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.addCollectionItem(
      collectionId: collectionId,
      sura: sura,
      startAyah: startAyah,
      endAyah: endAyah,
      note: note,
    );
    refresh();
  }

  void removeCollectionItem(int itemId) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.removeCollectionItem(itemId);
    refresh();
  }

  // --- Highlights ---

  void setAyahHighlight(int sura, int ayah, String? color) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    if (color == null) {
      repo.removeAyahHighlight(sura, ayah);
    } else {
      repo.setAyahHighlight(sura: sura, ayah: ayah, color: color);
    }
    refresh();
  }

  void addPassageHighlight({
    required int sura,
    required int ayah,
    required String packId,
    required String targetType,
    required int startOffset,
    required int endOffset,
    required String excerpt,
    required String color,
  }) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.addPassageHighlight(
      sura: sura,
      ayah: ayah,
      packId: packId,
      targetType: targetType,
      startOffset: startOffset,
      endOffset: endOffset,
      excerpt: excerpt,
      color: color,
    );
    refresh();
  }

  void deletePassageHighlight(String id) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.deletePassageHighlight(id);
    refresh();
  }

  // --- Named Bookmarks & Favorites ---

  void saveNamedBookmark({
    String? id,
    required String title,
    required int sura,
    required int ayah,
    String? note,
  }) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.saveNamedBookmark(
      id: id,
      title: title,
      sura: sura,
      ayah: ayah,
      note: note,
    );
    refresh();
  }

  void deleteBookmark(String id) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return;
    repo.deleteBookmarkById(id);
    refresh();
  }

  bool toggleFavorite(int sura, int ayah) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return false;
    final added = repo.toggleFavorite(sura, ayah);
    refresh();
    return added;
  }

  // --- Export ---

  String buildExportContent({required bool asJson}) {
    final repo = ref.read(studyRepositoryProvider);
    if (repo == null) return '';
    return asJson ? repo.exportToJson() : repo.exportToMarkdown();
  }

  Future<File?> writeExportFile({required bool asJson}) async {
    final content = buildExportContent(asJson: asJson);
    if (content.isEmpty) return null;
    final dir = await getTemporaryDirectory();
    final ext = asJson ? 'json' : 'md';
    final fileName =
        'minevraquran_study_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(content);
    return file;
  }
}

final NotifierProvider<StudyController, StudyState> studyProvider =
    NotifierProvider<StudyController, StudyState>(StudyController.new);

/// Step 9 concrete implementation of [AyahNoteActionHandler] opening [NoteEditorSheet].
class StudyAyahNoteActionHandler implements AyahNoteActionHandler {
  const StudyAyahNoteActionHandler();

  @override
  Future<void> openNoteForAyah(BuildContext context, AyahRef ref) async {
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context);
    await showAppBottomSheet<void>(
      context: context,
      title: '${l10n.studyNoteTitle} (${ref.key})',
      builder: (BuildContext sheetContext) => NoteEditorSheet(
        sura: ref.sura,
        startAyah: ref.ayah,
      ),
    );
  }
}

/// Step 9 concrete implementation of [AyahTagActionHandler] opening [AyahTagPickerSheet].
class StudyAyahTagActionHandler implements AyahTagActionHandler {
  const StudyAyahTagActionHandler();

  @override
  Future<void> openTagsForAyah(BuildContext context, AyahRef ref) async {
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context);
    await showAppBottomSheet<void>(
      context: context,
      title: '${l10n.studyTagsAndCollections} (${ref.key})',
      builder: (BuildContext sheetContext) => AyahTagPickerSheet(
        sura: ref.sura,
        ayah: ref.ayah,
      ),
    );
  }
}
