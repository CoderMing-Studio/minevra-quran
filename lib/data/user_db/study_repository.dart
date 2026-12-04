import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart';

import 'reading_repository.dart';

@immutable
class StudyNote {
  const StudyNote({
    required this.id,
    required this.sura,
    required this.startAyah,
    required this.endAyah,
    required this.bodyMd,
    required this.createdAt,
    required this.updatedAt,
    this.title,
    this.sourcePackId,
    this.tafsirBlockId,
  });

  final String id;
  final int sura;
  final int startAyah;
  final int endAyah;
  final String? title;
  final String bodyMd;
  final String? sourcePackId;
  final int? tafsirBlockId;
  final int createdAt;
  final int updatedAt;

  String get referenceLabel =>
      startAyah == endAyah ? '$sura:$startAyah' : '$sura:$startAyah-$endAyah';

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'sura': sura,
        'start_ayah': startAyah,
        'end_ayah': endAyah,
        'title': title,
        'body_md': bodyMd,
        'source_pack_id': sourcePackId,
        'tafsir_block_id': tafsirBlockId,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

@immutable
class StudyTag {
  const StudyTag({
    required this.id,
    required this.name,
    required this.createdAt,
    this.color,
    this.usageCount = 0,
  });

  final String id;
  final String name;
  final String? color;
  final int createdAt;
  final int usageCount;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'color': color,
        'created_at': createdAt,
        'usage_count': usageCount,
      };
}

@immutable
class TaggedAyahRecord {
  const TaggedAyahRecord({
    required this.sura,
    required this.ayah,
    required this.tagId,
    required this.tagName,
    required this.createdAt,
  });

  final int sura;
  final int ayah;
  final String tagId;
  final String tagName;
  final int createdAt;

  String get referenceLabel => '$sura:$ayah';

  Map<String, Object?> toJson() => <String, Object?>{
        'sura': sura,
        'ayah': ayah,
        'tag_id': tagId,
        'tag_name': tagName,
        'created_at': createdAt,
      };
}

@immutable
class StudyCollection {
  const StudyCollection({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.itemCount = 0,
  });

  final String id;
  final String title;
  final String? description;
  final int createdAt;
  final int updatedAt;
  final int itemCount;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'title': title,
        'description': description,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

@immutable
class StudyCollectionItem {
  const StudyCollectionItem({
    required this.id,
    required this.collectionId,
    required this.sura,
    required this.startAyah,
    required this.endAyah,
    required this.sortOrder,
    required this.createdAt,
    this.note,
  });

  final int id;
  final String collectionId;
  final int sura;
  final int startAyah;
  final int endAyah;
  final int sortOrder;
  final String? note;
  final int createdAt;

  String get referenceLabel =>
      startAyah == endAyah ? '$sura:$startAyah' : '$sura:$startAyah-$endAyah';

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'collection_id': collectionId,
        'sura': sura,
        'start_ayah': startAyah,
        'end_ayah': endAyah,
        'sort_order': sortOrder,
        'note': note,
        'created_at': createdAt,
      };
}

