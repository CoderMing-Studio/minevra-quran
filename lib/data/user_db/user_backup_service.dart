import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart';

/// Strategy applied when restoring a user backup into `user.db`.
enum BackupRestoreMode {
  /// Keeps existing local rows and inserts/updates records from the backup.
  merge,

  /// Clears user data tables (never touches `installed_packs`) and replaces
  /// them with the backup contents inside a single transaction.
  replace,
}

/// Lightweight manifest of a content pack that was installed when the backup was taken.
@immutable
class BackupPackManifestEntry {
  const BackupPackManifestEntry({
    required this.packId,
    required this.type,
    required this.lang,
    required this.title,
    required this.version,
    this.author,
    this.source,
    this.license,
  });

  final String packId;
  final String type;
  final String lang;
  final String title;
  final String version;
  final String? author;
  final String? source;
  final String? license;

  Map<String, Object?> toJson() => <String, Object?>{
        'pack_id': packId,
        'type': type,
        'lang': lang,
        'title': title,
        'version': version,
        'author': author,
        'source': source,
        'license': license,
      };

  static BackupPackManifestEntry fromJson(Map<String, Object?> map) {
    return BackupPackManifestEntry(
      packId: map['pack_id'] as String? ?? '',
      type: map['type'] as String? ?? 'unknown',
      lang: map['lang'] as String? ?? 'tr',
      title: map['title'] as String? ?? '',
      version: map['version'] as String? ?? '1.0.0',
      author: map['author'] as String?,
      source: map['source'] as String?,
      license: map['license'] as String?,
    );
  }
}

/// Summary returned after restoring a backup file into `user.db`.
@immutable
class BackupRestoreReport {
  const BackupRestoreReport({
    required this.mode,
    required this.restoredRowCounts,
    required this.missingPacks,
    required this.sourceSchemaVersion,
  });

  final BackupRestoreMode mode;
  final Map<String, int> restoredRowCounts;
  final List<BackupPackManifestEntry> missingPacks;
  final int sourceSchemaVersion;

  int get totalRestoredRows => restoredRowCounts.values.fold<int>(
        0,
        (int sum, int v) => sum + v,
      );
}

/// Exports and restores all user-owned data in `user.db` (settings, tracks,
/// reading progress, notes, tags, highlights, passage highlights, favorites,
/// bookmarks, collections, history, stats, memorization, searches) plus a
/// manifest of installed packs so clean installs can suggest re-downloading them.
class UserBackupService {
  const UserBackupService(this._db);

  final Database _db;

  static const int backupFormatVersion = 1;

  /// Ordered parent-before-child tables included in user backups.
  static const List<String> _userTables = <String>[
    'settings',
    'tracks',
    'reading_progress',
    'notes',
    'tags',
    'ayah_tags',
    'highlights',
    'passage_highlights',
    'favorites',
    'bookmarks',
    'collections',
    'collection_items',
    'history',
    'stats_daily',
    'memorization',
    'memorization_daily',
    'saved_searches',
    'recent_searches',
  ];

