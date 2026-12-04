import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

import '../packs/pack_models.dart';
import '../packs/pack_registry.dart';

/// Thrown when a downloaded or imported pack fails integrity/schema checks.
class PackValidationException implements Exception {
  const PackValidationException(this.message);

  final String message;

  @override
  String toString() => 'PackValidationException: $message';
}

/// Verified metadata extracted from a validated SQLite pack file.
class ValidatedPackPayload {
  const ValidatedPackPayload({
    required this.packId,
    required this.type,
    required this.lang,
    required this.title,
    required this.author,
    required this.version,
    required this.schemaVersion,
    required this.license,
    required this.source,
    required this.sizeBytes,
    required this.sha256,
    this.textSha256,
  });

  final String packId;
  final PackType type;
  final String lang;
  final String title;
  final String author;
  final String version;
  final int schemaVersion;
  final String license;
  final String source;
  final int sizeBytes;
  final String sha256;
  final String? textSha256;
}

/// Performs CPU-heavy SHA-256 verification, gzip decompression, and SQLite
/// schema/integrity checks inside a background isolate (`Isolate.run`).
abstract final class PackInstallerWorker {
  static Future<ValidatedPackPayload> verifyExtractAndValidate({
    required String sourceFilePath,
    required String tempSqlitePath,
    required bool isGzipped,
    String? expectedArchiveSha256,
    String? expectedTextSha256,
    int maxSupportedSchemaVersion = PackRegistry.maxSupportedSchemaVersion,
  }) {
    return Isolate.run<ValidatedPackPayload>(
      () => _runSync(
        sourceFilePath: sourceFilePath,
        tempSqlitePath: tempSqlitePath,
        isGzipped: isGzipped,
        expectedArchiveSha256: expectedArchiveSha256,
        expectedTextSha256: expectedTextSha256,
        maxSupportedSchemaVersion: maxSupportedSchemaVersion,
      ),
    );
  }

