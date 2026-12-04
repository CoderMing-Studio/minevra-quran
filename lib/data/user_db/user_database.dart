import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../core/app_info.dart';
import 'user_db_migrator.dart';

/// Holds the active `user.db` SQLite connection and migration registry.
class UserDatabase {
  UserDatabase._({
    required this.path,
    required this.db,
  });

  final String path;
  final Database db;

  static const List<({int version, String assetPath, String name})>
      _migrationManifest = <({int version, String assetPath, String name})>[
    (
      version: 1,
      name: '001_init.sql',
      assetPath: 'lib/data/user_db/migrations/001_init.sql',
    ),
    (
      version: 2,
      name: '002_study_workspace.sql',
      assetPath: 'lib/data/user_db/migrations/002_study_workspace.sql',
    ),
    (
      version: 3,
      name: '003_memorization.sql',
      assetPath: 'lib/data/user_db/migrations/003_memorization.sql',
    ),
  ];

  /// Opens `user.db` under the platform Application Support directory.
  static Future<UserDatabase> openDefault({
    UserDbMigrator migrator = const UserDbMigrator(),
  }) async {
    final supportDir = await getApplicationSupportDirectory();
    final dbPath = p.join(supportDir.path, AppInfo.userDbFileName);
    final migrations = await loadAssetMigrations();
    return openAt(dbPath: dbPath, migrations: migrations, migrator: migrator);
  }

  /// Opens `user.db` at an explicit path with the provided [migrations].
  static UserDatabase openAt({
    required String dbPath,
    required List<SqlMigration> migrations,
    UserDbMigrator migrator = const UserDbMigrator(),
  }) {
    final db = migrator.openAndMigrate(dbPath: dbPath, migrations: migrations);
    return UserDatabase._(path: dbPath, db: db);
  }

  /// Loads SQL migration scripts bundled as Flutter assets.
  static Future<List<SqlMigration>> loadAssetMigrations() async {
    final result = <SqlMigration>[];
    for (final entry in _migrationManifest) {
      final sql = await rootBundle.loadString(entry.assetPath);
      result.add(
        SqlMigration(version: entry.version, name: entry.name, sql: sql),
      );
    }
    return result;
  }

  /// Loads SQL migration scripts directly from disk (for Dart/Flutter tests).
  static List<SqlMigration> loadDiskMigrations({String baseDir = '.'}) {
    return _migrationManifest
        .map(
          (({int version, String assetPath, String name}) entry) =>
              SqlMigration(
            version: entry.version,
            name: entry.name,
            sql: File(p.join(baseDir, entry.assetPath)).readAsStringSync(),
          ),
        )
        .toList(growable: false);
  }

  int get schemaVersion {
    final rows = db.select('PRAGMA user_version;');
    return rows.first.columnAt(0) as int;
  }

  void dispose() {
    db.dispose();
  }
}
