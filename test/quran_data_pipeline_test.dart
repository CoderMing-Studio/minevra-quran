import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/data/packs/pack_models.dart';
import 'package:minevraquran/data/packs/pack_reader.dart';
import 'package:minevraquran/data/packs/pack_registry.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('minevra_quran_data_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('verifies minevra-quran-data catalog sha256 and opens all built packs in PackReader', () {
    const distDir = 'test/fixtures/quran_data_dist';
    final catalogRaw = File(p.join(distDir, 'catalog.json')).readAsStringSync();
    final catalog = jsonDecode(catalogRaw) as Map<String, Object?>;
    final packs = catalog['packs']! as List<Object?>;

    expect(packs.length, 3);

    for (final rawEntry in packs) {
      final entry = rawEntry! as Map<String, Object?>;
      final id = entry['id']! as String;
      final type = PackType.fromWire(entry['type']! as String);
      final version = entry['version']! as String;
      final expectedSha256 = entry['sha256']! as String;
      final expectedCompressedSize = entry['compressed_size']! as int;
      final expectedSizeBytes = entry['size_bytes']! as int;

      final gzFile = File(p.join(distDir, '$id-$version.sqlite.gz'));
      expect(gzFile.existsSync(), isTrue, reason: 'Missing $gzFile');

      final gzBytes = gzFile.readAsBytesSync();
      expect(gzBytes.length, expectedCompressedSize);
      expect(sha256.convert(gzBytes).toString(), expectedSha256);

      final sqliteBytes = gzip.decode(gzBytes);
      expect(sqliteBytes.length, expectedSizeBytes);

      final unpackedPath = p.join(tempDir.path, '$id-$version.sqlite');
      File(unpackedPath).writeAsBytesSync(sqliteBytes);

      final reader = PackReader.openReadOnly(
        packId: id,
        filePath: unpackedPath,
        maxSupportedSchemaVersion: PackRegistry.maxSupportedSchemaVersion,
      );

      try {
        final meta = reader.readMeta();
        expect(meta.packId, id);
        expect(meta.type, type);
        expect(meta.version, version);
        expect(meta.license, isNotEmpty);
        expect(meta.source, isNotEmpty);

        if (type == PackType.quran) {
          final suras = reader.getSuras();
          expect(suras.length, 2);
          expect(reader.getAyahsByPage(1).length, 3);
          expect(reader.searchAyahs('كتاب').first.ayah, 2);

          // Independently verify canonical text_sha256 matches catalog & meta.
          final allAyahs = <AyahRecord>[
            ...reader.getAyahsBySura(1),
            ...reader.getAyahsBySura(2),
          ];
          final buffer = StringBuffer();
          for (final a in allAyahs) {
            buffer.write('${a.sura}:${a.ayah}|${a.textUthmani}\n');
          }
          final computedTextSha =
              sha256.convert(utf8.encode(buffer.toString())).toString();
          expect(computedTextSha, entry['text_sha256']);
          expect(computedTextSha, meta.textSha256);
        } else if (type == PackType.translation) {
          expect(reader.getTranslationBySura(1).length, 3);
          expect(reader.getFootnotesByAyah(1, 1).first.id, 'f1');
          expect(reader.searchTranslation('hikaye').first.ayah, 1);
        } else if (type == PackType.tafsir) {
          final blocks = reader.getTafsirForAyah(1, 2);
          expect(blocks.length, 1);
          expect(blocks.first.startAyah, 1);
          expect(blocks.first.endAyah, 2);
          expect(reader.searchTafsir('birlesik').first.endAyah, 2);
        }
      } finally {
        reader.dispose();
      }
    }
  });
}
