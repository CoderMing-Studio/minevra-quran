import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Represents a single incremental, numbered SQL migration for `user.db`.
class SqlMigration {
  const SqlMigration({
    required this.version,
    required this.name,
    required this.sql,
  });

  final int version;
  final String name;
  final String sql;
}

/// Thrown when `user.db` has a newer `user_version` than this app supports.
/// The database is NEVER deleted or downgraded.
class UnsupportedUserDbVersionException implements Exception {
  const UnsupportedUserDbVersionException({
    required this.databaseVersion,
    required this.maxSupportedVersion,
  });

  final int databaseVersion;
  final int maxSupportedVersion;

  @override
  String toString() =>
      'UnsupportedUserDbVersionException: user.db version $databaseVersion '
      'is newer than supported version $maxSupportedVersion. '
      'Please update the application.';
}

/// Thrown when an incremental migration fails after restoring the pre-migration backup.
class UserDbMigrationException implements Exception {
  const UserDbMigrationException({
    required this.fromVersion,
    required this.failedVersion,
    required this.migrationName,
    required this.restoredFromBackup,
    required this.cause,
    this.backupPath,
  });

  final int fromVersion;
  final int failedVersion;
  final String migrationName;
  final bool restoredFromBackup;
  final String? backupPath;
  final Object cause;

  @override
  String toString() =>
      'UserDbMigrationException(from: $fromVersion, failed: $failedVersion '
      '[$migrationName], restored: $restoredFromBackup, cause: $cause)';
}

/// Opens and migrates `user.db` safely using `PRAGMA user_version`.
///
/// Safety guarantees (Section 1.4-A):
/// - Never calls `deleteDatabase` or recreates the database on mismatch.
/// - Takes an automatic backup (`user.db.bak-<oldVersion>`) before migrating.
/// - On failure, rolls back and restores the backup file cleanly.
class UserDbMigrator {
  const UserDbMigrator();

  static String backupPathFor(String dbPath, int oldVersion) =>
      '$dbPath.bak-$oldVersion';

  Database openAndMigrate({
    required String dbPath,
    required List<SqlMigration> migrations,
  }) {
    final sorted = List<SqlMigration>.from(migrations)
      ..sort((SqlMigration a, SqlMigration b) => a.version.compareTo(b.version));

    final targetVersion = sorted.isEmpty ? 0 : sorted.last.version;
    final dbFile = File(dbPath);
    dbFile.parent.createSync(recursive: true);

    var db = _openConfigured(dbPath);
    final currentVersion = _readUserVersion(db);

    if (currentVersion > targetVersion) {
      db.dispose();
      throw UnsupportedUserDbVersionException(
        databaseVersion: currentVersion,
        maxSupportedVersion: targetVersion,
      );
    }

    final pending = sorted
        .where((SqlMigration m) => m.version > currentVersion)
        .toList(growable: false);

    if (pending.isEmpty) {
      return db;
    }

    String? backupPath;
    if (currentVersion > 0 && dbFile.existsSync()) {
      // Flush WAL to the main DB file and close before copying for a consistent backup.
      db.execute('PRAGMA wal_checkpoint(TRUNCATE);');
      db.dispose();

      backupPath = backupPathFor(dbPath, currentVersion);
      dbFile.copySync(backupPath);
      db = _openConfigured(dbPath);
    }

    for (final migration in pending) {
      try {
        db.execute('BEGIN IMMEDIATE;');
        db.execute(migration.sql);
        db.execute('PRAGMA user_version = ${migration.version};');
        db.execute('COMMIT;');
      } catch (error) {
        try {
          db.execute('ROLLBACK;');
        } catch (_) {
          // Ignore rollback error if transaction was already closed by SQLite.
        }
        db.dispose();

        var restored = false;
        if (backupPath != null && File(backupPath).existsSync()) {
          _deleteSidecarIfExists('$dbPath-wal');
          _deleteSidecarIfExists('$dbPath-shm');
          File(backupPath).copySync(dbPath);
          restored = true;
        }

        throw UserDbMigrationException(
          fromVersion: currentVersion,
          failedVersion: migration.version,
          migrationName: migration.name,
          restoredFromBackup: restored,
          backupPath: backupPath,
          cause: error,
        );
      }
    }

    return db;
  }

  Database _openConfigured(String dbPath) {
    final db = sqlite3.open(dbPath);
    db.execute('PRAGMA foreign_keys = ON;');
    db.execute('PRAGMA journal_mode = WAL;');
    return db;
  }

  int _readUserVersion(Database db) {
    final result = db.select('PRAGMA user_version;');
    return result.first.columnAt(0) as int;
  }

  void _deleteSidecarIfExists(String path) {
    final file = File(path);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }
}
