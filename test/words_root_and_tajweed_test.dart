import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/l10n/generated/app_localizations.dart';
import 'package:minevraquran/core/platform/reader_platform_services.dart';
import 'package:minevraquran/core/theme/app_theme.dart';
import 'package:minevraquran/data/packs/pack_models.dart';
import 'package:minevraquran/data/packs/pack_registry.dart';
import 'package:minevraquran/data/user_db/user_database.dart';
import 'package:minevraquran/data/user_db/user_settings_repository.dart';
import 'package:minevraquran/features/library/library_state.dart';
import 'package:minevraquran/features/reader/reader_screen.dart';
import 'package:minevraquran/features/reader/widgets/tajweed_text.dart';
import 'package:minevraquran/features/search/search_engine.dart';
import 'package:minevraquran/features/settings/app_settings_state.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

class _NoopKeepScreenOn implements KeepScreenOnService {
  @override
  Future<void> setEnabled(bool enabled) async {}
}

String _createSyntheticWordsPack(Directory dir) {
  final filePath = p.join(dir.path, 'synthetic_words.sqlite');
  final db = sqlite3.open(filePath);
  try {
    db.execute('''
      CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE words (
        sura INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        position INTEGER NOT NULL,
        text_ar TEXT NOT NULL,
        text_norm TEXT NOT NULL,
        transliteration TEXT,
        lemma TEXT,
        root TEXT,
        pos TEXT,
        gloss TEXT NOT NULL,
        gloss_norm TEXT NOT NULL,
        irab TEXT,
        PRIMARY KEY (sura, ayah, position)
      );
      CREATE INDEX idx_words_root ON words(root);
      CREATE VIRTUAL TABLE words_fts USING fts5(
        text_norm,
        gloss_norm,
        content='words',
        content_rowid='rowid',
        tokenize='unicode61 remove_diacritics 0'
      );
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', 'syn-words-tr'],
      <String>['type', 'words'],
      <String>['lang', 'tr'],
      <String>['title', 'Sentetik Kelime Analizi'],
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
      INSERT INTO words VALUES
        (1, 1, 1, 'كِتَاب', 'كتاب', 'kitab', 'كِتَاب', 'كتب', 'İsim', 'kitap', 'kitap', 'Merfu'),
        (1, 2, 1, 'كَتَبَ', 'كتب', 'kataba', 'كَتَبَ', 'كتب', 'Fiil', 'yazdı', 'yazdi', NULL);
      ''',
    );
    db.execute(
      '''
      INSERT INTO words_fts(rowid, text_norm, gloss_norm)
      SELECT rowid, text_norm, gloss_norm FROM words;
      ''',
    );
  } finally {
    db.dispose();
  }
  return filePath;
}

