import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/data/packs/pack_models.dart';
import 'package:minevraquran/data/packs/pack_registry.dart';
import 'package:minevraquran/data/user_db/user_database.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late UserDatabase userDb;
  late PackRegistry registry;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('minevra_packs_test_');
    final dbPath = p.join(tempDir.path, 'user.db');
    userDb = UserDatabase.openAt(
      dbPath: dbPath,
      migrations: UserDatabase.loadDiskMigrations(),
    );
    registry = PackRegistry(userDb.db);
  });

  tearDown(() {
    registry.dispose();
    userDb.dispose();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('lists installed packs and queries synthetic quran, translation, and tafsir packs', () {
    final now = DateTime.now().millisecondsSinceEpoch;

    registry.registerPack(
      InstalledPack(
        packId: 'test-quran-ar',
        type: PackType.quran,
        lang: 'ar',
        title: 'Test Quran Pack',
        version: '1.0.0',
        schemaVersion: 1,
        filePath: 'test/fixtures/packs/test_quran.sqlite',
        sizeBytes: File('test/fixtures/packs/test_quran.sqlite').lengthSync(),
        sha256: 'dummy-sha-quran',
        license: 'CC0-1.0',
        source: 'synthetic-test-fixture',
        installedAt: now,
        updatedAt: now,
      ),
    );
    registry.registerPack(
      InstalledPack(
        packId: 'test-translation-tr',
        type: PackType.translation,
        lang: 'tr',
        title: 'Test Meal TR',
        version: '1.0.0',
        schemaVersion: 1,
        filePath: 'test/fixtures/packs/test_translation_tr.sqlite',
        sizeBytes: File('test/fixtures/packs/test_translation_tr.sqlite').lengthSync(),
        sha256: 'dummy-sha-tr',
        license: 'CC0-1.0',
        source: 'synthetic-test-fixture',
        installedAt: now,
        updatedAt: now,
      ),
    );
    registry.registerPack(
      InstalledPack(
        packId: 'test-tafsir-tr',
        type: PackType.tafsir,
        lang: 'tr',
        title: 'Test Tefsir TR',
        version: '1.0.0',
        schemaVersion: 1,
        filePath: 'test/fixtures/packs/test_tafsir_tr.sqlite',
        sizeBytes: File('test/fixtures/packs/test_tafsir_tr.sqlite').lengthSync(),
        sha256: 'dummy-sha-tafsir',
        license: 'CC0-1.0',
        source: 'synthetic-test-fixture',
        installedAt: now,
        updatedAt: now,
      ),
    );

    expect(registry.listAll().length, 3);
    expect(registry.listByType(PackType.quran).length, 1);
    expect(registry.listByLang('tr').length, 2);

    // Quran pack: sura metadata, page/juz queries, and FTS5 search.
    final quranReader = registry.openReader('test-quran-ar');
    final suras = quranReader.getSuras();
    expect(suras.length, 2);
    expect(suras.first.nameTr, 'Test Sure 1');
    expect(quranReader.getAyahsByPage(1).length, 3);
    expect(quranReader.getAyahsByJuz(1).length, 5);
    expect(quranReader.searchAyahs('كتاب').first.ayah, 2);

    // Translation pack: verses, footnotes, and FTS5 search.
    final trReader = registry.openReader('test-translation-tr');
    expect(trReader.getTranslationBySura(1).length, 3);
    expect(trReader.getFootnotesByAyah(1, 1).first.id, 'f1');
    expect(trReader.searchTranslation('hikaye').first.ayah, 1);

    // Tafsir pack: range-based block lookup (1:1-2 matches both ayah 1 and 2).
    final tafsirReader = registry.openReader('test-tafsir-tr');
    final ayah1Blocks = tafsirReader.getTafsirForAyah(1, 1);
    final ayah2Blocks = tafsirReader.getTafsirForAyah(1, 2);
    expect(ayah1Blocks.length, 1);
    expect(ayah2Blocks.length, 1);
    expect(ayah1Blocks.first.id, ayah2Blocks.first.id);
    expect(tafsirReader.searchTafsir('birlesik').first.endAyah, 2);
  });

  test('throws UnsupportedPackSchemaException without deleting the pack file', () {
    final now = DateTime.now().millisecondsSinceEpoch;
    final packPath = 'test/fixtures/packs/test_quran.sqlite';

    registry.registerPack(
      InstalledPack(
        packId: 'future-pack',
        type: PackType.quran,
        lang: 'ar',
        title: 'Future Pack',
        version: '2.0.0',
        schemaVersion: 99,
        filePath: packPath,
        sizeBytes: 123,
        sha256: 'dummy',
        license: 'CC0-1.0',
        source: 'synthetic',
        installedAt: now,
        updatedAt: now,
      ),
    );

    expect(
      () => registry.openReader('future-pack'),
      throwsA(isA<UnsupportedPackSchemaException>()),
    );
    expect(File(packPath).existsSync(), isTrue);
  });
}
