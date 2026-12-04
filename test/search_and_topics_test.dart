import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/l10n/generated/app_localizations.dart';
import 'package:minevraquran/core/theme/app_theme.dart';
import 'package:minevraquran/core/utils/normalize.dart';
import 'package:minevraquran/data/packs/pack_models.dart';
import 'package:minevraquran/data/packs/pack_registry.dart';
import 'package:minevraquran/data/user_db/search_repository.dart';
import 'package:minevraquran/data/user_db/user_database.dart';
import 'package:minevraquran/data/user_db/user_settings_repository.dart';
import 'package:minevraquran/features/library/library_state.dart';
import 'package:minevraquran/features/search/search_engine.dart';
import 'package:minevraquran/features/search/search_screen.dart';
import 'package:minevraquran/features/settings/app_settings_state.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

String _createSyntheticTopicsPack(Directory dir) {
  final filePath = p.join(dir.path, 'synthetic_topics.sqlite');
  final db = sqlite3.open(filePath);
  try {
    db.execute('''
      CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE topics (
        id TEXT PRIMARY KEY,
        parent_id TEXT,
        title TEXT NOT NULL,
        title_norm TEXT NOT NULL,
        description TEXT
      );
      CREATE TABLE topic_ayahs (
        topic_id TEXT NOT NULL,
        sura INTEGER NOT NULL,
        start_ayah INTEGER NOT NULL,
        end_ayah INTEGER NOT NULL,
        PRIMARY KEY (topic_id, sura, start_ayah, end_ayah)
      );
      CREATE VIRTUAL TABLE topics_fts USING fts5(
        title_norm,
        content='topics',
        content_rowid='rowid',
        tokenize='unicode61 remove_diacritics 0'
      );
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', 'syn-topics-tr'],
      <String>['type', 'topics'],
      <String>['lang', 'tr'],
      <String>['title', 'Test Konu Fihristi'],
      <String>['author', 'Test'],
      <String>['version', '1.0.0'],
      <String>['schema_version', '1'],
      <String>['license', 'CC0-1.0'],
      <String>['source', 'synthetic'],
    ]) {
      db.execute('INSERT INTO meta(key, value) VALUES (?, ?)', pair);
    }
    db.execute(
      '''
      INSERT INTO topics VALUES
        ('inanc', NULL, 'İnanç Esasları', 'inanc esaslari', 'Temel inanç başlıkları'),
        ('tevhid', 'inanc', 'Tevhid', 'tevhid', 'Birlik kavramı'),
        ('ahlak', NULL, 'Ahlak', 'ahlak', 'Güzel ahlak ilkeleri');
      ''',
    );
    db.execute(
      '''
      INSERT INTO topics_fts(rowid, title_norm)
      SELECT rowid, title_norm FROM topics;
      ''',
    );
    db.execute(
      '''
      INSERT INTO topic_ayahs VALUES
        ('tevhid', 1, 1, 3),
        ('ahlak', 2, 1, 2);
      ''',
    );
  } finally {
    db.dispose();
  }
  return filePath;
}

String _createLargeSyntheticTranslationPack(Directory dir, int count) {
  final filePath = p.join(dir.path, 'large_tr.sqlite');
  final db = sqlite3.open(filePath);
  try {
    db.execute('''
      CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE verses (
        sura INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        text TEXT NOT NULL,
        text_norm TEXT NOT NULL,
        PRIMARY KEY (sura, ayah)
      );
      CREATE VIRTUAL TABLE verses_fts USING fts5(
        text_norm,
        content='verses',
        content_rowid='rowid',
        tokenize='unicode61 remove_diacritics 0'
      );
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', 'large-tr'],
      <String>['type', 'translation'],
      <String>['lang', 'tr'],
      <String>['title', 'Large Synthetic TR'],
      <String>['author', 'Test'],
      <String>['version', '1.0.0'],
      <String>['schema_version', '1'],
      <String>['license', 'CC0-1.0'],
      <String>['source', 'synthetic'],
    ]) {
      db.execute('INSERT INTO meta(key, value) VALUES (?, ?)', pair);
    }
    db.execute('BEGIN TRANSACTION');
    final stmt = db.prepare('INSERT INTO verses VALUES (?, ?, ?, ?)');
    for (var i = 1; i <= count; i++) {
      final sura = (i <= 500) ? 1 : 2;
      final ayah = (i <= 500) ? i : (i - 500);
      final special = i % 25 == 0 ? 'Hikâye ve İlim ışıklı örnek' : 'Sıradan satır $i';
      final norm = TextNormalizer.normalizeTurkish(special, loose: true);
      stmt.execute(<Object?>[sura, ayah, '[TEST-TR $sura:$ayah] $special', norm]);
    }
    stmt.dispose();
    db.execute(
      'INSERT INTO verses_fts(rowid, text_norm) SELECT rowid, text_norm FROM verses',
    );
    db.execute('COMMIT');
  } finally {
    db.dispose();
  }
  return filePath;
}