  static ValidatedPackPayload _runSync({
    required String sourceFilePath,
    required String tempSqlitePath,
    required bool isGzipped,
    String? expectedArchiveSha256,
    String? expectedTextSha256,
    required int maxSupportedSchemaVersion,
  }) {
    final sourceFile = File(sourceFilePath);
    if (!sourceFile.existsSync()) {
      throw const PackValidationException('Source file does not exist.');
    }

    final rawSourceBytes = sourceFile.readAsBytesSync();
    final actualArchiveSha = sha256.convert(rawSourceBytes).toString();

    if (expectedArchiveSha256 != null &&
        expectedArchiveSha256.isNotEmpty &&
        actualArchiveSha.toLowerCase() != expectedArchiveSha256.toLowerCase()) {
      throw PackValidationException(
        'SHA-256 mismatch: expected $expectedArchiveSha256, got $actualArchiveSha.',
      );
    }

    final tempFile = File(tempSqlitePath);
    tempFile.parent.createSync(recursive: true);

    try {
      if (isGzipped) {
        final decoded = gzip.decode(rawSourceBytes);
        tempFile.writeAsBytesSync(decoded, flush: true);
      } else {
        sourceFile.copySync(tempSqlitePath);
      }
    } catch (e) {
      _safeDelete(tempFile);
      throw PackValidationException('Failed to extract gzip archive: $e');
    }

    final sqliteSize = tempFile.lengthSync();
    if (sqliteSize < 100) {
      _safeDelete(tempFile);
      throw const PackValidationException('File is too small to be a valid SQLite pack.');
    }

    Database? db;
    try {
      db = sqlite3.open(tempSqlitePath, mode: OpenMode.readOnly);

      final integrity = db.select('PRAGMA quick_check(1);');
      if (integrity.isEmpty || integrity.first.columnAt(0) != 'ok') {
        throw const PackValidationException('SQLite quick_check failed.');
      }

      final metaRows = db.select('SELECT key, value FROM meta;');
      final meta = <String, String>{};
      for (final row in metaRows) {
        meta[row['key'] as String] = row['value'] as String;
      }

      const requiredKeys = <String>[
        'pack_id',
        'type',
        'lang',
        'title',
        'version',
        'schema_version',
        'license',
        'source',
      ];
      for (final key in requiredKeys) {
        final value = meta[key]?.trim() ?? '';
        if (value.isEmpty) {
          throw PackValidationException("Pack meta table is missing '$key'.");
        }
      }

      final schemaVersion = int.tryParse(meta['schema_version']!) ?? 0;
      if (schemaVersion <= 0) {
        throw const PackValidationException('Invalid schema_version in pack meta.');
      }
      if (schemaVersion > maxSupportedSchemaVersion) {
        throw UnsupportedPackSchemaException(
          packId: meta['pack_id']!,
          packSchemaVersion: schemaVersion,
          maxSupportedSchemaVersion: maxSupportedSchemaVersion,
        );
      }

      final packType = PackType.fromWire(meta['type']!);
      _validateTablesForType(db, packType);

      String? verifiedTextSha = meta['text_sha256']?.trim();
      if (packType == PackType.quran) {
        final computedTextSha = _computeCanonicalQuranTextSha256(db);
        if (verifiedTextSha != null &&
            verifiedTextSha.isNotEmpty &&
            verifiedTextSha.toLowerCase() != computedTextSha.toLowerCase()) {
          throw const PackValidationException(
            'Quran pack internal text_sha256 verification failed.',
          );
        }
        if (expectedTextSha256 != null &&
            expectedTextSha256.isNotEmpty &&
            expectedTextSha256.toLowerCase() != computedTextSha.toLowerCase()) {
          throw const PackValidationException(
            'Quran pack catalog text_sha256 verification failed.',
          );
        }
        verifiedTextSha = computedTextSha;
      }

      return ValidatedPackPayload(
        packId: meta['pack_id']!.trim(),
        type: packType,
        lang: meta['lang']!.trim(),
        title: meta['title']!.trim(),
        author: meta['author']?.trim() ?? '',
        version: meta['version']!.trim(),
        schemaVersion: schemaVersion,
        license: meta['license']!.trim(),
        source: meta['source']!.trim(),
        sizeBytes: sqliteSize,
        sha256: actualArchiveSha,
        textSha256: verifiedTextSha,
      );
    } on PackValidationException {
      _safeDelete(tempFile);
      rethrow;
    } on UnsupportedPackSchemaException {
      _safeDelete(tempFile);
      rethrow;
    } catch (e) {
      _safeDelete(tempFile);
      throw PackValidationException('SQLite pack validation failed: $e');
    } finally {
      db?.dispose();
    }
  }

  static void _validateTablesForType(Database db, PackType type) {
    final tableRows = db.select(
      "SELECT name FROM sqlite_master WHERE type IN ('table', 'view')",
    );
    final tables = tableRows.map((Row r) => r['name'] as String).toSet();

    final requiredTables = switch (type) {
      PackType.quran => const <String>['suras', 'ayahs', 'ayahs_fts'],
      PackType.translation => const <String>['verses', 'footnotes', 'verses_fts'],
      PackType.tafsir => const <String>['blocks', 'blocks_fts'],
      PackType.words => const <String>['words', 'words_fts'],
      PackType.tajweed => const <String>['spans'],
      PackType.topics => const <String>['topics', 'topic_ayahs', 'topics_fts'],
      PackType.hadith => const <String>['collections', 'hadiths', 'hadiths_fts'],
      PackType.reference => const <String>['entries', 'entries_fts'],
      PackType.unknown => const <String>[],
    };

    for (final t in requiredTables) {
      if (!tables.contains(t)) {
        throw PackValidationException(
          "Pack of type '${type.wireValue}' is missing required table '$t'.",
        );
      }
    }
  }

  static String _computeCanonicalQuranTextSha256(Database db) {
    final rows = db.select(
      'SELECT sura, ayah, text_uthmani FROM ayahs ORDER BY sura ASC, ayah ASC',
    );
    if (rows.isEmpty) {
      throw const PackValidationException('Quran pack has no ayahs.');
    }
    final buffer = StringBuffer();
    for (final row in rows) {
      buffer.writeln('${row['sura']}:${row['ayah']}|${row['text_uthmani']}');
    }
    return sha256.convert(utf8.encode(buffer.toString())).toString();
  }

  static void _safeDelete(File file) {
    try {
      if (file.existsSync()) {
        file.deleteSync();
      }
    } catch (_) {
      // Best-effort cleanup.
    }
  }
}
