import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/l10n/generated/app_localizations.dart';
import 'package:minevraquran/core/theme/app_theme.dart';
import 'package:minevraquran/data/download/pack_download_manager.dart';
import 'package:minevraquran/data/packs/pack_models.dart';
import 'package:minevraquran/data/packs/pack_registry.dart';
import 'package:minevraquran/data/update/app_update_checker.dart';
import 'package:minevraquran/data/user_db/memorization_repository.dart';
import 'package:minevraquran/data/user_db/user_backup_service.dart';
import 'package:minevraquran/data/user_db/user_database.dart';
import 'package:minevraquran/data/user_db/user_settings_repository.dart';
import 'package:minevraquran/features/library/library_state.dart';
import 'package:minevraquran/features/settings/about_screen.dart';
import 'package:minevraquran/features/settings/app_settings_state.dart';
import 'package:minevraquran/features/settings/settings_screen.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

class _FakeReleaseAdapter implements HttpClientAdapter {
  _FakeReleaseAdapter(this.payload);

  final Map<String, Object?> payload;
  int requestCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    final bytes = utf8.encode(jsonEncode(payload));
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('minevra_step12_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test(
    'full backup & clean-install restore preserves all user data in replace and merge modes',
    () {
      final migrations = UserDatabase.loadDiskMigrations();
      final sourceDbPath = p.join(tempDir.path, 'source_user.db');
      final cleanDbPath = p.join(tempDir.path, 'clean_user.db');
      final now = DateTime.utc(2026, 12, 4, 12, 0);
      final nowMs = now.millisecondsSinceEpoch;

      // 1. Populate source user.db across all user tables + installed_packs.
      final srcDb = UserDatabase.openAt(
        dbPath: sourceDbPath,
        migrations: migrations,
      );
      final srcSettings = UserSettingsRepository(srcDb.db);
      srcSettings.saveThemeMode(AppThemeMode.amoled);
      srcSettings.saveLocale(const Locale('en'));
      srcSettings.saveReduceMotion(true);

      srcDb.db.execute(
        'INSERT INTO tracks(id, title, mode, current_sura, current_ayah, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
        <Object?>['t-1', 'Hatim Test', 'sura', 2, 10, nowMs, nowMs],
      );
      srcDb.db.execute(
        'INSERT INTO reading_progress(track_id, sura, ayah, page, juz, completed_at) VALUES (?, ?, ?, ?, ?, ?)',
        <Object?>['t-1', 2, 10, 3, 1, nowMs],
      );
      srcDb.db.execute(
        'INSERT INTO notes(id, sura, start_ayah, end_ayah, title, body_md, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        <Object?>['n-1', 1, 1, 1, 'Backup Note', '**Saved** text', nowMs, nowMs],
      );
      srcDb.db.execute(
        'INSERT INTO tags(id, name, created_at) VALUES (?, ?, ?)',
        <Object?>['tag-1', 'sabir', nowMs],
      );
      srcDb.db.execute(
        'INSERT INTO ayah_tags(sura, ayah, tag_id, created_at) VALUES (?, ?, ?, ?)',
        <Object?>[1, 1, 'tag-1', nowMs],
      );
      srcDb.db.execute(
        'INSERT INTO highlights(id, sura, ayah, color, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
        <Object?>['hl-1', 1, 1, 'amber', nowMs, nowMs],
      );
      srcDb.db.execute(
        'INSERT INTO favorites(sura, ayah, created_at) VALUES (?, ?, ?)',
        <Object?>[1, 1, nowMs],
      );
      srcDb.db.execute(
        'INSERT INTO bookmarks(id, title, sura, ayah, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
        <Object?>['bm-1', 'Sabah', 2, 5, nowMs, nowMs],
      );
      srcDb.db.execute(
        'INSERT INTO collections(id, title, created_at, updated_at) VALUES (?, ?, ?, ?)',
        <Object?>['col-1', 'Dualar', nowMs, nowMs],
      );
      srcDb.db.execute(
        'INSERT INTO collection_items(collection_id, sura, start_ayah, end_ayah, sort_order, created_at) VALUES (?, ?, ?, ?, ?, ?)',
        <Object?>['col-1', 1, 1, 2, 0, nowMs],
      );
      final srcMem = MemorizationRepository(srcDb.db);
      srcMem.addAyahRange(sura: 1, startAyah: 1, endAyah: 2, now: now);
      srcMem.recordReview(1, 1, ReviewRating.good, now: now);

      final srcRegistry = PackRegistry(srcDb.db);
      srcRegistry.registerPack(
        InstalledPack(
          packId: 'test-quran-ar',
          type: PackType.quran,
          lang: 'ar',
          title: 'Test Quran Pack',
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

      final backupBytes =
          UserBackupService(srcDb.db).exportToGzipBytes(now: now);
      srcDb.dispose();

      // 2. Restore into a brand-new clean user.db (replace mode).
      final cleanDb = UserDatabase.openAt(
        dbPath: cleanDbPath,
        migrations: migrations,
      );
      final report = UserBackupService(cleanDb.db).restoreFromBytes(
        backupBytes,
        mode: BackupRestoreMode.replace,
      );

      expect(report.totalRestoredRows, greaterThan(10));
      expect(report.missingPacks.length, 1);
      expect(report.missingPacks.first.packId, 'test-quran-ar');

      final restoredSettings = UserSettingsRepository(cleanDb.db).load();
      expect(restoredSettings.themeMode, AppThemeMode.amoled);
      expect(restoredSettings.locale, const Locale('en'));
      expect(restoredSettings.reduceMotion, isTrue);

      expect(cleanDb.db.select('SELECT id FROM notes').length, 1);
      expect(cleanDb.db.select('SELECT id FROM tags').length, 1);
      expect(cleanDb.db.select('SELECT id FROM highlights').length, 1);
      expect(cleanDb.db.select('SELECT sura FROM favorites').length, 1);
      expect(cleanDb.db.select('SELECT id FROM bookmarks').length, 1);
      expect(cleanDb.db.select('SELECT id FROM collections').length, 1);
      expect(
        MemorizationRepository(cleanDb.db).getEntry(1, 1)?.box,
        2,
      );

      // 3. Add a local note and restore again in MERGE mode -> local note survives!
      cleanDb.db.execute(
        'INSERT INTO notes(id, sura, start_ayah, end_ayah, title, body_md, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        <Object?>['n-local', 2, 1, 1, 'Local Only', 'Keep me', nowMs, nowMs],
      );
      UserBackupService(cleanDb.db).restoreFromBytes(
        backupBytes,
        mode: BackupRestoreMode.merge,
      );
      expect(cleanDb.db.select('SELECT id FROM notes').length, 2);
      cleanDb.dispose();
    },
  );

  test(
    'resilience: unsupported pack schema warns without deleting pack & stale partial downloads are cleaned',
    () {
      final dbPath = p.join(tempDir.path, 'resilience_user.db');
      final userDb = UserDatabase.openAt(
        dbPath: dbPath,
        migrations: UserDatabase.loadDiskMigrations(),
      );
      final registry = PackRegistry(userDb.db);

      // Create a pack file with schema_version = 99 (newer than app supports).
      final futurePackPath = p.join(tempDir.path, 'future_pack.sqlite');
      final packDb = sqlite3.open(futurePackPath);
      packDb.execute('CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);');
      packDb.execute("INSERT INTO meta VALUES ('schema_version', '99');");
      packDb.dispose();

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      registry.registerPack(
        InstalledPack(
          packId: 'future-pack',
          type: PackType.translation,
          lang: 'tr',
          title: 'Future Pack',
          version: '2.0.0',
          schemaVersion: 99,
          filePath: futurePackPath,
          sizeBytes: 512,
          sha256: 'sha-future',
          license: 'CC0-1.0',
          source: 'synthetic',
          installedAt: nowMs,
          updatedAt: nowMs,
        ),
      );

      expect(
        () => registry.openReader('future-pack'),
        throwsA(isA<UnsupportedPackSchemaException>()),
      );
      // Critical safety guarantee: pack file and DB record are NEVER deleted.
      expect(File(futurePackPath).existsSync(), isTrue);
      expect(registry.findById('future-pack'), isNotNull);

      // Stale partial download cleanup test.
      final packsRoot = p.join(tempDir.path, 'packs');
      final tmpDir = Directory(p.join(packsRoot, '.tmp'))
        ..createSync(recursive: true);
      final stalePart = File(p.join(tmpDir.path, 'old-pack-1.0.0.sqlite.gz.part'))
        ..writeAsBytesSync(List<int>.filled(64, 1));
      final staleTempDb = File(p.join(tmpDir.path, 'old-pack-1.0.0.installing.sqlite'))
        ..writeAsBytesSync(List<int>.filled(32, 2));

      final manager = PackDownloadManager(
        dio: Dio(),
        registry: registry,
        packsRootDir: packsRoot,
      );
      final cleaned = manager.cleanupStalePartialDownloads(
        maxAge: Duration.zero,
        now: DateTime.now().add(const Duration(seconds: 5)),
      );
      expect(cleaned.removedFiles, 2);
      expect(cleaned.freedBytes, 96);
      expect(stalePart.existsSync(), isFalse);
      expect(staleTempDb.existsSync(), isFalse);

      userDb.dispose();
    },
  );

  test('AppUpdateChecker parses GitHub Releases payload and detects newer APK', () async {
    final adapter = _FakeReleaseAdapter(<String, Object?>{
      'tag_name': 'v1.2.0',
      'html_url': 'https://github.com/CoderMing-Studio/minevra-quran/releases/tag/v1.2.0',
      'body': 'Release notes',
      'assets': <Object?>[
        <String, Object?>{
          'name': 'minevra-quran-v1.2.0.apk',
          'browser_download_url':
              'https://github.com/CoderMing-Studio/minevra-quran/releases/download/v1.2.0/minevra-quran-v1.2.0.apk',
        },
      ],
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final checker = AppUpdateChecker(dio: dio);

    final info = await checker.checkLatest(currentVersion: '0.1.0');
    expect(adapter.requestCount, 1);
    expect(info.hasUpdate, isTrue);
    expect(info.latestVersion, '1.2.0');
    expect(info.apkDownloadUrl, endsWith('.apk'));
  });

  testWidgets('SettingsScreen defaults update check OFF and AboutScreen lists pack licenses', (
    WidgetTester tester,
  ) async {
    final dbPath = p.join(tempDir.path, 'widget_user.db');
    final userDb = UserDatabase.openAt(
      dbPath: dbPath,
      migrations: UserDatabase.loadDiskMigrations(),
    );
    final settingsRepo = UserSettingsRepository(userDb.db);
    final registry = PackRegistry(userDb.db);
    final nowMs = DateTime.utc(2026, 12, 4).millisecondsSinceEpoch;
    final adapter = _FakeReleaseAdapter(<String, Object?>{});
    final dio = Dio()..httpClientAdapter = adapter;

    try {
      registry.registerPack(
        InstalledPack(
          packId: 'test-quran-ar',
          type: PackType.quran,
          lang: 'ar',
          title: "Sentetik Kur'an Paketi",
          author: 'Test Kurumu',
          version: '1.0.0',
          schemaVersion: 1,
          filePath: 'test/fixtures/packs/test_quran.sqlite',
          sizeBytes: 1024,
          sha256: 'sha-q',
          license: 'CC0-1.0',
          source: 'https://example.org/synthetic',
          installedAt: nowMs,
          updatedAt: nowMs,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            userDatabaseProvider.overrideWithValue(userDb),
            userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
            appUpdateCheckerProvider.overrideWithValue(
              AppUpdateChecker(dio: dio),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: AppTheme.paper(),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Update check is OFF by default and makes zero background network calls.
      expect(adapter.requestCount, 0);
      expect(find.text('Güncellemeleri denetle'), findsNothing);

      // AboutScreen lists installed pack title, license, and source.
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey<String>('about_scope'),
          overrides: <Override>[
            userDatabaseProvider.overrideWithValue(userDb),
            userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          ],
          child: MaterialApp(
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: AppTheme.paper(),
            home: const AboutScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Sentetik Kur'an Paketi"), findsOneWidget);
      expect(find.textContaining('CC0-1.0'), findsOneWidget);
      expect(find.textContaining('https://example.org/synthetic'), findsOneWidget);
    } finally {
      userDb.dispose();
    }
  });
}