@immutable
class AyahHighlightRecord {
  const AyahHighlightRecord({
    required this.id,
    required this.sura,
    required this.ayah,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final int sura;
  final int ayah;
  final String color;
  final int createdAt;
  final int updatedAt;

  String get key => '$sura:$ayah';

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'sura': sura,
        'ayah': ayah,
        'color': color,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

@immutable
class PassageHighlightRecord {
  const PassageHighlightRecord({
    required this.id,
    required this.sura,
    required this.ayah,
    required this.packId,
    required this.targetType,
    required this.startOffset,
    required this.endOffset,
    required this.excerpt,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final int sura;
  final int ayah;
  final String packId;
  final String targetType; // 'translation' | 'tafsir'
  final int startOffset;
  final int endOffset;
  final String excerpt;
  final String color;
  final int createdAt;
  final int updatedAt;

  String get referenceLabel => '$sura:$ayah';

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'sura': sura,
        'ayah': ayah,
        'pack_id': packId,
        'target_type': targetType,
        'start_offset': startOffset,
        'end_offset': endOffset,
        'excerpt': excerpt,
        'color': color,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

@immutable
class FavoriteAyahRecord {
  const FavoriteAyahRecord({
    required this.sura,
    required this.ayah,
    required this.createdAt,
  });

  final int sura;
  final int ayah;
  final int createdAt;

  String get key => '$sura:$ayah';

  Map<String, Object?> toJson() => <String, Object?>{
        'sura': sura,
        'ayah': ayah,
        'created_at': createdAt,
      };
}

@immutable
class HistoryEntryRecord {
  const HistoryEntryRecord({
    required this.id,
    required this.sura,
    required this.ayah,
    required this.visitedAt,
    this.page,
  });

  final int id;
  final int sura;
  final int ayah;
  final int? page;
  final int visitedAt;

  String get referenceLabel => '$sura:$ayah';
}

@immutable
class DailyStatPoint {
  const DailyStatPoint({
    required this.dayKey,
    required this.shortLabel,
    required this.ayahsRead,
  });

  final String dayKey;
  final String shortLabel;
  final int ayahsRead;
}

@immutable
class StudyStats {
  const StudyStats({
    this.todayAyahs = 0,
    this.weekAyahs = 0,
    this.monthAyahs = 0,
    this.distinctPagesRead = 0,
    this.completedJuzCount = 0,
    this.dailyTargetAyahs = ReadingRepository.defaultDailyTargetAyahs,
    this.currentStreakDays = 0,
    this.last7Days = const <DailyStatPoint>[],
  });

  final int todayAyahs;
  final int weekAyahs;
  final int monthAyahs;
  final int distinctPagesRead;
  final int completedJuzCount;
  final int dailyTargetAyahs;
  final int currentStreakDays;
  final List<DailyStatPoint> last7Days;

  double get todayGoalRatio => dailyTargetAyahs <= 0
      ? 0
      : (todayAyahs / dailyTargetAyahs).clamp(0.0, 1.0);
}

/// Manages personal study workspace data in `user.db`:
/// Markdown notes, flexible tags, collections, ayah & passage highlights,
/// named bookmarks, favorites, reading history, stats/streak, and JSON/MD export.
class StudyRepository {
  const StudyRepository(this._db);

  final Database _db;

  // --- Notes ---

  List<StudyNote> listNotes({
    int? sura,
    int? ayah,
    String? query,
    int limit = 200,
  }) {
    final clauses = <String>[];
    final args = <Object?>[];

    if (sura != null) {
      clauses.add('sura = ?');
      args.add(sura);
    }
    if (ayah != null) {
      clauses.add('start_ayah <= ? AND end_ayah >= ?');
      args.add(ayah);
      args.add(ayah);
    }
    if (query != null && query.trim().isNotEmpty) {
      final like = '%${query.trim()}%';
      clauses.add('(COALESCE(title, '') LIKE ? OR body_md LIKE ?)');
      args.add(like);
      args.add(like);
    }

    final where = clauses.isEmpty ? '' : 'WHERE ${clauses.join(' AND ')}';
    args.add(limit);

    final rows = _db.select(
      '''
      SELECT id, sura, start_ayah, end_ayah, title, body_md,
             source_pack_id, tafsir_block_id, created_at, updated_at
      FROM notes
      $where
      ORDER BY updated_at DESC
      LIMIT ?
      ''',
      args,
    );
    return rows.map(_mapNote).toList(growable: false);
  }

  StudyNote saveNote({
    String? id,
    required int sura,
    required int startAyah,
    int? endAyah,
    String? title,
    required String bodyMd,
    String? sourcePackId,
    int? tafsirBlockId,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final cleanBody = bodyMd.trim();
    final cleanTitle =
        (title == null || title.trim().isEmpty) ? null : title.trim();
    final resolvedEnd =
        (endAyah != null && endAyah >= startAyah) ? endAyah : startAyah;

    if (id != null && id.isNotEmpty) {
      _db.execute(
        '''
        UPDATE notes
        SET title = ?, body_md = ?, start_ayah = ?, end_ayah = ?,
            source_pack_id = ?, tafsir_block_id = ?, updated_at = ?
        WHERE id = ?
        ''',
        <Object?>[
          cleanTitle,
          cleanBody,
          startAyah,
          resolvedEnd,
          sourcePackId,
          tafsirBlockId,
          now,
          id,
        ],
      );
      return StudyNote(
        id: id,
        sura: sura,
        startAyah: startAyah,
        endAyah: resolvedEnd,
        title: cleanTitle,
        bodyMd: cleanBody,
        sourcePackId: sourcePackId,
        tafsirBlockId: tafsirBlockId,
        createdAt: now,
        updatedAt: now,
      );
    }

    final newId = 'note_${now}_${sura}_${startAyah}_${cleanBody.hashCode.abs()}';
    _db.execute(
      '''
      INSERT INTO notes(
        id, sura, start_ayah, end_ayah, title, body_md,
        source_pack_id, tafsir_block_id, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      <Object?>[
        newId,
        sura,
        startAyah,
        resolvedEnd,
        cleanTitle,
        cleanBody,
        sourcePackId,
        tafsirBlockId,
        now,
        now,
      ],
    );

    final dayKey = ReadingRepository.formatDayKey(DateTime.now());
    _db.execute(
      '''
      INSERT INTO stats_daily(day, ayahs_read, seconds_spent, notes_created, updated_at)
      VALUES (?, 0, 0, 1, ?)
      ON CONFLICT(day) DO UPDATE SET
        notes_created = stats_daily.notes_created + 1,
        updated_at = excluded.updated_at
      ''',
      <Object?>[dayKey, now],
    );

    return StudyNote(
      id: newId,
      sura: sura,
      startAyah: startAyah,
      endAyah: resolvedEnd,
      title: cleanTitle,
      bodyMd: cleanBody,
      sourcePackId: sourcePackId,
      tafsirBlockId: tafsirBlockId,
      createdAt: now,
      updatedAt: now,
    );
  }

  void deleteNote(String id) {
    _db.execute('DELETE FROM notes WHERE id = ?', <Object?>[id]);
  }

  // --- Tags ---

  List<StudyTag> listTags() {
    final rows = _db.select(
      '''
      SELECT t.id, t.name, t.color, t.created_at,
             (SELECT COUNT(*) FROM ayah_tags at WHERE at.tag_id = t.id) AS usage_count
      FROM tags t
      ORDER BY usage_count DESC, t.name ASC
      ''',
    );
    return rows
        .map(
          (Row r) => StudyTag(
            id: r['id'] as String,
            name: r['name'] as String,
            color: r['color'] as String?,
            createdAt: r['created_at'] as int,
            usageCount: r['usage_count'] as int,
          ),
        )
        .toList(growable: false);
  }

  StudyTag createOrGetTag(String rawName, {String? color}) {
    final normalized = rawName.trim().replaceFirst(RegExp(r'^#+'), '').trim();
    final existing = _db.select(
      'SELECT id, name, color, created_at FROM tags WHERE LOWER(name) = LOWER(?) LIMIT 1',
      <Object?>[normalized],
    );
    if (existing.isNotEmpty) {
      final r = existing.first;
      return StudyTag(
        id: r['id'] as String,
        name: r['name'] as String,
        color: r['color'] as String?,
        createdAt: r['created_at'] as int,
      );
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'tag_${now}_${normalized.hashCode.abs()}';
    _db.execute(
      'INSERT INTO tags(id, name, color, created_at) VALUES (?, ?, ?, ?)',
      <Object?>[id, normalized, color, now],
    );
    return StudyTag(id: id, name: normalized, color: color, createdAt: now);
  }

  void deleteTag(String tagId) {
    _db.execute('DELETE FROM tags WHERE id = ?', <Object?>[tagId]);
  }

  Set<String> getTagIdsForAyah(int sura, int ayah) {
    final rows = _db.select(
      'SELECT tag_id FROM ayah_tags WHERE sura = ? AND ayah = ?',
      <Object?>[sura, ayah],
    );
    return rows.map((Row r) => r['tag_id'] as String).toSet();
  }

  bool toggleAyahTag({
    required int sura,
    required int ayah,
    required String tagId,
  }) {
    final existing = _db.select(
      'SELECT 1 FROM ayah_tags WHERE sura = ? AND ayah = ? AND tag_id = ? LIMIT 1',
      <Object?>[sura, ayah, tagId],
    );
    if (existing.isNotEmpty) {
      _db.execute(
        'DELETE FROM ayah_tags WHERE sura = ? AND ayah = ? AND tag_id = ?',
        <Object?>[sura, ayah, tagId],
      );
      return false;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    _db.execute(
      'INSERT INTO ayah_tags(sura, ayah, tag_id, created_at) VALUES (?, ?, ?, ?)',
      <Object?>[sura, ayah, tagId, now],
    );
    return true;
  }

  List<TaggedAyahRecord> listTaggedAyahs({String? tagId}) {
    final where = tagId != null ? 'WHERE at.tag_id = ?' : '';
    final args = tagId != null ? <Object?>[tagId] : const <Object?>[];
    final rows = _db.select(
      '''
      SELECT at.sura, at.ayah, at.tag_id, t.name AS tag_name, at.created_at
      FROM ayah_tags at
      JOIN tags t ON t.id = at.tag_id
      $where
      ORDER BY at.sura ASC, at.ayah ASC, t.name ASC
      ''',
      args,
    );
    return rows
        .map(
          (Row r) => TaggedAyahRecord(
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
            tagId: r['tag_id'] as String,
            tagName: r['tag_name'] as String,
            createdAt: r['created_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  // --- Collections ---

  List<StudyCollection> listCollections() {
    final rows = _db.select(
      '''
      SELECT c.id, c.title, c.description, c.created_at, c.updated_at,
             (SELECT COUNT(*) FROM collection_items ci WHERE ci.collection_id = c.id) AS item_count
      FROM collections c
      ORDER BY c.updated_at DESC
      ''',
    );
    return rows
        .map(
          (Row r) => StudyCollection(
            id: r['id'] as String,
            title: r['title'] as String,
            description: r['description'] as String?,
            createdAt: r['created_at'] as int,
            updatedAt: r['updated_at'] as int,
            itemCount: r['item_count'] as int,
          ),
        )
        .toList(growable: false);
  }

  StudyCollection createCollection(String title, {String? description}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final cleanTitle = title.trim();
    final id = 'col_${now}_${cleanTitle.hashCode.abs()}';
    _db.execute(
      '''
      INSERT INTO collections(id, title, description, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?)
      ''',
      <Object?>[id, cleanTitle, description?.trim(), now, now],
    );
    return StudyCollection(
      id: id,
      title: cleanTitle,
      description: description?.trim(),
      createdAt: now,
      updatedAt: now,
    );
  }

  void deleteCollection(String id) {
    _db.execute('DELETE FROM collections WHERE id = ?', <Object?>[id]);
  }

  List<StudyCollectionItem> listCollectionItems(String collectionId) {
    final rows = _db.select(
      '''
      SELECT id, collection_id, sura, start_ayah, end_ayah, sort_order, note, created_at
      FROM collection_items
      WHERE collection_id = ?
      ORDER BY sort_order ASC, id ASC
      ''',
      <Object?>[collectionId],
    );
    return rows
        .map(
          (Row r) => StudyCollectionItem(
            id: r['id'] as int,
            collectionId: r['collection_id'] as String,
            sura: r['sura'] as int,
            startAyah: r['start_ayah'] as int,
            endAyah: r['end_ayah'] as int,
            sortOrder: r['sort_order'] as int,
            note: r['note'] as String?,
            createdAt: r['created_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  void addCollectionItem({
    required String collectionId,
    required int sura,
    required int startAyah,
    int? endAyah,
    String? note,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final resolvedEnd =
        (endAyah != null && endAyah >= startAyah) ? endAyah : startAyah;
    _db.execute(
      '''
      INSERT INTO collection_items(
        collection_id, sura, start_ayah, end_ayah, sort_order, note, created_at
      ) VALUES (?, ?, ?, ?, 0, ?, ?)
      ''',
      <Object?>[collectionId, sura, startAyah, resolvedEnd, note?.trim(), now],
    );
    _db.execute(
      'UPDATE collections SET updated_at = ? WHERE id = ?',
      <Object?>[now, collectionId],
    );
  }

  void removeCollectionItem(int itemId) {
    _db.execute('DELETE FROM collection_items WHERE id = ?', <Object?>[itemId]);
  }

  // --- Ayah & Passage Highlights ---

  List<AyahHighlightRecord> listAyahHighlights() {
    final rows = _db.select(
      '''
      SELECT id, sura, ayah, color, created_at, updated_at
      FROM highlights
      ORDER BY updated_at DESC
      ''',
    );
    return rows
        .map(
          (Row r) => AyahHighlightRecord(
            id: r['id'] as String,
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
            color: r['color'] as String,
            createdAt: r['created_at'] as int,
            updatedAt: r['updated_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  void setAyahHighlight({
    required int sura,
    required int ayah,
    required String color,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'hl_${sura}_$ayah';
    _db.execute(
      '''
      INSERT INTO highlights(id, sura, ayah, color, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?)
      ON CONFLICT(sura, ayah) DO UPDATE SET
        color = excluded.color,
        updated_at = excluded.updated_at
      ''',
      <Object?>[id, sura, ayah, color, now, now],
    );
  }

  void removeAyahHighlight(int sura, int ayah) {
    _db.execute(
      'DELETE FROM highlights WHERE sura = ? AND ayah = ?',
      <Object?>[sura, ayah],
    );
  }

  List<PassageHighlightRecord> listPassageHighlights({int? sura}) {
    final where = sura != null ? 'WHERE sura = ?' : '';
    final args = sura != null ? <Object?>[sura] : const <Object?>[];
    final rows = _db.select(
      '''
      SELECT id, sura, ayah, pack_id, target_type, start_offset, end_offset,
             excerpt, color, created_at, updated_at
      FROM passage_highlights
      $where
      ORDER BY updated_at DESC
      ''',
      args,
    );
    return rows
        .map(
          (Row r) => PassageHighlightRecord(
            id: r['id'] as String,
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
            packId: r['pack_id'] as String,
            targetType: r['target_type'] as String,
            startOffset: r['start_offset'] as int,
            endOffset: r['end_offset'] as int,
            excerpt: r['excerpt'] as String,
            color: r['color'] as String,
            createdAt: r['created_at'] as int,
            updatedAt: r['updated_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  PassageHighlightRecord addPassageHighlight({
    required int sura,
    required int ayah,
    required String packId,
    required String targetType,
    required int startOffset,
    required int endOffset,
    required String excerpt,
    required String color,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'phl_${now}_${sura}_${ayah}_${startOffset}_$endOffset';
    _db.execute(
      '''
      INSERT INTO passage_highlights(
        id, sura, ayah, pack_id, target_type, start_offset, end_offset,
        excerpt, color, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      <Object?>[
        id,
        sura,
        ayah,
        packId,
        targetType,
        startOffset,
        endOffset,
        excerpt,
        color,
        now,
        now,
      ],
    );
    return PassageHighlightRecord(
      id: id,
      sura: sura,
      ayah: ayah,
      packId: packId,
      targetType: targetType,
      startOffset: startOffset,
      endOffset: endOffset,
      excerpt: excerpt,
      color: color,
      createdAt: now,
      updatedAt: now,
    );
  }

  void deletePassageHighlight(String id) {
    _db.execute('DELETE FROM passage_highlights WHERE id = ?', <Object?>[id]);
  }

  // --- Named Bookmarks & Favorites ---

  List<BookmarkItem> listBookmarks({int limit = 100}) {
    return ReadingRepository(_db).listBookmarks(limit: limit);
  }

  BookmarkItem saveNamedBookmark({
    String? id,
    required String title,
    required int sura,
    required int ayah,
    String? note,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final cleanTitle =
        title.trim().isEmpty ? '$sura:$ayah' : title.trim();
    if (id != null && id.isNotEmpty) {
      _db.execute(
        '''
        UPDATE bookmarks
        SET title = ?, note = ?, updated_at = ?
        WHERE id = ?
        ''',
        <Object?>[cleanTitle, note?.trim(), now, id],
      );
      return BookmarkItem(
        id: id,
        title: cleanTitle,
        sura: sura,
        ayah: ayah,
        note: note?.trim(),
        createdAt: now,
        updatedAt: now,
      );
    }

    final newId = 'bm_${sura}_${ayah}_$now';
    _db.execute(
      '''
      INSERT INTO bookmarks(id, title, sura, ayah, note, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?)
      ''',
      <Object?>[newId, cleanTitle, sura, ayah, note?.trim(), now, now],
    );
    return BookmarkItem(
      id: newId,
      title: cleanTitle,
      sura: sura,
      ayah: ayah,
      note: note?.trim(),
      createdAt: now,
      updatedAt: now,
    );
  }

  void deleteBookmarkById(String id) {
    _db.execute('DELETE FROM bookmarks WHERE id = ?', <Object?>[id]);
  }

  List<FavoriteAyahRecord> listFavorites() {
    final rows = _db.select(
      'SELECT sura, ayah, created_at FROM favorites ORDER BY created_at DESC',
    );
    return rows
        .map(
          (Row r) => FavoriteAyahRecord(
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
            createdAt: r['created_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  bool toggleFavorite(int sura, int ayah) {
    final existing = _db.select(
      'SELECT 1 FROM favorites WHERE sura = ? AND ayah = ? LIMIT 1',
      <Object?>[sura, ayah],
    );
    if (existing.isNotEmpty) {
      _db.execute(
        'DELETE FROM favorites WHERE sura = ? AND ayah = ?',
        <Object?>[sura, ayah],
      );
      return false;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    _db.execute(
      'INSERT INTO favorites(sura, ayah, created_at) VALUES (?, ?, ?)',
      <Object?>[sura, ayah, now],
    );
    return true;
  }

  // --- History & Statistics ---

  List<HistoryEntryRecord> listHistory({int limit = 50}) {
    final rows = _db.select(
      '''
      SELECT id, sura, ayah, page, visited_at
      FROM history
      ORDER BY visited_at DESC, id DESC
      LIMIT ?
      ''',
      <Object?>[limit],
    );
    return rows
        .map(
          (Row r) => HistoryEntryRecord(
            id: r['id'] as int,
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
            page: r['page'] as int?,
            visitedAt: r['visited_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  StudyStats computeStats({DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = ReadingRepository.formatDayKey(today);
    final weekStartKey = ReadingRepository.formatDayKey(
      today.subtract(const Duration(days: 6)),
    );
    final monthStartKey = ReadingRepository.formatDayKey(
      today.subtract(const Duration(days: 29)),
    );

    final dailyRows = _db.select(
      'SELECT day, ayahs_read FROM stats_daily ORDER BY day DESC',
    );
    final byDay = <String, int>{};
    for (final r in dailyRows) {
      byDay[r['day'] as String] = r['ayahs_read'] as int;
    }

    final todayAyahs = byDay[todayKey] ?? 0;
    var weekAyahs = 0;
    var monthAyahs = 0;
    for (final entry in byDay.entries) {
      if (entry.key.compareTo(weekStartKey) >= 0 &&
          entry.key.compareTo(todayKey) <= 0) {
        weekAyahs += entry.value;
      }
      if (entry.key.compareTo(monthStartKey) >= 0 &&
          entry.key.compareTo(todayKey) <= 0) {
        monthAyahs += entry.value;
      }
    }

    // Streak: consecutive days with ayahs_read > 0 ending today (or yesterday).
    var streak = 0;
    var cursor = todayAyahs > 0
        ? today
        : today.subtract(const Duration(days: 1));
    while (true) {
      final key = ReadingRepository.formatDayKey(cursor);
      if ((byDay[key] ?? 0) > 0) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    final last7Days = <DailyStatPoint>[];
    for (var i = 6; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final key = ReadingRepository.formatDayKey(d);
      final label = '${d.day}/${d.month}';
      last7Days.add(
        DailyStatPoint(
          dayKey: key,
          shortLabel: label,
          ayahsRead: byDay[key] ?? 0,
        ),
      );
    }

    final pageRows = _db.select(
      'SELECT COUNT(DISTINCT page) AS cnt FROM reading_progress WHERE page IS NOT NULL',
    );
    final distinctPages =
        pageRows.isEmpty ? 0 : (pageRows.first['cnt'] as int? ?? 0);

    final juzRows = _db.select(
      'SELECT COUNT(DISTINCT juz) AS cnt FROM reading_progress WHERE juz IS NOT NULL',
    );
    final juzCount =
        juzRows.isEmpty ? 0 : (juzRows.first['cnt'] as int? ?? 0);

    final dailyTarget = ReadingRepository(_db).getDailyTargetAyahs();

    return StudyStats(
      todayAyahs: todayAyahs,
      weekAyahs: weekAyahs,
      monthAyahs: monthAyahs,
      distinctPagesRead: distinctPages,
      completedJuzCount: juzCount,
      dailyTargetAyahs: dailyTarget,
      currentStreakDays: streak,
      last7Days: last7Days,
    );
  }

  // --- Export (JSON & Markdown) ---

  String exportToJson() {
    final notes = listNotes(limit: 10000);
    final tags = listTags();
    final taggedAyahs = listTaggedAyahs();
    final ayahHighlights = listAyahHighlights();
    final passageHighlights = listPassageHighlights();
    final bookmarks = listBookmarks(limit: 10000);
    final favorites = listFavorites();
    final collections = listCollections();

    final collectionsPayload = <Map<String, Object?>>[];
    for (final col in collections) {
      final items = listCollectionItems(col.id);
      collectionsPayload.add(<String, Object?>{
        ...col.toJson(),
        'items': items.map((StudyCollectionItem i) => i.toJson()).toList(),
      });
    }

    final payload = <String, Object?>{
      'schema': 'minevraquran-study-export-v1',
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'notes': notes.map((StudyNote n) => n.toJson()).toList(),
      'tags': tags.map((StudyTag t) => t.toJson()).toList(),
      'tagged_ayahs':
          taggedAyahs.map((TaggedAyahRecord a) => a.toJson()).toList(),
      'highlights':
          ayahHighlights.map((AyahHighlightRecord h) => h.toJson()).toList(),
      'passage_highlights': passageHighlights
          .map((PassageHighlightRecord h) => h.toJson())
          .toList(),
      'bookmarks': bookmarks
          .map(
            (BookmarkItem b) => <String, Object?>{
              'id': b.id,
              'title': b.title,
              'sura': b.sura,
              'ayah': b.ayah,
              'note': b.note,
              'created_at': b.createdAt,
              'updated_at': b.updatedAt,
            },
          )
          .toList(),
      'favorites':
          favorites.map((FavoriteAyahRecord f) => f.toJson()).toList(),
      'collections': collectionsPayload,
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  String exportToMarkdown() {
    final notes = listNotes(limit: 10000);
    final taggedAyahs = listTaggedAyahs();
    final ayahHighlights = listAyahHighlights();
    final passageHighlights = listPassageHighlights();
    final bookmarks = listBookmarks(limit: 10000);
    final favorites = listFavorites();
    final collections = listCollections();

    final buf = StringBuffer()
      ..writeln('# Study Workspace Export')
      ..writeln()
      ..writeln('Exported at: ${DateTime.now().toUtc().toIso8601String()}')
      ..writeln();

    if (notes.isNotEmpty) {
      buf.writeln('## Notes');
      for (final n in notes) {
        final heading = (n.title != null && n.title!.isNotEmpty)
            ? '${n.referenceLabel} — ${n.title}'
            : n.referenceLabel;
        buf
          ..writeln()
          ..writeln('### $heading')
          ..writeln(n.bodyMd);
      }
      buf.writeln();
    }

    if (ayahHighlights.isNotEmpty || passageHighlights.isNotEmpty) {
      buf.writeln('## Highlights');
      for (final h in ayahHighlights) {
        buf.writeln('- **${h.key}** (`${h.color}`)');
      }
      for (final ph in passageHighlights) {
        buf.writeln(
          '- **${ph.referenceLabel}** (`${ph.color}`, ${ph.targetType}): "${ph.excerpt}"',
        );
      }
      buf.writeln();
    }

    if (taggedAyahs.isNotEmpty) {
      buf.writeln('## Tagged Ayahs');
      for (final t in taggedAyahs) {
        buf.writeln('- **${t.referenceLabel}** `#${t.tagName}`');
      }
      buf.writeln();
    }

    if (bookmarks.isNotEmpty) {
      buf.writeln('## Bookmarks');
      for (final b in bookmarks) {
        buf.writeln('- **${b.sura}:${b.ayah}** — ${b.title}');
      }
      buf.writeln();
    }

    if (favorites.isNotEmpty) {
      buf.writeln('## Favorites');
      for (final f in favorites) {
        buf.writeln('- ${f.key}');
      }
      buf.writeln();
    }

    if (collections.isNotEmpty) {
      buf.writeln('## Collections');
      for (final col in collections) {
        buf.writeln('### ${col.title}');
        final items = listCollectionItems(col.id);
        for (final item in items) {
          buf.writeln('- ${item.referenceLabel}');
        }
      }
      buf.writeln();
    }

    return buf.toString();
  }

  StudyNote _mapNote(Row r) {
    return StudyNote(
      id: r['id'] as String,
      sura: r['sura'] as int,
      startAyah: r['start_ayah'] as int,
      endAyah: r['end_ayah'] as int,
      title: r['title'] as String?,
      bodyMd: r['body_md'] as String,
      sourcePackId: r['source_pack_id'] as String?,
      tafsirBlockId: r['tafsir_block_id'] as int?,
      createdAt: r['created_at'] as int,
      updatedAt: r['updated_at'] as int,
    );
  }
}
