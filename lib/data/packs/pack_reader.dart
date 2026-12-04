import 'package:sqlite3/sqlite3.dart';

import 'pack_models.dart';

/// Read-only query wrapper around a single installed SQLite content pack.
class PackReader {
  PackReader._({
    required this.packId,
    required Database db,
  }) : _db = db;

  final String packId;
  final Database _db;
  bool _disposed = false;

  /// Opens a pack SQLite file strictly in read-only mode.
  static PackReader openReadOnly({
    required String packId,
    required String filePath,
    required int maxSupportedSchemaVersion,
  }) {
    final db = sqlite3.open(filePath, mode: OpenMode.readOnly);
    final reader = PackReader._(packId: packId, db: db);
    final meta = reader.readMeta();

    if (meta.schemaVersion > maxSupportedSchemaVersion) {
      reader.dispose();
      throw UnsupportedPackSchemaException(
        packId: packId,
        packSchemaVersion: meta.schemaVersion,
        maxSupportedSchemaVersion: maxSupportedSchemaVersion,
      );
    }

    return reader;
  }

  PackMeta readMeta() {
    final rows = _db.select('SELECT key, value FROM meta');
    final map = <String, String>{};
    for (final row in rows) {
      map[row['key'] as String] = row['value'] as String;
    }

    return PackMeta(
      packId: map['pack_id'] ?? packId,
      type: PackType.fromWire(map['type'] ?? ''),
      lang: map['lang'] ?? '',
      title: map['title'] ?? '',
      author: map['author'],
      version: map['version'] ?? '',
      schemaVersion: int.tryParse(map['schema_version'] ?? '') ?? 0,
      license: map['license'] ?? '',
      source: map['source'] ?? '',
      textSha256: map['text_sha256'],
    );
  }

  // --- Quran pack queries ---

  List<SuraInfo> getSuras() {
    final rows = _db.select(
      '''
      SELECT sura, name_ar, name_tr, name_en, name_translit,
             ayah_count, revelation_place, revelation_order, bismillah_pre
      FROM suras
      ORDER BY sura ASC
      ''',
    );
    return rows.map(_mapSura).toList(growable: false);
  }

  SuraInfo? getSura(int sura) {
    final rows = _db.select(
      '''
      SELECT sura, name_ar, name_tr, name_en, name_translit,
             ayah_count, revelation_place, revelation_order, bismillah_pre
      FROM suras
      WHERE sura = ?
      LIMIT 1
      ''',
      <Object?>[sura],
    );
    if (rows.isEmpty) return null;
    return _mapSura(rows.first);
  }

  List<AyahRecord> getAyahsBySura(int sura) {
    final rows = _db.select(
      '''
      SELECT sura, ayah, text_uthmani, text_simple, text_norm,
             page, juz, hizb_quarter, sajda
      FROM ayahs
      WHERE sura = ?
      ORDER BY ayah ASC
      ''',
      <Object?>[sura],
    );
    return rows.map(_mapAyah).toList(growable: false);
  }

  List<AyahRecord> getAyahsByPage(int page) {
    final rows = _db.select(
      '''
      SELECT sura, ayah, text_uthmani, text_simple, text_norm,
             page, juz, hizb_quarter, sajda
      FROM ayahs
      WHERE page = ?
      ORDER BY sura ASC, ayah ASC
      ''',
      <Object?>[page],
    );
    return rows.map(_mapAyah).toList(growable: false);
  }

  List<AyahRecord> getAyahsByJuz(int juz) {
    final rows = _db.select(
      '''
      SELECT sura, ayah, text_uthmani, text_simple, text_norm,
             page, juz, hizb_quarter, sajda
      FROM ayahs
      WHERE juz = ?
      ORDER BY sura ASC, ayah ASC
      ''',
      <Object?>[juz],
    );
    return rows.map(_mapAyah).toList(growable: false);
  }

  List<AyahRecord> searchAyahs(String normalizedQuery, {int limit = 50}) {
    final rows = _db.select(
      '''
      SELECT a.sura, a.ayah, a.text_uthmani, a.text_simple, a.text_norm,
             a.page, a.juz, a.hizb_quarter, a.sajda
      FROM ayahs_fts f
      JOIN ayahs a ON a.rowid = f.rowid
      WHERE ayahs_fts MATCH ?
      LIMIT ?
      ''',
      <Object?>[normalizedQuery, limit],
    );
    return rows.map(_mapAyah).toList(growable: false);
  }

  // --- Translation pack queries ---