  /// Creates a portable JSON backup string of all user data and installed pack metadata.
  String exportToJsonString({DateTime? now}) {
    final createdAt = (now ?? DateTime.now().toUtc()).toIso8601String();
    final schemaVersion = _readSchemaVersion();
    final existingTables = _existingTables();

    final tablesPayload = <String, List<Map<String, Object?>>>{};
    for (final table in _userTables) {
      if (!existingTables.contains(table)) continue;
      final rows = _db.select('SELECT * FROM $table');
      tablesPayload[table] = rows
          .map((Row r) => Map<String, Object?>.from(r))
          .toList(growable: false);
    }

    final installedPacks = <Map<String, Object?>>[];
    if (existingTables.contains('installed_packs')) {
      final packRows = _db.select(
        '''
        SELECT pack_id, type, lang, title, author, version, license, source
        FROM installed_packs
        ORDER BY type ASC, sort_order ASC, pack_id ASC
        ''',
      );
      for (final r in packRows) {
        installedPacks.add(
          BackupPackManifestEntry(
            packId: r['pack_id'] as String,
            type: r['type'] as String,
            lang: r['lang'] as String,
            title: r['title'] as String,
            version: r['version'] as String,
            author: r['author'] as String?,
            source: r['source'] as String?,
            license: r['license'] as String?,
          ).toJson(),
        );
      }
    }

    final payload = <String, Object?>{
      'format': 'minevra-quran-backup',
      'format_version': backupFormatVersion,
      'created_at': createdAt,
      'user_db_schema_version': schemaVersion,
      'tables': tablesPayload,
      'installed_packs_manifest': installedPacks,
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Exports backup as gzip-compressed JSON bytes (`.json.gz`).
  List<int> exportToGzipBytes({DateTime? now}) {
    final jsonStr = exportToJsonString(now: now);
    return gzip.encode(utf8.encode(jsonStr));
  }

  /// Restores a backup from either plain UTF-8 JSON or gzip-compressed JSON bytes.
  BackupRestoreReport restoreFromBytes(
    List<int> bytes, {
    required BackupRestoreMode mode,
  }) {
    final bool isGzip =
        bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b;
    final jsonText =
        isGzip ? utf8.decode(gzip.decode(bytes)) : utf8.decode(bytes);
    return restoreFromJsonString(jsonText, mode: mode);
  }

  /// Restores a backup JSON string into `user.db` inside a single transaction.
  BackupRestoreReport restoreFromJsonString(
    String jsonText, {
    required BackupRestoreMode mode,
  }) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Invalid backup JSON root.');
    }
    if (decoded['format'] != 'minevra-quran-backup') {
      throw const FormatException('Unsupported backup format.');
    }

    final sourceSchemaVersion =
        (decoded['user_db_schema_version'] as int?) ?? 1;
    final rawTables = decoded['tables'];
    if (rawTables is! Map<String, Object?>) {
      throw const FormatException('Backup JSON missing "tables" object.');
    }

    final existingTables = _existingTables();
    final counts = <String, int>{};

    _db.execute('BEGIN IMMEDIATE;');
    try {
      if (mode == BackupRestoreMode.replace) {
        // Delete children before parents to satisfy foreign keys cleanly.
        for (final table in _userTables.reversed) {
          if (existingTables.contains(table)) {
            _db.execute('DELETE FROM $table');
          }
        }
      }

      for (final table in _userTables) {
        if (!existingTables.contains(table)) continue;
        final rawRows = rawTables[table];
        if (rawRows is! List<Object?>) continue;

        final validColumns = _tableColumns(table);
        var restored = 0;

        for (final item in rawRows) {
          if (item is! Map<String, Object?>) continue;
          final cols = <String>[];
          final vals = <Object?>[];
          for (final entry in item.entries) {
            if (validColumns.contains(entry.key)) {
              cols.add(entry.key);
              vals.add(entry.value);
            }
          }
          if (cols.isEmpty) continue;

          // In merge mode, preserve existing primary-key/unique rows cleanly
          // except settings where backup values can fill missing keys.
          final verb = mode == BackupRestoreMode.replace
              ? 'INSERT OR REPLACE'
              : 'INSERT OR IGNORE';
          final placeholders = List<String>.filled(cols.length, '?').join(', ');
          _db.execute(
            '$verb INTO $table (${cols.join(', ')}) VALUES ($placeholders)',
            vals,
          );
          restored++;
        }
        counts[table] = restored;
      }

      _db.execute('COMMIT;');
    } catch (_) {
      _db.execute('ROLLBACK;');
      rethrow;
    }

    final missingPacks = _computeMissingPacks(
      decoded['installed_packs_manifest'],
      existingTables,
    );

    return BackupRestoreReport(
      mode: mode,
      restoredRowCounts: counts,
      missingPacks: missingPacks,
      sourceSchemaVersion: sourceSchemaVersion,
    );
  }

  List<BackupPackManifestEntry> _computeMissingPacks(
    Object? rawManifest,
    Set<String> existingTables,
  ) {
    if (rawManifest is! List<Object?>) {
      return const <BackupPackManifestEntry>[];
    }
    final currentlyInstalled = <String>{};
    if (existingTables.contains('installed_packs')) {
      final rows = _db.select('SELECT pack_id FROM installed_packs');
      for (final r in rows) {
        currentlyInstalled.add(r['pack_id'] as String);
      }
    }

    final missing = <BackupPackManifestEntry>[];
    for (final item in rawManifest) {
      if (item is! Map<String, Object?>) continue;
      final entry = BackupPackManifestEntry.fromJson(item);
      if (entry.packId.isNotEmpty &&
          !currentlyInstalled.contains(entry.packId)) {
        missing.add(entry);
      }
    }
    return missing;
  }

  int _readSchemaVersion() {
    final rows = _db.select('PRAGMA user_version;');
    return rows.first.columnAt(0) as int;
  }

  Set<String> _existingTables() {
    final rows = _db.select(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    return rows.map((Row r) => r['name'] as String).toSet();
  }

  Set<String> _tableColumns(String table) {
    final rows = _db.select('PRAGMA table_info($table)');
    return rows.map((Row r) => r['name'] as String).toSet();
  }
}
