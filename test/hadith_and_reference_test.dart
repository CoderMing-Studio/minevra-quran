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
import 'package:minevraquran/features/reference/reference_screen.dart';
import 'package:minevraquran/features/reference/reference_term_matcher.dart';
import 'package:minevraquran/features/search/search_engine.dart';
import 'package:minevraquran/features/search/search_screen.dart';
import 'package:minevraquran/features/settings/app_settings_state.dart';
import 'package:minevraquran/features/today/today_screen.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

class _NoopKeepScreenOn implements KeepScreenOnService {
  @override
  Future<void> setEnabled(bool enabled) async {}
}

String _createSyntheticHadithPack(Directory dir) {
  final filePath = p.join(dir.path, 'syn_hadith_tr.sqlite');
  final db = sqlite3.open(filePath);
  try {
    db.execute('''
      CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE collections (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        author TEXT
      );
      CREATE TABLE hadiths (
        id TEXT PRIMARY KEY,
        collection_id TEXT NOT NULL,
        book_no TEXT,
        hadith_no TEXT,
        grade TEXT,
        text_ar TEXT,
        text TEXT NOT NULL,
        text_norm TEXT NOT NULL
      );
      CREATE TABLE hadith_ayahs (
        hadith_id TEXT NOT NULL,
        sura INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        PRIMARY KEY (hadith_id, sura, ayah)
      );
      CREATE INDEX idx_hadith_ayahs_ref ON hadith_ayahs(sura, ayah);
      CREATE VIRTUAL TABLE hadiths_fts USING fts5(
        text_norm,
        content='hadiths',
        content_rowid='rowid',
        tokenize='unicode61 remove_diacritics 0'
      );
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', 'syn-hadith-tr'],
      <String>['type', 'hadith'],
      <String>['lang', 'tr'],
      <String>['title', 'Sentetik Hadis Paketi'],
      <String>['author', 'Test'],
      <String>['version', '1.0.0'],
      <String>['schema_version', '1'],
      <String>['license', 'CC0-1.0'],
      <String>['source', 'synthetic-hadith-source'],
    ]) {
      db.execute('INSERT INTO meta(key, value) VALUES (?, ?)', pair);
    }
    db.execute(
      '''
      INSERT INTO collections VALUES
        ('col-a', 'Sentetik Koleksiyon', 'Test Müellif');
      ''',
    );
    db.execute(
      '''
      INSERT INTO hadiths VALUES
        ('h-1', 'col-a', '1', '101', 'Sahih-Test', '[TEST-HADITH-AR-1]', '[TEST-HADITH-TR-1] Rahmet ve merhamet metni', 'test hadith tr 1 rahmet ve merhamet metni'),
        ('h-2', 'col-a', '2', '202', NULL, NULL, '[TEST-HADITH-TR-2] Derecesiz sentetik rivayet', 'test hadith tr 2 derecesiz sentetik rivayet');
      ''',
    );
    db.execute('INSERT INTO hadith_ayahs VALUES ('h-1', 1, 1);');
    db.execute(
      '''
      INSERT INTO hadiths_fts(rowid, text_norm)
      SELECT rowid, text_norm FROM hadiths;
      ''',
    );
  } finally {
    db.dispose();
  }
  return filePath;
}

String _createSyntheticReferencePack(Directory dir) {
  final filePath = p.join(dir.path, 'syn_reference_tr.sqlite');
  final db = sqlite3.open(filePath);
  try {
    db.execute('''
      CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE entries (
        id TEXT PRIMARY KEY,
        category TEXT NOT NULL,
        title TEXT NOT NULL,
        title_norm TEXT NOT NULL,
        summary TEXT,
        body_md TEXT NOT NULL,
        body_norm TEXT NOT NULL
      );
      CREATE TABLE entry_ayahs (
        entry_id TEXT NOT NULL,
        sura INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        PRIMARY KEY (entry_id, sura, ayah)
      );
      CREATE INDEX idx_entry_ayahs_ref ON entry_ayahs(sura, ayah);
      CREATE VIRTUAL TABLE entries_fts USING fts5(
        title_norm,
        body_norm,
        content='entries',
        content_rowid='rowid',
        tokenize='unicode61 remove_diacritics 0'
      );
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', 'syn-ref-tr'],
      <String>['type', 'reference'],
      <String>['lang', 'tr'],
      <String>['title', 'Sentetik Kavram Sözlüğü'],
      <String>['author', 'Test'],
      <String>['version', '1.0.0'],
      <String>['schema_version', '1'],
      <String>['license', 'CC0-1.0'],
      <String>['source', 'synthetic-ref-source'],
    ]) {
      db.execute('INSERT INTO meta(key, value) VALUES (?, ?)', pair);
    }
    // Note: title "TEST-TR" matches the synthetic test_translation_tr.sqlite verse text!
    db.execute(
      '''
      INSERT INTO entries VALUES
        ('ref-1', 'concept', 'TEST-TR', 'test tr', 'Sentetik kavram özeti', '**Sentetik** kavram gövde metni.', 'sentetik kavram govde metni'),
        ('ref-2', 'person', 'Sentetik Şahsiyet', 'sentetik sahsiyet', 'Şahsiyet özeti', 'Kronolojik şahsiyet kaydı.', 'kronolojik sahsiyet kaydi');
      ''',
    );
    db.execute('INSERT INTO entry_ayahs VALUES ('ref-1', 1, 1);');
    db.execute(
      '''
      INSERT INTO entries_fts(rowid, title_norm, body_norm)
      SELECT rowid, title_norm, body_norm FROM entries;
      ''',
    );
  } finally {
    db.dispose();
  }
  return filePath;
}

