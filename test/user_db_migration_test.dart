import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/theme/app_theme.dart';
import 'package:minevraquran/data/user_db/user_database.dart';
import 'package:minevraquran/data/user_db/user_db_migrator.dart';
import 'package:minevraquran/data/user_db/user_settings_repository.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('minevra_user_db_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('migrates populated v1 user.db to v2 while preserving all data and rolls back broken v3', () {
    final dbPath = p.join(tempDir.path, 'user.db');
    final allDiskMigrations = UserDatabase.loadDiskMigrations();
    final v1Migrations = allDiskMigrations
        .where((SqlMigration m) => m.version == 1)
        .toList(growable: false);

    // 1. Open v1 and populate user tables.
    final v1Db = UserDatabase.openAt(dbPath: dbPath, migrations: v1Migrations);
    expect(v1Db.schemaVersion, 1);

    final settingsRepo = UserSettingsRepository(v1Db.db);
    settingsRepo.saveThemeMode(AppThemeMode.sepia);
    settingsRepo.saveLocale(const Locale('ar'));
    settingsRepo.saveReduceMotion(true);

    final now = DateTime.now().millisecondsSinceEpoch;
    v1Db.db.execute(
      'INSERT INTO tracks(id, title, mode, created_at, updated_at) VALUES (?, ?, ?, ?, ?)',
      <Object?>['track-1', 'Ramazan Hatmi', 'juz', now, now],
    );
    v1Db.db.execute(
      'INSERT INTO reading_progress(track_id, sura, ayah, page, juz, completed_at) VALUES (?, ?, ?, ?, ?, ?)',
      <Object?>['track-1', 1, 1, 1, 1, now],
    );
    v1Db.db.execute(
      'INSERT INTO notes(id, sura, start_ayah, end_ayah, title, body_md, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      <Object?>['note-1', 1, 1, 2, 'Not Başlığı', '**Test** notu', now, now],
    );
    v1Db.db.execute(
      'INSERT INTO tags(id, name, created_at) VALUES (?, ?, ?)',
      <Object?>['tag-1', 'dua', now],
    );
    v1Db.db.execute(
      'INSERT INTO ayah_tags(sura, ayah, tag_id, created_at) VALUES (?, ?, ?, ?)',
      <Object?>[1, 1, 'tag-1', now],
    );
    v1Db.db.execute(
      'INSERT INTO bookmarks(id, title, sura, ayah, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
      <Object?>['bm-1', 'Kaldığım Yer', 2, 1, now, now],
    );
    v1Db.dispose();

    // 2. Upgrade to real v2 (002_study_workspace.sql).
    final v2Db =
        UserDatabase.openAt(dbPath: dbPath, migrations: allDiskMigrations);
    expect(v2Db.schemaVersion, 2);

    // Pre-migration backup must exist.
    expect(File(UserDbMigrator.backupPathFor(dbPath, 1)).existsSync(), isTrue);

    // Verify all v1 data survived untouched and v2 columns/tables exist.
    final loadedSettings = UserSettingsRepository(v2Db.db).load();
    expect(loadedSettings.themeMode, AppThemeMode.sepia);
    expect(loadedSettings.locale, const Locale('ar'));
    expect(loadedSettings.reduceMotion, isTrue);

    final notes = v2Db.db.select(
      'SELECT id, title, body_md, source_pack_id, tafsir_block_id FROM notes',
    );
    expect(notes.length, 1);
    expect(notes.first['title'], 'Not Başlığı');
    expect(notes.first['body_md'], '**Test** notu');
    expect(notes.first['source_pack_id'], isNull);

    final progress =
        v2Db.db.select('SELECT track_id, sura, ayah FROM reading_progress');
    expect(progress.length, 1);
    expect(progress.first['track_id'], 'track-1');

    final bookmarks =
        v2Db.db.select('SELECT title, sura, ayah FROM bookmarks');
    expect(bookmarks.length, 1);
    expect(bookmarks.first['title'], 'Kaldığım Yer');
    v2Db.dispose();

    // 3. Failing v3 migration must roll back and restore v2 backup.
    final brokenV3Migrations = <SqlMigration>[
      ...allDiskMigrations,
      const SqlMigration(
        version: 3,
        name: '003_broken.sql',
        sql: 'ALTER TABLE non_existent_table ADD COLUMN oops INTEGER;',
      ),
    ];

    expect(
      () => UserDatabase.openAt(dbPath: dbPath, migrations: brokenV3Migrations),
      throwsA(
        isA<UserDbMigrationException>().having(
          (UserDbMigrationException e) => e.restoredFromBackup,
          'restoredFromBackup',
          isTrue,
        ),
      ),
    );

    // Reopen at v2 and verify intact data.
    final recoveredDb =
        UserDatabase.openAt(dbPath: dbPath, migrations: allDiskMigrations);
    expect(recoveredDb.schemaVersion, 2);
    expect(recoveredDb.db.select('SELECT id FROM notes').length, 1);
    recoveredDb.dispose();
  });
}