String _createSyntheticTajweedPack(Directory dir) {
  final filePath = p.join(dir.path, 'synthetic_tajweed.sqlite');
  final db = sqlite3.open(filePath);
  try {
    db.execute('''
      CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE spans (
        sura INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        start_offset INTEGER NOT NULL,
        end_offset INTEGER NOT NULL,
        rule TEXT NOT NULL,
        PRIMARY KEY (sura, ayah, start_offset, end_offset, rule)
      );
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', 'syn-tajweed'],
      <String>['type', 'tajweed'],
      <String>['lang', 'ar'],
      <String>['title', 'Sentetik Tecvid'],
      <String>['author', 'Test'],
      <String>['version', '1.0.0'],
      <String>['schema_version', '1'],
      <String>['license', 'CC0-1.0'],
      <String>['source', 'synthetic'],
    ]) {
      db.execute('INSERT INTO meta(key, value) VALUES (?, ?)', pair);
    }
    db.execute("INSERT INTO spans VALUES (1, 1, 0, 5, 'ghunnah');");
  } finally {
    db.dispose();
  }
  return filePath;
}

void main() {
  test('SearchEngine finds words by Arabic root and gloss in Isolate.run', () async {
    final tempDir = Directory.systemTemp.createTempSync('minevra_words_s_');
    try {
      final wordsPath = _createSyntheticWordsPack(tempDir);
      final target = SearchPackTarget(
        packId: 'syn-words-tr',
        title: 'Sentetik Kelime Analizi',
        type: PackType.words,
        lang: 'tr',
        filePath: wordsPath,
      );

      final rootRes = await SearchEngine.searchInIsolate(
        query: 'كتب',
        targets: <SearchPackTarget>[target],
      );
      expect(rootRes.items.length, 2);
      expect(rootRes.items.first.packTitle, contains('كتب'));
    } finally {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  });

  testWidgets('ReaderScreen shows interlinear words, WordAnalysisSheet hides empty fields, RootOccurrencesSheet groups lemmas', (
    WidgetTester tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('minevra_words_ui_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    final settingsRepo = UserSettingsRepository(userDb.db);
    final reg = PackRegistry(userDb.db);
    final now = DateTime.now().millisecondsSinceEpoch;

    try {
      final wordsPath = _createSyntheticWordsPack(tempDir);
      final tajweedPath = _createSyntheticTajweedPack(tempDir);

      reg.registerPack(
        InstalledPack(
          packId: 'test-quran-ar',
          type: PackType.quran,
          lang: 'ar',
          title: 'Test Quran',
          version: '1.0.0',
          schemaVersion: 1,
          filePath: 'test/fixtures/packs/test_quran.sqlite',
          sizeBytes:
              File('test/fixtures/packs/test_quran.sqlite').lengthSync(),
          sha256: 'sha-q',
          license: 'CC0-1.0',
          source: 'synthetic',
          installedAt: now,
          updatedAt: now,
        ),
      );
      reg.registerPack(
        InstalledPack(
          packId: 'syn-words-tr',
          type: PackType.words,
          lang: 'tr',
          title: 'Sentetik Kelime Analizi',
          version: '1.0.0',
          schemaVersion: 1,
          filePath: wordsPath,
          sizeBytes: File(wordsPath).lengthSync(),
          sha256: 'sha-w',
          license: 'CC0-1.0',
          source: 'synthetic',
          installedAt: now,
          updatedAt: now,
        ),
      );
      reg.registerPack(
        InstalledPack(
          packId: 'syn-tajweed',
          type: PackType.tajweed,
          lang: 'ar',
          title: 'Sentetik Tecvid',
          version: '1.0.0',
          schemaVersion: 1,
          filePath: tajweedPath,
          sizeBytes: File(tajweedPath).lengthSync(),
          sha256: 'sha-tj',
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
            keepScreenOnServiceProvider.overrideWithValue(_NoopKeepScreenOn()),
          ],
          child: MaterialApp(
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: AppTheme.paper(),
            home: const ReaderScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // TajweedText is active because tajweed pack is installed.
      expect(find.byType(TajweedText), findsWidgets);

      // Interlinear word gloss `kitap` is rendered; tapping opens WordAnalysisSheet.
      expect(find.text('kitap'), findsOneWidget);
      await tester.tap(find.text('kitap'));
      await tester.pumpAndSettle();

      expect(find.text('Kelime analizi'), findsOneWidget);
      expect(find.text('Merfu'), findsOneWidget);
      // Missing fields (e.g. verbForm, pronounNote) must NOT render empty labels.
      expect(find.text('Fiil çekimi / kalıp'), findsNothing);
      expect(find.text('Zamir / ek açıklaması'), findsNothing);

      // Tap root row to open RootOccurrencesSheet showing both 1:1 and 1:2.
      await tester.tap(find.text('Tüm geçişler'));
      await tester.pumpAndSettle();
      expect(find.text('Kök geçişleri'), findsOneWidget);
      expect(find.text('1:1 · kitap'), findsOneWidget);
      expect(find.text('1:2 · yazdı'), findsOneWidget);
    } finally {
      reg.dispose();
      userDb.dispose();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  });
}
