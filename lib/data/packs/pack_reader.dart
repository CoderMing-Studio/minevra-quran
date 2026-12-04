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
  Set<String>? _ayahColumnsCache;
  Set<String>? _suraColumnsCache;
  Set<String>? _wordColumnsCache;
  Set<String>? _tablesCache;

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
      bismillahText: map['bismillah'],
    );
  }

  Set<String> _tableNames() {
    final cached = _tablesCache;
    if (cached != null) return cached;
    final rows = _db.select(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final set = rows.map((Row r) => r['name'] as String).toSet();
    _tablesCache = set;
    return set;
  }

  Set<String> _suraColumns() {
    final cached = _suraColumnsCache;
    if (cached != null) return cached;
    if (!_tableNames().contains('suras')) {
      _suraColumnsCache = <String>{};
      return _suraColumnsCache!;
    }
    final rows = _db.select('PRAGMA table_info(suras)');
    final set = rows.map((Row r) => r['name'] as String).toSet();
    _suraColumnsCache = set;
    return set;
  }

  String _suraSelectColumns() {
    final cols = _suraColumns();
    final parts = <String>[
      'sura',
      'name_ar',
      'name_tr',
      'name_en',
      'name_translit',
      'ayah_count',
      'revelation_place',
      'revelation_order',
      'bismillah_pre',
      if (cols.contains('themes')) 'themes',
      if (cols.contains('asbab_nuzul')) 'asbab_nuzul',
      if (cols.contains('summary')) 'summary',
    ];
    return parts.join(', ');
  }

  Set<String> _ayahColumns() {
    final cached = _ayahColumnsCache;
    if (cached != null) return cached;
    if (!_tableNames().contains('ayahs')) {
      _ayahColumnsCache = <String>{};
      return _ayahColumnsCache!;
    }
    final rows = _db.select('PRAGMA table_info(ayahs)');
    final set = rows.map((Row r) => r['name'] as String).toSet();
    _ayahColumnsCache = set;
    return set;
  }

  String _ayahSelectColumns({String alias = ''}) {
    final prefix = alias.isEmpty ? '' : '$alias.';
    final cols = _ayahColumns();
    final parts = <String>[
      '${prefix}sura',
      '${prefix}ayah',
      '${prefix}text_uthmani',
      '${prefix}text_simple',
      '${prefix}text_norm',
      '${prefix}page',
      '${prefix}juz',
      '${prefix}hizb_quarter',
      '${prefix}sajda',
      if (cols.contains('text_madani')) '${prefix}text_madani',
      if (cols.contains('text_indopak')) '${prefix}text_indopak',
    ];
    return parts.join(', ');
  }

  // --- Quran pack queries ---

  /// Returns script variants actually provided by this `quran` pack.
  List<ArabicScriptOption> getAvailableScripts() {
    final cols = _ayahColumns();
    final available = <ArabicScriptOption>[ArabicScriptOption.uthmani];
    if (cols.contains('text_simple')) {
      available.add(ArabicScriptOption.simple);
    }
    if (cols.contains('text_madani')) {
      available.add(ArabicScriptOption.madani);
    }
    if (cols.contains('text_indopak')) {
      available.add(ArabicScriptOption.indopak);
    }
    return available;
  }

  List<SuraInfo> getSuras({bool byRevelationOrder = false}) {
    final orderBy = byRevelationOrder
        ? 'revelation_order ASC, sura ASC'
        : 'sura ASC';
    final selectCols = _suraSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM suras
      ORDER BY $orderBy
      ''',
    );
    return rows.map(_mapSura).toList(growable: false);
  }

  SuraInfo? getSura(int sura) {
    final selectCols = _suraSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM suras
      WHERE sura = ?
      LIMIT 1
      ''',
      <Object?>[sura],
    );
    if (rows.isEmpty) return null;
    return _mapSura(rows.first);
  }

  List<AyahRecord> getAyahRange(int sura, int startAyah, int endAyah) {
    final selectCols = _ayahSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM ayahs
      WHERE sura = ? AND ayah >= ? AND ayah <= ?
      ORDER BY ayah ASC
      ''',
      <Object?>[sura, startAyah, endAyah],
    );
    return rows.map(_mapAyah).toList(growable: false);
  }

  AyahRecord? getAyah(int sura, int ayah) {
    final selectCols = _ayahSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM ayahs
      WHERE sura = ? AND ayah = ?
      LIMIT 1
      ''',
      <Object?>[sura, ayah],
    );
    if (rows.isEmpty) return null;
    return _mapAyah(rows.first);
  }

  List<AyahRecord> getAyahsBySura(int sura) {
    final selectCols = _ayahSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM ayahs
      WHERE sura = ?
      ORDER BY ayah ASC
      ''',
      <Object?>[sura],
    );
    return rows.map(_mapAyah).toList(growable: false);
  }

  List<AyahRecord> getAyahsByPage(int page) {
    final selectCols = _ayahSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM ayahs
      WHERE page = ?
      ORDER BY sura ASC, ayah ASC
      ''',
      <Object?>[page],
    );
    return rows.map(_mapAyah).toList(growable: false);
  }

  List<AyahRecord> getAyahsByJuz(int juz) {
    final selectCols = _ayahSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM ayahs
      WHERE juz = ?
      ORDER BY sura ASC, ayah ASC
      ''',
      <Object?>[juz],
    );
    return rows.map(_mapAyah).toList(growable: false);
  }

  List<int> getAvailablePages() {
    final rows = _db.select(
      'SELECT DISTINCT page FROM ayahs ORDER BY page ASC',
    );
    return rows.map((Row r) => r['page'] as int).toList(growable: false);
  }

  List<PageSummary> getPageSummaries() {
    final rows = _db.select(
      '''
      SELECT page, sura, ayah, juz
      FROM ayahs
      ORDER BY page ASC, sura ASC, ayah ASC
      ''',
    );
    final result = <PageSummary>[];
    int? lastPage;
    for (final row in rows) {
      final page = row['page'] as int;
      if (page == lastPage) continue;
      lastPage = page;
      result.add(
        PageSummary(
          page: page,
          firstSura: row['sura'] as int,
          firstAyah: row['ayah'] as int,
          juz: row['juz'] as int,
        ),
      );
    }
    return result;
  }

  List<JuzStart> getJuzStarts() {
    final rows = _db.select(
      '''
      SELECT juz, sura, ayah, page
      FROM ayahs
      ORDER BY juz ASC, sura ASC, ayah ASC
      ''',
    );
    final result = <JuzStart>[];
    int? lastJuz;
    for (final row in rows) {
      final juz = row['juz'] as int;
      if (juz == lastJuz) continue;
      lastJuz = juz;
      result.add(
        JuzStart(
          juz: juz,
          sura: row['sura'] as int,
          ayah: row['ayah'] as int,
          page: row['page'] as int,
        ),
      );
    }
    return result;
  }

  List<HizbStart> getHizbStarts() {
    final rows = _db.select(
      '''
      SELECT hizb_quarter, sura, ayah, page, juz
      FROM ayahs
      ORDER BY hizb_quarter ASC, sura ASC, ayah ASC
      ''',
    );
    final result = <HizbStart>[];
    int? lastQuarter;
    for (final row in rows) {
      final quarter = row['hizb_quarter'] as int;
      if (quarter == lastQuarter) continue;
      lastQuarter = quarter;
      result.add(
        HizbStart(
          hizbQuarter: quarter,
          sura: row['sura'] as int,
          ayah: row['ayah'] as int,
          page: row['page'] as int,
          juz: row['juz'] as int,
        ),
      );
    }
    return result;
  }

  int getTotalAyahCount() {
    final rows = _db.select('SELECT COUNT(*) AS cnt FROM ayahs');
    if (rows.isEmpty) return 0;
    return rows.first['cnt'] as int;
  }

  AyahRecord? getAyahAtOffset(int offset) {
    if (offset < 0) return null;
    final selectCols = _ayahSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM ayahs
      ORDER BY sura ASC, ayah ASC
      LIMIT 1 OFFSET ?
      ''',
      <Object?>[offset],
    );
    if (rows.isEmpty) return null;
    return _mapAyah(rows.first);
  }

  /// Reads optional `daily_picks` table if provided by the pack.
  List<DailyPickRecord> getDailyPicks() {
    if (!_tableNames().contains('daily_picks')) {
      return const <DailyPickRecord>[];
    }
    final colRows = _db.select('PRAGMA table_info(daily_picks)');
    final cols = colRows.map((Row r) => r['name'] as String).toSet();
    if (!cols.contains('sura') || !cols.contains('ayah')) {
      return const <DailyPickRecord>[];
    }
    final hasDay = cols.contains('day_of_year');
    final hasNote = cols.contains('note');
    final selectParts = <String>[
      'sura',
      'ayah',
      if (hasDay) 'day_of_year',
      if (hasNote) 'note',
    ];
    final rows = _db.select(
      'SELECT ${selectParts.join(', ')} FROM daily_picks '
      'ORDER BY ${hasDay ? 'day_of_year ASC, ' : ''}sura ASC, ayah ASC',
    );
    return rows
        .map(
          (Row r) => DailyPickRecord(
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
            dayOfYear: hasDay ? r['day_of_year'] as int? : null,
            note: hasNote ? r['note'] as String? : null,
          ),
        )
        .toList(growable: false);
  }

  List<AyahRecord> searchAyahs(String normalizedQuery, {int limit = 50}) {
    final selectCols = _ayahSelectColumns(alias: 'a');
    final rows = _db.select(
      '''
      SELECT $selectCols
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

  TranslationVerse? getTranslationVerse(int sura, int ayah) {
    final rows = _db.select(
      '''
      SELECT sura, ayah, text, text_norm
      FROM verses
      WHERE sura = ? AND ayah = ?
      LIMIT 1
      ''',
      <Object?>[sura, ayah],
    );
    if (rows.isEmpty) return null;
    return _mapTranslation(rows.first);
  }

  FootnoteRecord? getFootnoteById(String id) {
    if (!_tableNames().contains('footnotes')) return null;
    final rows = _db.select(
      '''
      SELECT id, sura, ayah, text
      FROM footnotes
      WHERE id = ?
      LIMIT 1
      ''',
      <Object?>[id],
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return FootnoteRecord(
      id: r['id'] as String,
      sura: r['sura'] as int,
      ayah: r['ayah'] as int,
      text: r['text'] as String,
    );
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

  // --- Topics pack queries ---

  List<TopicRecord> getTopics({String? parentId}) {
    if (!_tableNames().contains('topics')) return const <TopicRecord>[];
    final rows = parentId == null
        ? _db.select(
            '''
            SELECT id, parent_id, title, title_norm, description
            FROM topics
            WHERE parent_id IS NULL OR parent_id = ''
            ORDER BY title ASC
            ''',
          )
        : _db.select(
            '''
            SELECT id, parent_id, title, title_norm, description
            FROM topics
            WHERE parent_id = ?
            ORDER BY title ASC
            ''',
            <Object?>[parentId],
          );
    return rows.map(_mapTopic).toList(growable: false);
  }

  List<TopicRecord> getAllTopics() {
    if (!_tableNames().contains('topics')) return const <TopicRecord>[];
    final rows = _db.select(
      '''
      SELECT id, parent_id, title, title_norm, description
      FROM topics
      ORDER BY title ASC
      ''',
    );
    return rows.map(_mapTopic).toList(growable: false);
  }

  List<TopicAyahRange> getTopicAyahs(String topicId) {
    if (!_tableNames().contains('topic_ayahs')) {
      return const <TopicAyahRange>[];
    }
    final rows = _db.select(
      '''
      SELECT topic_id, sura, start_ayah, end_ayah
      FROM topic_ayahs
      WHERE topic_id = ?
      ORDER BY sura ASC, start_ayah ASC
      ''',
      <Object?>[topicId],
    );
    return rows
        .map(
          (Row r) => TopicAyahRange(
            topicId: r['topic_id'] as String,
            sura: r['sura'] as int,
            startAyah: r['start_ayah'] as int,
            endAyah: r['end_ayah'] as int,
          ),
        )
        .toList(growable: false);
  }

  List<TopicRecord> searchTopics(String normalizedQuery, {int limit = 50}) {
    if (!_tableNames().contains('topics_fts')) return const <TopicRecord>[];
    final rows = _db.select(
      '''
      SELECT t.id, t.parent_id, t.title, t.title_norm, t.description
      FROM topics_fts f
      JOIN topics t ON t.rowid = f.rowid
      WHERE topics_fts MATCH ?
      LIMIT ?
      ''',
      <Object?>[normalizedQuery, limit],
    );
    return rows.map(_mapTopic).toList(growable: false);
  }

  // --- Words pack queries ---

  Set<String> _wordColumns() {
    final cached = _wordColumnsCache;
    if (cached != null) return cached;
    if (!_tableNames().contains('words')) {
      _wordColumnsCache = <String>{};
      return _wordColumnsCache!;
    }
    final rows = _db.select('PRAGMA table_info(words)');
    final set = rows.map((Row r) => r['name'] as String).toSet();
    _wordColumnsCache = set;
    return set;
  }

  String _wordSelectColumns({String alias = ''}) {
    final prefix = alias.isEmpty ? '' : '$alias.';
    final cols = _wordColumns();
    final parts = <String>[
      '${prefix}sura',
      '${prefix}ayah',
      '${prefix}position',
      '${prefix}text_ar',
      '${prefix}text_norm',
      '${prefix}transliteration',
      '${prefix}lemma',
      '${prefix}root',
      '${prefix}pos',
      '${prefix}gloss',
      '${prefix}gloss_norm',
      if (cols.contains('context_meaning')) '${prefix}context_meaning',
      if (cols.contains('verb_form')) '${prefix}verb_form',
      if (cols.contains('pronoun_note')) '${prefix}pronoun_note',
      if (cols.contains('morphology')) '${prefix}morphology',
      if (cols.contains('irab')) '${prefix}irab',
    ];
    return parts.join(', ');
  }

  List<WordRecord> getWordsBySura(int sura) {
    if (!_tableNames().contains('words')) return const <WordRecord>[];
    final selectCols = _wordSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM words
      WHERE sura = ?
      ORDER BY ayah ASC, position ASC
      ''',
      <Object?>[sura],
    );
    return rows.map(_mapWord).toList(growable: false);
  }

  List<WordRecord> getWordsByAyah(int sura, int ayah) {
    if (!_tableNames().contains('words')) return const <WordRecord>[];
    final selectCols = _wordSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM words
      WHERE sura = ? AND ayah = ?
      ORDER BY position ASC
      ''',
      <Object?>[sura, ayah],
    );
    return rows.map(_mapWord).toList(growable: false);
  }

  List<WordRecord> getWordsByRoot(String root, {int limit = 500}) {
    if (!_tableNames().contains('words')) return const <WordRecord>[];
    final selectCols = _wordSelectColumns();
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM words
      WHERE root = ?
      ORDER BY sura ASC, ayah ASC, position ASC
      LIMIT ?
      ''',
      <Object?>[root, limit],
    );
    return rows.map(_mapWord).toList(growable: false);
  }

  List<WordRecord> searchWords(String normalizedQuery, {int limit = 50}) {
    if (!_tableNames().contains('words_fts')) return const <WordRecord>[];
    final selectCols = _wordSelectColumns(alias: 'w');
    final rows = _db.select(
      '''
      SELECT $selectCols
      FROM words_fts f
      JOIN words w ON w.rowid = f.rowid
      WHERE words_fts MATCH ?
      ORDER BY w.sura ASC, w.ayah ASC, w.position ASC
      LIMIT ?
      ''',
      <Object?>[normalizedQuery, limit],
    );
    return rows.map(_mapWord).toList(growable: false);
  }

  // --- Tajweed pack queries ---

  List<TajweedSpan> getTajweedBySura(int sura) {
    if (!_tableNames().contains('spans')) return const <TajweedSpan>[];
    final rows = _db.select(
      '''
      SELECT sura, ayah, start_offset, end_offset, rule
      FROM spans
      WHERE sura = ?
      ORDER BY ayah ASC, start_offset ASC
      ''',
      <Object?>[sura],
    );
    return rows
        .map(
          (Row r) => TajweedSpan(
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
            startOffset: r['start_offset'] as int,
            endOffset: r['end_offset'] as int,
            rule: r['rule'] as String,
          ),
        )
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Hadith pack queries (`type = hadith`)
  // ---------------------------------------------------------------------------

  List<HadithCollectionRecord> getHadithCollections() {
    if (!_tableNames().contains('collections')) {
      return const <HadithCollectionRecord>[];
    }
    final rows = _db.select(
      'SELECT id, title, author FROM collections ORDER BY title ASC',
    );
    return rows
        .map(
          (Row r) => HadithCollectionRecord(
            id: r['id'] as String,
            title: r['title'] as String,
            author: _nonEmpty(r['author']),
          ),
        )
        .toList(growable: false);
  }

  List<HadithRecord> getHadiths({
    String? collectionId,
    int limit = 200,
    String? packTitle,
    String? source,
  }) {
    if (!_tableNames().contains('hadiths')) return const <HadithRecord>[];
    final hasCollections = _tableNames().contains('collections');
    final joinSql = hasCollections
        ? 'LEFT JOIN collections c ON c.id = h.collection_id'
        : '';
    final colTitleSel = hasCollections
        ? 'c.title AS collection_title'
        : 'NULL AS collection_title';
    final whereSql = collectionId != null ? 'WHERE h.collection_id = ?' : '';
    final args = <Object?>[
      if (collectionId != null) collectionId,
      limit,
    ];
    final rows = _db.select(
      '''
      SELECT h.id, h.collection_id, $colTitleSel,
             h.book_no, h.hadith_no, h.grade, h.text_ar, h.text, h.text_norm
      FROM hadiths h
      $joinSql
      $whereSql
      ORDER BY h.collection_id ASC, h.hadith_no ASC, h.id ASC
      LIMIT ?
      ''',
      args,
    );
    return rows
        .map((Row r) => _mapHadith(r, packTitle: packTitle, source: source))
        .toList(growable: false);
  }

  HadithRecord? getHadithById(
    String id, {
    String? packTitle,
    String? source,
  }) {
    if (!_tableNames().contains('hadiths')) return null;
    final hasCollections = _tableNames().contains('collections');
    final joinSql = hasCollections
        ? 'LEFT JOIN collections c ON c.id = h.collection_id'
        : '';
    final colTitleSel = hasCollections
        ? 'c.title AS collection_title'
        : 'NULL AS collection_title';
    final rows = _db.select(
      '''
      SELECT h.id, h.collection_id, $colTitleSel,
             h.book_no, h.hadith_no, h.grade, h.text_ar, h.text, h.text_norm
      FROM hadiths h
      $joinSql
      WHERE h.id = ?
      LIMIT 1
      ''',
      <Object?>[id],
    );
    if (rows.isEmpty) return null;
    return _mapHadith(rows.first, packTitle: packTitle, source: source);
  }

  List<HadithRecord> getHadithsByAyah(
    int sura,
    int ayah, {
    String? packTitle,
    String? source,
  }) {
    final tables = _tableNames();
    if (!tables.contains('hadiths') || !tables.contains('hadith_ayahs')) {
      return const <HadithRecord>[];
    }
    final hasCollections = tables.contains('collections');
    final joinSql = hasCollections
        ? 'LEFT JOIN collections c ON c.id = h.collection_id'
        : '';
    final colTitleSel = hasCollections
        ? 'c.title AS collection_title'
        : 'NULL AS collection_title';
    final rows = _db.select(
      '''
      SELECT h.id, h.collection_id, $colTitleSel,
             h.book_no, h.hadith_no, h.grade, h.text_ar, h.text, h.text_norm
      FROM hadith_ayahs ha
      JOIN hadiths h ON h.id = ha.hadith_id
      $joinSql
      WHERE ha.sura = ? AND ha.ayah = ?
      ORDER BY h.collection_id ASC, h.hadith_no ASC, h.id ASC
      ''',
      <Object?>[sura, ayah],
    );
    return rows
        .map((Row r) => _mapHadith(r, packTitle: packTitle, source: source))
        .toList(growable: false);
  }

  Map<int, List<HadithRecord>> getHadithsBySura(
    int sura, {
    String? packTitle,
    String? source,
  }) {
    final tables = _tableNames();
    if (!tables.contains('hadiths') || !tables.contains('hadith_ayahs')) {
      return const <int, List<HadithRecord>>{};
    }
    final hasCollections = tables.contains('collections');
    final joinSql = hasCollections
        ? 'LEFT JOIN collections c ON c.id = h.collection_id'
        : '';
    final colTitleSel = hasCollections
        ? 'c.title AS collection_title'
        : 'NULL AS collection_title';
    final rows = _db.select(
      '''
      SELECT ha.ayah AS linked_ayah,
             h.id, h.collection_id, $colTitleSel,
             h.book_no, h.hadith_no, h.grade, h.text_ar, h.text, h.text_norm
      FROM hadith_ayahs ha
      JOIN hadiths h ON h.id = ha.hadith_id
      $joinSql
      WHERE ha.sura = ?
      ORDER BY ha.ayah ASC, h.collection_id ASC, h.hadith_no ASC, h.id ASC
      ''',
      <Object?>[sura],
    );
    final result = <int, List<HadithRecord>>{};
    for (final r in rows) {
      final ayah = r['linked_ayah'] as int;
      result
          .putIfAbsent(ayah, () => <HadithRecord>[])
          .add(_mapHadith(r, packTitle: packTitle, source: source));
    }
    return result;
  }

  List<AyahLinkRecord> getHadithAyahLinks(String hadithId) {
    if (!_tableNames().contains('hadith_ayahs')) {
      return const <AyahLinkRecord>[];
    }
    final rows = _db.select(
      '''
      SELECT sura, ayah
      FROM hadith_ayahs
      WHERE hadith_id = ?
      ORDER BY sura ASC, ayah ASC
      ''',
      <Object?>[hadithId],
    );
    return rows
        .map(
          (Row r) => AyahLinkRecord(
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
          ),
        )
        .toList(growable: false);
  }

  List<HadithRecord> searchHadiths(
    String normalizedQuery, {
    int limit = 50,
    String? packTitle,
    String? source,
  }) {
    final trimmed = normalizedQuery.trim();
    final tables = _tableNames();
    if (trimmed.isEmpty ||
        !tables.contains('hadiths') ||
        !tables.contains('hadiths_fts')) {
      return const <HadithRecord>[];
    }
    final hasCollections = tables.contains('collections');
    final joinSql = hasCollections
        ? 'LEFT JOIN collections c ON c.id = h.collection_id'
        : '';
    final colTitleSel = hasCollections
        ? 'c.title AS collection_title'
        : 'NULL AS collection_title';
    final rows = _db.select(
      '''
      SELECT h.id, h.collection_id, $colTitleSel,
             h.book_no, h.hadith_no, h.grade, h.text_ar, h.text, h.text_norm
      FROM hadiths_fts f
      JOIN hadiths h ON h.rowid = f.rowid
      $joinSql
      WHERE hadiths_fts MATCH ?
      ORDER BY h.collection_id ASC, h.hadith_no ASC
      LIMIT ?
      ''',
      <Object?>[trimmed, limit],
    );
    return rows
        .map((Row r) => _mapHadith(r, packTitle: packTitle, source: source))
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Reference pack queries (`type = reference`)
  // ---------------------------------------------------------------------------

  List<ReferenceEntryRecord> getReferenceEntries({
    ReferenceCategory? category,
    int limit = 500,
    String? packTitle,
    String? source,
  }) {
    if (!_tableNames().contains('entries')) {
      return const <ReferenceEntryRecord>[];
    }
    final whereSql = category != null ? 'WHERE category = ?' : '';
    final args = <Object?>[
      if (category != null) category.wireValue,
      limit,
    ];
    final rows = _db.select(
      '''
      SELECT id, category, title, title_norm, summary, body_md, body_norm
      FROM entries
      $whereSql
      ORDER BY category ASC, title ASC
      LIMIT ?
      ''',
      args,
    );
    return rows
        .map(
          (Row r) =>
              _mapReferenceEntry(r, packTitle: packTitle, source: source),
        )
        .toList(growable: false);
  }

  ReferenceEntryRecord? getReferenceEntryById(
    String id, {
    String? packTitle,
    String? source,
  }) {
    if (!_tableNames().contains('entries')) return null;
    final rows = _db.select(
      '''
      SELECT id, category, title, title_norm, summary, body_md, body_norm
      FROM entries
      WHERE id = ?
      LIMIT 1
      ''',
      <Object?>[id],
    );
    if (rows.isEmpty) return null;
    return _mapReferenceEntry(rows.first, packTitle: packTitle, source: source);
  }

  List<AyahLinkRecord> getReferenceEntryAyahs(String entryId) {
    if (!_tableNames().contains('entry_ayahs')) {
      return const <AyahLinkRecord>[];
    }
    final rows = _db.select(
      '''
      SELECT sura, ayah
      FROM entry_ayahs
      WHERE entry_id = ?
      ORDER BY sura ASC, ayah ASC
      ''',
      <Object?>[entryId],
    );
    return rows
        .map(
          (Row r) => AyahLinkRecord(
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
          ),
        )
        .toList(growable: false);
  }

  List<ReferenceTermTarget> getReferenceTermTargets() {
    if (!_tableNames().contains('entries')) {
      return const <ReferenceTermTarget>[];
    }
    final rows = _db.select(
      'SELECT id, category, title, title_norm FROM entries ORDER BY LENGTH(title) DESC',
    );
    return rows
        .map(
          (Row r) => ReferenceTermTarget(
            packId: packId,
            entryId: r['id'] as String,
            category: ReferenceCategory.fromWire(r['category'] as String?),
            title: r['title'] as String,
            titleNorm: r['title_norm'] as String,
          ),
        )
        .toList(growable: false);
  }

  List<ReferenceEntryRecord> searchReferenceEntries(
    String normalizedQuery, {
    int limit = 50,
    String? packTitle,
    String? source,
  }) {
    final trimmed = normalizedQuery.trim();
    final tables = _tableNames();
    if (trimmed.isEmpty ||
        !tables.contains('entries') ||
        !tables.contains('entries_fts')) {
      return const <ReferenceEntryRecord>[];
    }
    final rows = _db.select(
      '''
      SELECT e.id, e.category, e.title, e.title_norm, e.summary, e.body_md, e.body_norm
      FROM entries_fts f
      JOIN entries e ON e.rowid = f.rowid
      WHERE entries_fts MATCH ?
      ORDER BY e.category ASC, e.title ASC
      LIMIT ?
      ''',
      <Object?>[trimmed, limit],
    );
    return rows
        .map(
          (Row r) =>
              _mapReferenceEntry(r, packTitle: packTitle, source: source),
        )
        .toList(growable: false);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _db.dispose();
  }

  SuraInfo _mapSura(Row r) {
    final cols = _suraColumns();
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
      themes: cols.contains('themes') ? r['themes'] as String? : null,
      asbabNuzul:
          cols.contains('asbab_nuzul') ? r['asbab_nuzul'] as String? : null,
      summary: cols.contains('summary') ? r['summary'] as String? : null,
    );
  }

  AyahRecord _mapAyah(Row r) {
    final cols = _ayahColumns();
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
      textMadani: cols.contains('text_madani') ? r['text_madani'] as String? : null,
      textIndopak:
          cols.contains('text_indopak') ? r['text_indopak'] as String? : null,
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

  TopicRecord _mapTopic(Row r) {
    final parent = r['parent_id'] as String?;
    return TopicRecord(
      id: r['id'] as String,
      parentId: (parent == null || parent.isEmpty) ? null : parent,
      title: r['title'] as String,
      titleNorm: r['title_norm'] as String,
      description: r['description'] as String?,
    );
  }

  String? _nonEmpty(Object? raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  WordRecord _mapWord(Row r) {
    final cols = _wordColumns();
    return WordRecord(
      sura: r['sura'] as int,
      ayah: r['ayah'] as int,
      position: r['position'] as int,
      textAr: r['text_ar'] as String,
      textNorm: r['text_norm'] as String,
      transliteration: _nonEmpty(r['transliteration']),
      lemma: _nonEmpty(r['lemma']),
      root: _nonEmpty(r['root']),
      pos: _nonEmpty(r['pos']),
      gloss: r['gloss'] as String,
      glossNorm: r['gloss_norm'] as String,
      contextMeaning:
          cols.contains('context_meaning') ? _nonEmpty(r['context_meaning']) : null,
      verbForm: cols.contains('verb_form') ? _nonEmpty(r['verb_form']) : null,
      pronounNote:
          cols.contains('pronoun_note') ? _nonEmpty(r['pronoun_note']) : null,
      morphology:
          cols.contains('morphology') ? _nonEmpty(r['morphology']) : null,
      irab: cols.contains('irab') ? _nonEmpty(r['irab']) : null,
    );
  }

  HadithRecord _mapHadith(
    Row r, {
    String? packTitle,
    String? source,
  }) {
    return HadithRecord(
      id: r['id'] as String,
      collectionId: r['collection_id'] as String,
      collectionTitle: _nonEmpty(r['collection_title']),
      bookNo: _nonEmpty(r['book_no']),
      hadithNo: _nonEmpty(r['hadith_no']),
      grade: _nonEmpty(r['grade']),
      textAr: _nonEmpty(r['text_ar']),
      text: r['text'] as String,
      textNorm: r['text_norm'] as String,
      packId: packId,
      packTitle: packTitle,
      source: source,
    );
  }

  ReferenceEntryRecord _mapReferenceEntry(
    Row r, {
    String? packTitle,
    String? source,
  }) {
    return ReferenceEntryRecord(
      id: r['id'] as String,
      category: ReferenceCategory.fromWire(r['category'] as String?),
      title: r['title'] as String,
      titleNorm: r['title_norm'] as String,
      summary: _nonEmpty(r['summary']),
      bodyMd: r['body_md'] as String,
      bodyNorm: r['body_norm'] as String,
      packId: packId,
      packTitle: packTitle,
      source: source,
    );
  }
}
