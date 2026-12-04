import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/theme/app_theme.dart';
import 'package:minevraquran/core/utils/semver.dart';
import 'package:minevraquran/data/catalog/catalog_client.dart';
import 'package:minevraquran/data/catalog/catalog_models.dart';
import 'package:minevraquran/data/download/pack_download_manager.dart';
import 'package:minevraquran/data/download/pack_installer_worker.dart';
import 'package:minevraquran/data/packs/pack_models.dart';
import 'package:minevraquran/data/packs/pack_registry.dart';
import 'package:minevraquran/data/user_db/user_database.dart';
import 'package:minevraquran/data/user_db/user_settings_repository.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late String dbPath;
  late String packsRoot;
  late UserDatabase userDb;
  late PackRegistry registry;
  late UserSettingsRepository settingsRepo;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('minevra_adim4_test_');
    dbPath = p.join(tempDir.path, 'user.db');
    packsRoot = p.join(tempDir.path, 'packs');
    userDb = UserDatabase.openAt(
      dbPath: dbPath,
      migrations: UserDatabase.loadDiskMigrations(),
    );
    registry = PackRegistry(userDb.db);
    settingsRepo = UserSettingsRepository(userDb.db);
  });

  tearDown(() {
    registry.dispose();
    userDb.dispose();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('SemVer compares versions accurately for update badge', () {
    expect(SemVer.isNewer(installed: '1.0.0', candidate: '1.0.1'), isTrue);
    expect(SemVer.isNewer(installed: '1.2.0', candidate: '2.0.0'), isTrue);
    expect(SemVer.isNewer(installed: '1.0.0', candidate: '1.0.0'), isFalse);
    expect(SemVer.isNewer(installed: '1.2.0', candidate: '1.1.9'), isFalse);
  });

  test('resumes interrupted download via HTTP Range and persists across restart', () async {
    const fixtureDir = 'test/fixtures/quran_data_dist';
    final catalogRaw =
        File(p.join(fixtureDir, 'catalog.json')).readAsStringSync();
    final catalogJson = jsonDecode(catalogRaw) as Map<String, Object?>;
    final rawPacks = catalogJson['packs']! as List<Object?>;
    final quranEntry = rawPacks
        .cast<Map<String, Object?>>()
        .firstWhere((Map<String, Object?> e) => e['id'] == 'test-quran-ar');

    final gzBytes = File(
      p.join(fixtureDir, 'test-quran-ar-1.0.0.sqlite.gz'),
    ).readAsBytesSync();

    var requestCount = 0;
    String? seenRangeHeader;

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest req) async {
      requestCount++;
      if (req.uri.path == '/catalog.json') {
        final modified = <String, Object?>{
          'catalog_version': 1,
          'updated_at': '2026-12-04T00:00:00Z',
          'packs': <Object?>[
            <String, Object?>{
              ...quranEntry,
              'url': 'http://127.0.0.1:${server.port}/pack.sqlite.gz',
            },
          ],
        };
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode(modified));
        await req.response.close();
        return;
      }

      if (req.uri.path == '/pack.sqlite.gz') {
        final range = req.headers.value(HttpHeaders.rangeHeader);
        if (range == null) {
          // First attempt: detach raw socket before writing headers, send half body, then close.
          final half = gzBytes.length ~/ 2;
          final socket = await req.response.detachSocket(writeHeaders: false);
          socket.add(
            utf8.encode(
              'HTTP/1.1 200 OK\r\n'
              'Content-Length: ${gzBytes.length}\r\n'
              'Connection: close\r\n'
              '\r\n',
            ),
          );
          socket.add(gzBytes.sublist(0, half));
          await socket.flush();
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await socket.close();
          return;
        }

        // Second attempt: honor Range header and send remaining bytes.
        seenRangeHeader = range;
        final start =
            int.parse(range.replaceFirst('bytes=', '').replaceFirst('-', ''));
        final slice = gzBytes.sublist(start);
        req.response.statusCode = HttpStatus.partialContent;
        req.response.contentLength = slice.length;
        req.response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-${gzBytes.length - 1}/${gzBytes.length}',
        );
        req.response.add(slice);
        await req.response.close();
      }
    });

    try {
      final dio = Dio();
      final client = CatalogClient(
        dio: dio,
        settingsRepository: settingsRepo,
        defaultCatalogUrl: 'http://127.0.0.1:${server.port}/catalog.json',
      );

      final fetched = await client.fetchCatalog();
      expect(fetched.fromCache, isFalse);
      expect(fetched.packs.length, 1);

      final pack = fetched.packs.first;
      final manager = PackDownloadManager(
        dio: dio,
        registry: registry,
        packsRootDir: packsRoot,
      );

      // 1st attempt drops mid-stream.
      await expectLater(
        () => manager.downloadAndInstall(pack),
        throwsA(isA<Object>()),
      );
      expect(registry.findById(pack.id), isNull);

      // 2nd attempt resumes from .part via Range header and installs atomically.
      final installed = await manager.downloadAndInstall(pack);
      expect(installed, isNotNull);
      expect(seenRangeHeader, startsWith('bytes='));
      expect(requestCount, greaterThanOrEqualTo(3));
      expect(File(installed!.filePath).existsSync(), isTrue);

      // Save settings & simulate app restart by closing and reopening user.db.
      settingsRepo.saveThemeMode(AppThemeMode.amoled);
      settingsRepo.saveLocale(const Locale('en'));
      settingsRepo.saveOnboardingCompleted(true);

      registry.dispose();
      userDb.dispose();

      userDb = UserDatabase.openAt(
        dbPath: dbPath,
        migrations: UserDatabase.loadDiskMigrations(),
      );
      registry = PackRegistry(userDb.db);
      settingsRepo = UserSettingsRepository(userDb.db);

      final persistedPack = registry.findById('test-quran-ar');
      expect(persistedPack, isNotNull);
      expect(persistedPack!.version, '1.0.0');

      final reader = registry.openReader('test-quran-ar');
      expect(reader.getSuras().length, 2);

      final persistedSettings = settingsRepo.load();
      expect(persistedSettings.themeMode, AppThemeMode.amoled);
      expect(persistedSettings.locale, const Locale('en'));
      expect(persistedSettings.onboardingCompleted, isTrue);

      // Offline catalog fallback returns cached pack.
      await server.close(force: true);
      final offlineClient = CatalogClient(
        dio: dio,
        settingsRepository: settingsRepo,
        defaultCatalogUrl: 'http://127.0.0.1:1/catalog.json',
      );
      final offlineCatalog = await offlineClient.fetchCatalog();
      expect(offlineCatalog.fromCache, isTrue);
      expect(offlineCatalog.packs.length, 1);
    } finally {
      await server.close(force: true);
    }
  });

  test('rejects corrupted sha256 download and never installs it', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest req) async {
      req.response.statusCode = HttpStatus.ok;
      req.response.add(utf8.encode('corrupted-not-even-gzip-bytes'));
      await req.response.close();
    });

    try {
      final manager = PackDownloadManager(
        dio: Dio(),
        registry: registry,
        packsRootDir: packsRoot,
      );

      final badPack = CatalogPack(
        id: 'corrupt-pack',
        type: PackType.translation,
        lang: 'tr',
        title: 'Corrupt Pack',
        version: '1.0.0',
        schemaVersion: 1,
        sizeBytes: 100,
        compressedSize: 29,
        sha256:
            '0000000000000000000000000000000000000000000000000000000000000000',
        license: 'CC0-1.0',
        source: 'test',
        url: 'http://127.0.0.1:${server.port}/bad.sqlite.gz',
      );

      await expectLater(
        () => manager.downloadAndInstall(badPack),
        throwsA(isA<PackValidationException>()),
      );
      expect(registry.findById('corrupt-pack'), isNull);
    } finally {
      await server.close(force: true);
    }
  });

  test('imports local BYOD .sqlite.gz pack, calculates storage, and deletes cleanly', () async {
    final manager = PackDownloadManager(
      dio: Dio(),
      registry: registry,
      packsRootDir: packsRoot,
    );

    final imported = await manager.importLocalPack(
      'test/fixtures/quran_data_dist/test-translation-tr-1.0.0.sqlite.gz',
    );
    expect(imported.packId, 'test-translation-tr');
    expect(File(imported.filePath).existsSync(), isTrue);
    expect(manager.calculateTotalStorageBytes(), greaterThan(0));

    manager.deleteInstalledPack('test-translation-tr');
    expect(registry.findById('test-translation-tr'), isNull);
    expect(File(imported.filePath).existsSync(), isFalse);
    expect(manager.calculateTotalStorageBytes(), 0);
  });
}