  List<TranslationVerse> getTranslationBySura(int sura) {
    final rows = _db.select(
      '''
      SELECT sura, ayah, text, text_norm
      FROM verses
      WHERE sura = ?
      ORDER BY ayah ASC
      ''',
      <Object?>[sura],
    );
    return rows.map(_mapTranslation).toList(growable: false);
  }

  List<FootnoteRecord> getFootnotesByAyah(int sura, int ayah) {
    final rows = _db.select(
      '''
      SELECT id, sura, ayah, text
      FROM footnotes
      WHERE sura = ? AND ayah = ?
      ORDER BY id ASC
      ''',
      <Object?>[sura, ayah],
    );
    return rows
        .map(
          (Row r) => FootnoteRecord(
            id: r['id'] as String,
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
            text: r['text'] as String,
          ),
        )
        .toList(growable: false);
  }

  List<TranslationVerse> searchTranslation(
    String normalizedQuery, {
    int limit = 50,
  }) {
    final rows = _db.select(
      '''
      SELECT v.sura, v.ayah, v.text, v.text_norm
      FROM verses_fts f
      JOIN verses v ON v.rowid = f.rowid
      WHERE verses_fts MATCH ?
      LIMIT ?
      ''',
      <Object?>[normalizedQuery, limit],
    );
    return rows.map(_mapTranslation).toList(growable: false);
  }

  // --- Tafsir pack queries ---

  /// Returns all tafsir blocks covering `(sura, ayah)` via range overlap.
  List<TafsirBlock> getTafsirForAyah(int sura, int ayah) {
    final rows = _db.select(
      '''
      SELECT id, sura, start_ayah, end_ayah, text, text_norm
      FROM blocks
      WHERE sura = ? AND start_ayah <= ? AND end_ayah >= ?
      ORDER BY start_ayah ASC, id ASC
      ''',
      <Object?>[sura, ayah, ayah],
    );
    return rows.map(_mapTafsir).toList(growable: false);
  }

  List<TafsirBlock> getTafsirBySura(int sura) {
    final rows = _db.select(
      '''
      SELECT id, sura, start_ayah, end_ayah, text, text_norm
      FROM blocks
      WHERE sura = ?
      ORDER BY start_ayah ASC, id ASC
      ''',
      <Object?>[sura],
    );
    return rows.map(_mapTafsir).toList(growable: false);
  }

  List<TafsirBlock> searchTafsir(String normalizedQuery, {int limit = 50}) {
    final rows = _db.select(
      '''
      SELECT b.id, b.sura, b.start_ayah, b.end_ayah, b.text, b.text_norm
      FROM blocks_fts f
      JOIN blocks b ON b.rowid = f.rowid
      WHERE blocks_fts MATCH ?
      LIMIT ?
      ''',
      <Object?>[normalizedQuery, limit],
    );
    return rows.map(_mapTafsir).toList(growable: false);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _db.dispose();
  }

  SuraInfo _mapSura(Row r) {
    return SuraInfo(
      sura: r['sura'] as int,
      nameAr: r['name_ar'] as String,
      nameTr: r['name_tr'] as String,
      nameEn: r['name_en'] as String,
      nameTranslit: r['name_translit'] as String,
      ayahCount: r['ayah_count'] as int,
      revelationPlace: r['revelation_place'] as String,
      revelationOrder: r['revelation_order'] as int,
      bismillahPre: (r['bismillah_pre'] as int) == 1,
    );
  }

  AyahRecord _mapAyah(Row r) {
    return AyahRecord(
      sura: r['sura'] as int,
      ayah: r['ayah'] as int,
      textUthmani: r['text_uthmani'] as String,
      textSimple: r['text_simple'] as String,
      textNorm: r['text_norm'] as String,
      page: r['page'] as int,
      juz: r['juz'] as int,
      hizbQuarter: r['hizb_quarter'] as int,
      sajda: r['sajda'] as String?,
    );
  }

  TranslationVerse _mapTranslation(Row r) {
    return TranslationVerse(
      sura: r['sura'] as int,
      ayah: r['ayah'] as int,
      text: r['text'] as String,
      textNorm: r['text_norm'] as String,
    );
  }

  TafsirBlock _mapTafsir(Row r) {
    return TafsirBlock(
      id: r['id'] as int,
      sura: r['sura'] as int,
      startAyah: r['start_ayah'] as int,
      endAyah: r['end_ayah'] as int,
      text: r['text'] as String,
      textNorm: r['text_norm'] as String,
    );
  }
}
