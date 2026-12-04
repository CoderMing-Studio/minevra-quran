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
import 'package:minevraquran/features/reader/inline_markup_parser.dart';
import 'package:minevraquran/features/reader/reader_screen.dart';
import 'package:minevraquran/features/reader/reader_state.dart';
import 'package:minevraquran/features/settings/app_settings_state.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

class _NoopKeepScreenOn implements KeepScreenOnService {
  @override
  Future<void> setEnabled(bool enabled) async {}
}

String _createSyntheticQuranPack(Directory dir) {
  final filePath = p.join(dir.path, 'quran_multi.sqlite');
  final db = sqlite3.open(filePath);
  try {
    db.execute('''
      CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE suras (
        sura INTEGER PRIMARY KEY,
        name_ar TEXT NOT NULL,
        name_tr TEXT NOT NULL,
        name_en TEXT NOT NULL,
        name_translit TEXT NOT NULL,
        ayah_count INTEGER NOT NULL,
        revelation_place TEXT NOT NULL,
        revelation_order INTEGER NOT NULL,
        bismillah_pre INTEGER NOT NULL DEFAULT 1,
        themes TEXT,
        asbab_nuzul TEXT,
        summary TEXT
      );
      CREATE TABLE ayahs (
        sura INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        text_uthmani TEXT NOT NULL,
        text_simple TEXT NOT NULL,
        text_norm TEXT NOT NULL,
        page INTEGER NOT NULL,
        juz INTEGER NOT NULL,
        hizb_quarter INTEGER NOT NULL,
        sajda TEXT,
        PRIMARY KEY (sura, ayah)
      );
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', 'syn-quran'],
      <String>['type', 'quran'],
      <String>['lang', 'ar'],
      <String>['title', 'Synthetic Quran'],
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
      INSERT INTO suras VALUES
        (2, '[TEST-SURA-2]', 'Test Sure 2', 'Test Sura 2', 'Test-2', 5, 'medinan', 87, 1,
         'Synthetic main theme', 'Synthetic revelation context', 'Synthetic summary');
      ''',
    );
    for (var a = 1; a <= 5; a++) {
      db.execute(
        '''
        INSERT INTO ayahs VALUES
          (2, ?, '[TEST-AR 2:$a]', '[TEST-AR 2:$a]', 'test-ar 2:$a', 2, 1, 1, NULL)
        ''',
        <Object?>[a],
      );
    }
  } finally {
    db.dispose();
  }
  return filePath;
}

String _createSyntheticTranslationPack(
  Directory dir, {
  required String packId,
  required String title,
  required String author,
  required String prefix,
}) {
  final filePath = p.join(dir.path, '$packId.sqlite');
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
      CREATE TABLE footnotes (
        id TEXT PRIMARY KEY,
        sura INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        text TEXT NOT NULL
      );
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', packId],
      <String>['type', 'translation'],
      <String>['lang', 'tr'],
      <String>['title', title],
      <String>['author', author],
      <String>['version', '1.0.0'],
      <String>['schema_version', '1'],
      <String>['license', 'CC0-1.0'],
      <String>['source', 'synthetic'],
    ]) {
      db.execute('INSERT INTO meta(key, value) VALUES (?, ?)', pair);
    }
    for (var a = 1; a <= 5; a++) {
      final extra = a == 1 ? ' {{fn:fn1}} [[2:3]]' : '';
      db.execute(
        'INSERT INTO verses VALUES (2, ?, ?, ?)',
        <Object?>[a, '[$prefix 2:$a] Deneme meal metni$extra', 'deneme'],
      );
    }
    db.execute(
      "INSERT INTO footnotes VALUES ('fn1', 2, 1, '[$prefix-FN] Dipnot açıklaması');",
    );
  } finally {
    db.dispose();
  }
  return filePath;
}

