import 'package:sqlite3/sqlite3.dart';

import 'pack_models.dart';
import 'pack_reader.dart';

/// Lists installed content packs from `user.db` and manages read-only [PackReader] instances.
class PackRegistry {
  PackRegistry(this._userDb);

  static const int maxSupportedSchemaVersion = 1;

  final Database _userDb;
  final Map<String, PackReader> _openReaders = <String, PackReader>{};

  List<InstalledPack> listAll({bool onlyEnabled = false}) {
    final where = onlyEnabled ? 'WHERE is_enabled = 1' : '';
    final rows = _userDb.select(
      '''
      SELECT pack_id, type, lang, title, author, version, schema_version,
             file_path, size_bytes, sha256, text_sha256, license, source,
             is_enabled, sort_order, installed_at, updated_at
      FROM installed_packs
      $where
      ORDER BY type ASC, sort_order ASC, title ASC
      ''',
    );
    return rows.map(_mapInstalledPack).toList(growable: false);
  }

  List<InstalledPack> listByType(
    PackType type, {
    String? lang,
    bool onlyEnabled = true,
  }) {
    final clauses = <String>['type = ?'];
    final args = <Object?>[type.wireValue];

    if (lang != null) {
      clauses.add('lang = ?');
      args.add(lang);
    }
    if (onlyEnabled) {
      clauses.add('is_enabled = 1');
    }

    final rows = _userDb.select(
      '''
      SELECT pack_id, type, lang, title, author, version, schema_version,
             file_path, size_bytes, sha256, text_sha256, license, source,
             is_enabled, sort_order, installed_at, updated_at
      FROM installed_packs
      WHERE ${clauses.join(' AND ')}
      ORDER BY sort_order ASC, title ASC
      ''',
      args,
    );
    return rows.map(_mapInstalledPack).toList(growable: false);
  }

  List<InstalledPack> listByLang(String lang, {bool onlyEnabled = true}) {
    final whereEnabled = onlyEnabled ? 'AND is_enabled = 1' : '';
    final rows = _userDb.select(
      '''
      SELECT pack_id, type, lang, title, author, version, schema_version,
             file_path, size_bytes, sha256, text_sha256, license, source,
             is_enabled, sort_order, installed_at, updated_at
      FROM installed_packs
      WHERE lang = ? $whereEnabled
      ORDER BY type ASC, sort_order ASC, title ASC
      ''',
      <Object?>[lang],
    );
    return rows.map(_mapInstalledPack).toList(growable: false);
  }

  InstalledPack? findById(String packId) {
    final rows = _userDb.select(
      '''
      SELECT pack_id, type, lang, title, author, version, schema_version,
             file_path, size_bytes, sha256, text_sha256, license, source,
             is_enabled, sort_order, installed_at, updated_at
      FROM installed_packs
      WHERE pack_id = ?
      LIMIT 1
      ''',
      <Object?>[packId],
    );
    if (rows.isEmpty) return null;
    return _mapInstalledPack(rows.first);
  }

  void registerPack(InstalledPack pack) {
    _userDb.execute(
      '''
      INSERT INTO installed_packs(
        pack_id, type, lang, title, author, version, schema_version,
        file_path, size_bytes, sha256, text_sha256, license, source,
        is_enabled, sort_order, installed_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(pack_id) DO UPDATE SET
        type = excluded.type,
        lang = excluded.lang,
        title = excluded.title,
        author = excluded.author,
        version = excluded.version,
        schema_version = excluded.schema_version,
        file_path = excluded.file_path,
        size_bytes = excluded.size_bytes,
        sha256 = excluded.sha256,
        text_sha256 = excluded.text_sha256,
        license = excluded.license,
        source = excluded.source,
        is_enabled = excluded.is_enabled,
        sort_order = excluded.sort_order,
        updated_at = excluded.updated_at
      ''',
      <Object?>[
        pack.packId,
        pack.type.wireValue,
        pack.lang,
        pack.title,
        pack.author,
        pack.version,
        pack.schemaVersion,
        pack.filePath,
        pack.sizeBytes,
        pack.sha256,
        pack.textSha256,
        pack.license,
        pack.source,
        pack.isEnabled ? 1 : 0,
        pack.sortOrder,
        pack.installedAt,
        pack.updatedAt,
      ],
    );
    closeReader(pack.packId);
  }

  void setEnabled(String packId, bool enabled) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _userDb.execute(
      'UPDATE installed_packs SET is_enabled = ?, updated_at = ? WHERE pack_id = ?',
      <Object?>[enabled ? 1 : 0, now, packId],
    );
  }

  /// Persists drag-and-drop source ordering for a list of pack IDs.
  void updateSortOrders(List<String> orderedPackIds) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _userDb.execute('BEGIN TRANSACTION');
    try {
      for (var i = 0; i < orderedPackIds.length; i++) {
        _userDb.execute(
          'UPDATE installed_packs SET sort_order = ?, updated_at = ? WHERE pack_id = ?',
          <Object?>[i, now, orderedPackIds[i]],
        );
      }
      _userDb.execute('COMMIT');
    } catch (_) {
      _userDb.execute('ROLLBACK');
      rethrow;
    }
  }

  void removeRecord(String packId) {
    closeReader(packId);
    _userDb.execute(
      'DELETE FROM installed_packs WHERE pack_id = ?',
      <Object?>[packId],
    );
  }

  /// Opens (or returns cached) read-only [PackReader] for [packId].
  /// Throws [UnsupportedPackSchemaException] without deleting the pack if
  /// `schema_version` exceeds [maxSupportedSchemaVersion].
  PackReader openReader(String packId) {
    final cached = _openReaders[packId];
    if (cached != null) return cached;

    final pack = findById(packId);
    if (pack == null) {
      throw StateError('Pack not registered in user.db: $packId');
    }

    if (pack.schemaVersion > maxSupportedSchemaVersion) {
      throw UnsupportedPackSchemaException(
        packId: pack.packId,
        packSchemaVersion: pack.schemaVersion,
        maxSupportedSchemaVersion: maxSupportedSchemaVersion,
      );
    }

    final reader = PackReader.openReadOnly(
      packId: pack.packId,
      filePath: pack.filePath,
      maxSupportedSchemaVersion: maxSupportedSchemaVersion,
    );
    _openReaders[packId] = reader;
    return reader;
  }

  void closeReader(String packId) {
    _openReaders.remove(packId)?.dispose();
  }

  void dispose() {
    for (final reader in _openReaders.values) {
      reader.dispose();
    }
    _openReaders.clear();
  }

  InstalledPack _mapInstalledPack(Row r) {
    return InstalledPack(
      packId: r['pack_id'] as String,
      type: PackType.fromWire(r['type'] as String),
      lang: r['lang'] as String,
      title: r['title'] as String,
      author: r['author'] as String?,
      version: r['version'] as String,
      schemaVersion: r['schema_version'] as int,
      filePath: r['file_path'] as String,
      sizeBytes: r['size_bytes'] as int,
      sha256: r['sha256'] as String,
      textSha256: r['text_sha256'] as String?,
      license: r['license'] as String,
      source: r['source'] as String,
      isEnabled: (r['is_enabled'] as int) == 1,
      sortOrder: r['sort_order'] as int,
      installedAt: r['installed_at'] as int,
      updatedAt: r['updated_at'] as int,
    );
  }
}
