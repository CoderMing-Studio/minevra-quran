import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart';

@immutable
class RecentSearchRecord {
  const RecentSearchRecord({
    required this.id,
    required this.query,
    required this.searchedAt,
  });

  final int id;
  final String query;
  final int searchedAt;
}

@immutable
class SavedSearchRecord {
  const SavedSearchRecord({
    required this.id,
    required this.title,
    required this.query,
    required this.createdAt,
    this.filtersJson,
  });

  final String id;
  final String title;
  final String query;
  final String? filtersJson;
  final int createdAt;
}

/// Manages `recent_searches` and `saved_searches` tables in `user.db`.
class SearchRepository {
  const SearchRepository(this._db);

  final Database _db;

  List<RecentSearchRecord> listRecent({int limit = 15}) {
    final rows = _db.select(
      '''
      SELECT id, query, searched_at
      FROM recent_searches
      ORDER BY searched_at DESC, id DESC
      LIMIT ?
      ''',
      <Object?>[limit],
    );
    return rows
        .map(
          (Row r) => RecentSearchRecord(
            id: r['id'] as int,
            query: r['query'] as String,
            searchedAt: r['searched_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  void recordRecent(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    _db.execute(
      '''
      INSERT INTO recent_searches(query, searched_at)
      VALUES (?, ?)
      ON CONFLICT(query) DO UPDATE SET searched_at = excluded.searched_at
      ''',
      <Object?>[trimmed, now],
    );
  }

  void deleteRecent(String query) {
    _db.execute(
      'DELETE FROM recent_searches WHERE query = ?',
      <Object?>[query],
    );
  }

  void clearRecent() {
    _db.execute('DELETE FROM recent_searches');
  }

  List<SavedSearchRecord> listSaved({int limit = 50}) {
    final rows = _db.select(
      '''
      SELECT id, title, query, filters_json, created_at
      FROM saved_searches
      ORDER BY created_at DESC
      LIMIT ?
      ''',
      <Object?>[limit],
    );
    return rows
        .map(
          (Row r) => SavedSearchRecord(
            id: r['id'] as String,
            title: r['title'] as String,
            query: r['query'] as String,
            filtersJson: r['filters_json'] as String?,
            createdAt: r['created_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  SavedSearchRecord saveSearch({
    required String title,
    required String query,
    String? filtersJson,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'ss_${now}_${query.hashCode.abs()}';
    final cleanTitle = title.trim().isEmpty ? query.trim() : title.trim();
    final cleanQuery = query.trim();

    _db.execute(
      '''
      INSERT INTO saved_searches(id, title, query, filters_json, created_at)
      VALUES (?, ?, ?, ?, ?)
      ''',
      <Object?>[id, cleanTitle, cleanQuery, filtersJson, now],
    );

    return SavedSearchRecord(
      id: id,
      title: cleanTitle,
      query: cleanQuery,
      filtersJson: filtersJson,
      createdAt: now,
    );
  }

  void deleteSaved(String id) {
    _db.execute('DELETE FROM saved_searches WHERE id = ?', <Object?>[id]);
  }
}