String _createSyntheticTafsirPack(
  Directory dir, {
  required String packId,
  required String title,
  required int startAyah,
  required int endAyah,
  required String body,
}) {
  final filePath = p.join(dir.path, '$packId.sqlite');
  final db = sqlite3.open(filePath);
  try {
    db.execute('''
      CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE blocks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sura INTEGER NOT NULL,
        start_ayah INTEGER NOT NULL,
        end_ayah INTEGER NOT NULL,
        text TEXT NOT NULL,
        text_norm TEXT NOT NULL
      );
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', packId],
      <String>['type', 'tafsir'],
      <String>['lang', 'tr'],
      <String>['title', title],
      <String>['author', 'Synthetic Scholar'],
      <String>['version', '1.0.0'],
      <String>['schema_version', '1'],
      <String>['license', 'CC0-1.0'],
      <String>['source', 'synthetic'],
    ]) {
      db.execute('INSERT INTO meta(key, value) VALUES (?, ?)', pair);
    }
    db.execute(
      'INSERT INTO blocks(sura, start_ayah, end_ayah, text, text_norm) VALUES (2, ?, ?, ?, ?)',
      <Object?>[startAyah, endAyah, body, 'synthetic tafsir'],
    );
  } finally {
    db.dispose();
  }
  return filePath;
}

void main() {
  test('InlineMarkupParser parses footnotes and single/range cross-references', () {
    final tokens = InlineMarkupParser.parse(
      'Giriş {{fn:f1}} orta [[2:255]] ve [[2:1-5]] son.',
    );
    expect(tokens.length, 7);
    expect((tokens[0] as PlainTextToken).text, 'Giriş ');
    expect((tokens[1] as FootnoteToken).footnoteId, 'f1');
    expect((tokens[3] as CrossRefToken).sura, 2);
    expect((tokens[3] as CrossRefToken).startAyah, 255);
    expect((tokens[3] as CrossRefToken).endAyah, 255);
    expect((tokens[5] as CrossRefToken).startAyah, 1);
    expect((tokens[5] as CrossRefToken).endAyah, 5);
  });

  test('ReaderController matches range-based tafsirs, persists reorder and default translation', () {
    final tempDir = Directory.systemTemp.createTempSync('minevra_multi_ctrl_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    final settingsRepo = UserSettingsRepository(userDb.db);
    final reg = PackRegistry(userDb.db);
    final now = DateTime.now().millisecondsSinceEpoch;

    try {
      final qPath = _createSyntheticQuranPack(tempDir);
      final tr1 = _createSyntheticTranslationPack(
        tempDir,
        packId: 'tr-1',
        title: 'Meal 1',
        author: 'A1',
        prefix: 'TR1',
      );
      final tr2 = _createSyntheticTranslationPack(
        tempDir,
        packId: 'tr-2',
        title: 'Meal 2',
        author: 'A2',
        prefix: 'TR2',
      );
      final tr3 = _createSyntheticTranslationPack(
        tempDir,
        packId: 'tr-3',
        title: 'Meal 3',
        author: 'A3',
        prefix: 'TR3',
      );
      final tf1 = _createSyntheticTafsirPack(
        tempDir,
        packId: 'tf-1',
        title: 'Tefsir 1',
        startAyah: 1,
        endAyah: 5,
        body: '2:1-5 toplu açıklama [[2:4]]',
      );
      final tf2 = _createSyntheticTafsirPack(
        tempDir,
        packId: 'tf-2',
        title: 'Tefsir 2',
        startAyah: 2,
        endAyah: 3,
        body: '2:2-3 özel açıklama',
      );

      void register(String id, PackType type, String title, String path, int order) {
        reg.registerPack(
          InstalledPack(
            packId: id,
            type: type,
            lang: type == PackType.quran ? 'ar' : 'tr',
            title: title,
            author: 'Test Author',
            version: '1.0.0',
            schemaVersion: 1,
            filePath: path,
            sizeBytes: File(path).lengthSync(),
            sha256: 'sha-$id',
            license: 'CC0-1.0',
            source: 'synthetic',
            sortOrder: order,
            installedAt: now,
            updatedAt: now,
          ),
        );
      }

      register('syn-quran', PackType.quran, 'Synthetic Quran', qPath, 0);
      register('tr-1', PackType.translation, 'Meal 1', tr1, 0);
      register('tr-2', PackType.translation, 'Meal 2', tr2, 1);
      register('tr-3', PackType.translation, 'Meal 3', tr3, 2);
      register('tf-1', PackType.tafsir, 'Tefsir 1', tf1, 0);
      register('tf-2', PackType.tafsir, 'Tefsir 2', tf2, 1);

      final container = ProviderContainer(
        overrides: <Override>[
          userDatabaseProvider.overrideWithValue(userDb),
          userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          keepScreenOnServiceProvider.overrideWithValue(_NoopKeepScreenOn()),
        ],
      );

      final ctrl = container.read(readerProvider.notifier);
      ctrl.toggleTranslationPack('tr-2');
      ctrl.toggleTranslationPack('tr-3');
      ctrl.toggleTafsirPack('tf-1');
      ctrl.toggleTafsirPack('tf-2');
      ctrl.setDefaultTranslation('tr-2');

      // Reorder translations: move index 2 (tr-3) to index 0.
      ctrl.reorderTranslations(2, 0);

      final state = container.read(readerProvider);
      expect(state.orderedSelectedTranslations.map((InstalledPack p) => p.packId), <String>[
        'tr-3',
        'tr-1',
        'tr-2',
      ]);
      expect(state.defaultTranslationId, 'tr-2');

      // Range matching: tf-1 covers 2:1-5, tf-2 covers 2:2-3.
      expect(state.tafsirBlocksForAyah('tf-1', 1).length, 1);
      expect(state.tafsirBlocksForAyah('tf-1', 5).length, 1);
      expect(state.tafsirBlocksForAyah('tf-2', 1), isEmpty);
      expect(state.tafsirBlocksForAyah('tf-2', 2).length, 1);
      expect(state.tafsirBlocksForAyah('tf-2', 3).length, 1);
      expect(state.tafsirBlocksForAyah('tf-2', 4), isEmpty);

      // Footnote & cross-ref resolution.
      final fn = ctrl.resolveFootnote(
        packId: 'tr-1',
        sura: 2,
        ayah: 1,
        footnoteId: 'fn1',
      );
      expect(fn?.text, contains('[TR1-FN]'));

      final crossRef = ctrl.loadCrossRefPreview(sura: 2, startAyah: 3, endAyah: 4);
      expect(crossRef.length, 2);
      expect(crossRef.first.translationText, contains('[TR2 2:3]'));

      // Comparison mode loads all 3 installed translations in persisted order.
      final compared = ctrl.loadAllTranslationsForAyah(2, 1);
      expect(compared.length, 3);
      expect(compared.first.pack.packId, 'tr-3');

      container.dispose();
    } finally {
      reg.dispose();
      userDb.dispose();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });

  testWidgets('ReaderScreen renders 3 translations + 2 tafsirs, footnote & compare sheets', (
    WidgetTester tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('minevra_multi_ui_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    final settingsRepo = UserSettingsRepository(userDb.db);
    final reg = PackRegistry(userDb.db);
    final now = DateTime.now().millisecondsSinceEpoch;

    try {
      final qPath = _createSyntheticQuranPack(tempDir);
      final tr1 = _createSyntheticTranslationPack(
        tempDir,
        packId: 'tr-1',
        title: 'Meal Bir',
        author: 'Mütercim 1',
        prefix: 'TR1',
      );
      final tr2 = _createSyntheticTranslationPack(
        tempDir,
        packId: 'tr-2',
        title: 'Meal İki',
        author: 'Mütercim 2',
        prefix: 'TR2',
      );
      final tr3 = _createSyntheticTranslationPack(
        tempDir,
        packId: 'tr-3',
        title: 'Meal Üç',
        author: 'Mütercim 3',
        prefix: 'TR3',
      );
      final longBody = List<String>.generate(
        25,
        (int i) => 'Paragraf ${i + 1}: Hacimli sentetik tefsir açıklaması.',
      ).join('\n\n');
      final tf1 = _createSyntheticTafsirPack(
        tempDir,
        packId: 'tf-1',
        title: 'Büyük Tefsir 1',
        startAyah: 1,
        endAyah: 5,
        body: longBody,
      );
      final tf2 = _createSyntheticTafsirPack(
        tempDir,
        packId: 'tf-2',
        title: 'Kısa Tefsir 2',
        startAyah: 1,
        endAyah: 2,
        body: 'İkinci tefsir bloğu.',
      );

      void register(String id, PackType type, String title, String path, int order) {
        reg.registerPack(
          InstalledPack(
            packId: id,
            type: type,
            lang: type == PackType.quran ? 'ar' : 'tr',
            title: title,
            author: 'Author',
            version: '1.0.0',
            schemaVersion: 1,
            filePath: path,
            sizeBytes: File(path).lengthSync(),
            sha256: 'sha-$id',
            license: 'CC0-1.0',
            source: 'synthetic',
            sortOrder: order,
            installedAt: now,
            updatedAt: now,
          ),
        );
      }

      register('syn-quran', PackType.quran, 'Synthetic Quran', qPath, 0);
      register('tr-1', PackType.translation, 'Meal Bir', tr1, 0);
      register('tr-2', PackType.translation, 'Meal İki', tr2, 1);
      register('tr-3', PackType.translation, 'Meal Üç', tr3, 2);
      register('tf-1', PackType.tafsir, 'Büyük Tefsir 1', tf1, 0);
      register('tf-2', PackType.tafsir, 'Kısa Tefsir 2', tf2, 1);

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

      // Enable 3 translations + 2 tafsirs simultaneously.
      final element = tester.element(find.byType(ReaderScreen));
      final container = ProviderScope.containerOf(element);
      final ctrl = container.read(readerProvider.notifier);
      ctrl.toggleTranslationPack('tr-2');
      ctrl.toggleTranslationPack('tr-3');
      ctrl.toggleTafsirPack('tf-1');
      ctrl.toggleTafsirPack('tf-2');
      await tester.pumpAndSettle();

      // Verify parallel translations and range-labeled tafsir accordions appear.
      expect(find.textContaining('Meal Bir'), findsWidgets);
      expect(find.textContaining('Meal İki'), findsWidgets);
      expect(find.textContaining('Büyük Tefsir 1'), findsWidgets);
      expect(find.textContaining('2:1–5 için açıklama'), findsWidgets);

      // Tap footnote pill `fn1` to open footnote preview without leaving page.
      await tester.tap(find.text('fn1').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Dipnot açıklaması'), findsOneWidget);
      Navigator.of(tester.element(find.textContaining('Dipnot açıklaması')))
          .pop();
      await tester.pumpAndSettle();

      // Open sura info card by tapping sura header.
      await tester.tap(find.text('2. Test Sure 2').first);
      await tester.pumpAndSettle();
      expect(find.text('Synthetic main theme'), findsOneWidget);
    } finally {
      reg.dispose();
      userDb.dispose();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });
}