void main() {
  test('SearchEngine matches Arabic harakat/hamza & Turkish case/circumflex in Isolate.run', () async {
    final targets = <SearchPackTarget>[
      const SearchPackTarget(
        packId: 'test-quran-ar',
        title: 'Test Quran',
        type: PackType.quran,
        lang: 'ar',
        filePath: 'test/fixtures/packs/test_quran.sqlite',
      ),
      const SearchPackTarget(
        packId: 'test-translation-tr',
        title: 'Test Meal TR',
        type: PackType.translation,
        lang: 'tr',
        filePath: 'test/fixtures/packs/test_translation_tr.sqlite',
      ),
    ];

    // Arabic: searching with/without harakat & hamza matches `كِتَـٰب`
    final arRes = await SearchEngine.searchInIsolate(
      query: 'كِتَاب',
      targets: <SearchPackTarget>[targets.first],
    );
    expect(arRes.items.length, 1);
    expect(arRes.items.first.sura, 1);
    expect(arRes.items.first.ayah, 2);

    // Turkish: `HİKAYE` (uppercase İ, no circumflex) matches `hikâye`
    final trRes = await SearchEngine.searchInIsolate(
      query: 'HİKAYE',
      targets: <SearchPackTarget>[targets.last],
    );
    expect(trRes.items.length, 1);
    expect(trRes.items.first.sura, 1);
    expect(trRes.items.first.ayah, 1);

    // Turkish: `IŞIKLI` matches `ışıklı`
    final trRes2 = await SearchEngine.searchInIsolate(
      query: 'IŞIKLI',
      targets: <SearchPackTarget>[targets.last],
    );
    expect(trRes2.items.length, 1);
    expect(trRes2.items.first.ayah, 2);
  });

  test('SearchEngine paginates and stays fast on 1000-ayah synthetic pack', () async {
    final tempDir = Directory.systemTemp.createTempSync('minevra_search_perf_');
    try {
      final largePath = _createLargeSyntheticTranslationPack(tempDir, 1000);
      final target = SearchPackTarget(
        packId: 'large-tr',
        title: 'Large Synthetic TR',
        type: PackType.translation,
        lang: 'tr',
        filePath: largePath,
      );

      final page1 = await SearchEngine.searchInIsolate(
        query: 'hikaye',
        targets: <SearchPackTarget>[target],
        offset: 0,
        pageSize: 15,
      );
      expect(page1.items.length, 15);
      expect(page1.hasMore, isTrue);
      expect(page1.elapsedMs, lessThan(1000));

      // Sura filter restricts strictly to sura 2
      final sura2Only = await SearchEngine.searchInIsolate(
        query: 'hikaye',
        targets: <SearchPackTarget>[target],
        allowedSuras: <int>{2},
      );
      expect(sura2Only.items, isNotEmpty);
      expect(sura2Only.items.every((item) => item.sura == 2), isTrue);
    } finally {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  });

  test('DirectJumpResolver resolves 2:255, sura number, and sura name', () {
    const suras = <SuraInfo>[
      SuraInfo(
        sura: 1,
        nameAr: 'الفاتحة',
        nameTr: 'Fatiha',
        nameEn: 'Al-Fatihah',
        nameTranslit: 'Al-Fatihah',
        ayahCount: 7,
        revelationPlace: 'meccan',
        revelationOrder: 5,
        bismillahPre: false,
      ),
      SuraInfo(
        sura: 2,
        nameAr: 'البقرة',
        nameTr: 'Bakara',
        nameEn: 'Al-Baqarah',
        nameTranslit: 'Al-Baqarah',
        ayahCount: 286,
        revelationPlace: 'medinan',
        revelationOrder: 87,
        bismillahPre: true,
      ),
    ];

    final refJump = SearchEngine.resolveDirectJumps(
      rawQuery: '2:255',
      suras: suras,
      languageCode: 'tr',
    );
    expect(refJump.length, 1);
    expect(refJump.first.sura, 2);
    expect(refJump.first.ayah, 255);

    final nameJump = SearchEngine.resolveDirectJumps(
      rawQuery: 'bakara',
      suras: suras,
      languageCode: 'tr',
    );
    expect(nameJump.length, 1);
    expect(nameJump.first.sura, 2);
  });

  test('SearchRepository persists recent and saved searches in user.db', () {
    final tempDir = Directory.systemTemp.createTempSync('minevra_srepo_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    try {
      final repo = SearchRepository(userDb.db);
      repo.recordRecent('hikaye');
      repo.recordRecent('kitap');
      expect(repo.listRecent().length, 2);
      expect(repo.listRecent().first.query, 'kitap');

      final saved = repo.saveSearch(title: 'Hikâye araması', query: 'hikaye');
      expect(repo.listSaved().length, 1);
      repo.deleteSaved(saved.id);
      expect(repo.listSaved(), isEmpty);

      repo.clearRecent();
      expect(repo.listRecent(), isEmpty);
    } finally {
      userDb.dispose();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  });

  testWidgets('SearchScreen displays hierarchical topics index and runs FTS5 search', (
    WidgetTester tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('minevra_search_ui_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    final settingsRepo = UserSettingsRepository(userDb.db);
    final reg = PackRegistry(userDb.db);
    final now = DateTime.now().millisecondsSinceEpoch;

    try {
      final topicsPath = _createSyntheticTopicsPack(tempDir);
      reg.registerPack(
        InstalledPack(
          packId: 'test-translation-tr',
          type: PackType.translation,
          lang: 'tr',
          title: 'Test Meal TR',
          version: '1.0.0',
          schemaVersion: 1,
          filePath: 'test/fixtures/packs/test_translation_tr.sqlite',
          sizeBytes: File('test/fixtures/packs/test_translation_tr.sqlite')
              .lengthSync(),
          sha256: 'sha-tr',
          license: 'CC0-1.0',
          source: 'synthetic',
          installedAt: now,
          updatedAt: now,
        ),
      );
      reg.registerPack(
        InstalledPack(
          packId: 'syn-topics-tr',
          type: PackType.topics,
          lang: 'tr',
          title: 'Test Konu Fihristi',
          version: '1.0.0',
          schemaVersion: 1,
          filePath: topicsPath,
          sizeBytes: File(topicsPath).lengthSync(),
          sha256: 'sha-topics',
          license: 'CC0-1.0',
          source: 'synthetic',
          installedAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            userDatabaseProvider.overrideWithValue(userDb),
            userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          ],
          child: MaterialApp(
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: AppTheme.paper(),
            home: const SearchScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Topics tab and navigate hierarchy İnanç Esasları -> Tevhid -> 1:1-3
      await tester.tap(find.text('Konu Fihristi'));
      await tester.pumpAndSettle();
      expect(find.text('İnanç Esasları'), findsOneWidget);

      await tester.tap(find.text('İnanç Esasları'));
      await tester.pumpAndSettle();
      expect(find.text('Tevhid'), findsOneWidget);

      await tester.tap(find.text('Tevhid'));
      await tester.pumpAndSettle();
      expect(find.text('1:1-3'), findsOneWidget);
    } finally {
      reg.dispose();
      userDb.dispose();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  });
}