void main() {
  test('ReferenceTermMatcher finds whole-term matches without mutating text', () {
    const targets = <ReferenceTermTarget>[
      ReferenceTermTarget(
        packId: 'p1',
        entryId: 'e1',
        category: ReferenceCategory.concept,
        title: 'Takva',
        titleNorm: 'takva',
      ),
    ];

    final segments = ReferenceTermMatcher.splitSegments(
      text: 'Burada Takva kavramı geçer.',
      targets: targets,
    );
    expect(segments.length, 3);
    expect(segments[0].text, 'Burada ');
    expect(segments[0].isMatch, isFalse);
    expect(segments[1].text, 'Takva');
    expect(segments[1].isMatch, isTrue);
    expect(segments[1].target!.entryId, 'e1');
    expect(segments[2].text, ' kavramı geçer.');
  });

  test('SearchEngine searches hadith and reference packs via FTS5 in isolate', () async {
    final tempDir =
        Directory.systemTemp.createTempSync('minevra_hadith_ref_search_');
    try {
      final hadithPath = _createSyntheticHadithPack(tempDir);
      final refPath = _createSyntheticReferencePack(tempDir);

      final result = await SearchEngine.searchInIsolate(
        query: 'rahmet',
        targets: <SearchPackTarget>[
          SearchPackTarget(
            packId: 'syn-hadith-tr',
            title: 'Sentetik Hadis Paketi',
            type: PackType.hadith,
            lang: 'tr',
            filePath: hadithPath,
          ),
          SearchPackTarget(
            packId: 'syn-ref-tr',
            title: 'Sentetik Kavram Sözlüğü',
            type: PackType.reference,
            lang: 'tr',
            filePath: refPath,
          ),
        ],
      );
      expect(result.items.length, 1);
      expect(result.items.first.packType, PackType.hadith);
      expect(result.items.first.itemId, 'h-1');
      expect(result.items.first.packTitle, contains('Sahih-Test'));

      final refResult = await SearchEngine.searchInIsolate(
        query: 'kronolojik',
        targets: <SearchPackTarget>[
          SearchPackTarget(
            packId: 'syn-ref-tr',
            title: 'Sentetik Kavram Sözlüğü',
            type: PackType.reference,
            lang: 'tr',
            filePath: refPath,
          ),
        ],
      );
      expect(refResult.items.length, 1);
      expect(refResult.items.first.packType, PackType.reference);
      expect(refResult.items.first.itemId, 'ref-2');
    } finally {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });

  testWidgets(
    'Hadith and Reference UI stays completely hidden when no packs are installed',
    (WidgetTester tester) async {
      final tempDir =
          Directory.systemTemp.createTempSync('minevra_no_hadith_ref_');
      final dbPath = p.join(tempDir.path, 'user.db');
      final userDb = UserDatabase.openAt(
        dbPath: dbPath,
        migrations: UserDatabase.loadDiskMigrations(),
      );
      final settingsRepo = UserSettingsRepository(userDb.db);
      final registry = PackRegistry(userDb.db);
      final nowMs = DateTime.utc(2026, 12, 4).millisecondsSinceEpoch;

      try {
        registry.registerPack(
          InstalledPack(
            packId: 'test-quran-ar',
            type: PackType.quran,
            lang: 'ar',
            title: 'Test Quran',
            version: '1.0.0',
            schemaVersion: 1,
            filePath: 'test/fixtures/packs/test_quran.sqlite',
            sizeBytes: 1024,
            sha256: 'sha-q',
            license: 'CC0-1.0',
            source: 'synthetic',
            installedAt: nowMs,
            updatedAt: nowMs,
          ),
        );

        // TodayScreen must NOT show Islamic Resources card.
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
              home: const TodayScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('İslami Kaynaklar'), findsNothing);

        // SearchScreen must NOT show Hadith or Reference filter chips.
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('search_no_hr'),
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
              home: const SearchScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hadis'), findsNothing);
        expect(find.text('Kaynak'), findsNothing);

        // ReaderScreen must NOT show related hadith cards.
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('reader_no_hr'),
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
        expect(find.textContaining('Ayetle ilişkili hadisler'), findsNothing);
      } finally {
        userDb.dispose();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    },
  );

  testWidgets(
    'Installed hadith & reference packs render ayah card, inline preview, and ReferenceScreen',
    (WidgetTester tester) async {
      final tempDir =
          Directory.systemTemp.createTempSync('minevra_with_hadith_ref_');
      final dbPath = p.join(tempDir.path, 'user.db');
      final userDb = UserDatabase.openAt(
        dbPath: dbPath,
        migrations: UserDatabase.loadDiskMigrations(),
      );
      final settingsRepo = UserSettingsRepository(userDb.db);
      final registry = PackRegistry(userDb.db);
      final nowMs = DateTime.utc(2026, 12, 4).millisecondsSinceEpoch;

      try {
        final hadithPath = _createSyntheticHadithPack(tempDir);
        final refPath = _createSyntheticReferencePack(tempDir);

        registry.registerPack(
          InstalledPack(
            packId: 'test-quran-ar',
            type: PackType.quran,
            lang: 'ar',
            title: 'Test Quran',
            version: '1.0.0',
            schemaVersion: 1,
            filePath: 'test/fixtures/packs/test_quran.sqlite',
            sizeBytes: 1024,
            sha256: 'sha-q',
            license: 'CC0-1.0',
            source: 'synthetic',
            installedAt: nowMs,
            updatedAt: nowMs,
          ),
        );
        registry.registerPack(
          InstalledPack(
            packId: 'test-translation-tr',
            type: PackType.translation,
            lang: 'tr',
            title: 'Test Meal',
            version: '1.0.0',
            schemaVersion: 1,
            filePath: 'test/fixtures/packs/test_translation_tr.sqlite',
            sizeBytes: 1024,
            sha256: 'sha-tr',
            license: 'CC0-1.0',
            source: 'synthetic',
            installedAt: nowMs,
            updatedAt: nowMs,
          ),
        );
        registry.registerPack(
          InstalledPack(
            packId: 'syn-hadith-tr',
            type: PackType.hadith,
            lang: 'tr',
            title: 'Sentetik Hadis Paketi',
            version: '1.0.0',
            schemaVersion: 1,
            filePath: hadithPath,
            sizeBytes: 1024,
            sha256: 'sha-h',
            license: 'CC0-1.0',
            source: 'synthetic-hadith-source',
            installedAt: nowMs,
            updatedAt: nowMs,
          ),
        );
        registry.registerPack(
          InstalledPack(
            packId: 'syn-ref-tr',
            type: PackType.reference,
            lang: 'tr',
            title: 'Sentetik Kavram Sözlüğü',
            version: '1.0.0',
            schemaVersion: 1,
            filePath: refPath,
            sizeBytes: 1024,
            sha256: 'sha-r',
            license: 'CC0-1.0',
            source: 'synthetic-ref-source',
            installedAt: nowMs,
            updatedAt: nowMs,
          ),
        );

        // 1. ReaderScreen displays expandable HadithAyahCard under 1:1.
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

        expect(find.text('Ayetle ilişkili hadisler (1)'), findsOneWidget);
        await tester.tap(find.text('Ayetle ilişkili hadisler (1)'));
        await tester.pumpAndSettle();

        expect(find.textContaining('[TEST-HADITH-TR-1]'), findsOneWidget);
        expect(find.textContaining('Sıhhat: Sahih-Test'), findsOneWidget);

        // 2. ReferenceScreen lists categories, entries, and hadiths (without inventing grade for h-2).
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('ref_screen_scope'),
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
              home: const ReferenceScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('İslami Kaynaklar'), findsOneWidget);
        expect(find.text('TEST-TR'), findsOneWidget);
        expect(find.text('Sentetik Şahsiyet'), findsOneWidget);

        // Switch to Hadiths tab
        await tester.tap(find.text('Hadisler'));
        await tester.pumpAndSettle();
        expect(find.textContaining('[TEST-HADITH-TR-2]'), findsOneWidget);
        // Only h-1 has a grade; h-2 has NULL grade so only 1 grade pill appears.
        expect(find.textContaining('Sıhhat:'), findsOneWidget);
      } finally {
        userDb.dispose();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    },
  );
}
