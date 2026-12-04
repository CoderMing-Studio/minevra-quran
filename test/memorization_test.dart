import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/l10n/generated/app_localizations.dart';
import 'package:minevraquran/core/platform/reader_platform_services.dart';
import 'package:minevraquran/core/theme/app_theme.dart';
import 'package:minevraquran/data/packs/pack_models.dart';
import 'package:minevraquran/data/packs/pack_registry.dart';
import 'package:minevraquran/data/user_db/memorization_repository.dart';
import 'package:minevraquran/data/user_db/user_database.dart';
import 'package:minevraquran/data/user_db/user_settings_repository.dart';
import 'package:minevraquran/features/library/library_state.dart';
import 'package:minevraquran/features/memorize/memorization_masker.dart';
import 'package:minevraquran/features/memorize/memorize_screen.dart';
import 'package:minevraquran/features/memorize/memorize_state.dart';
import 'package:minevraquran/features/settings/app_settings_state.dart';
import 'package:minevraquran/features/today/today_screen.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

class _NoopKeepScreenOn implements KeepScreenOnService {
  @override
  Future<void> setEnabled(bool enabled) async {}
}

String _createSyntheticWordsPack(Directory dir) {
  final filePath = p.join(dir.path, 'syn_words_mem.sqlite');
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
    ''');
    for (final pair in <List<String>>[
      <String>['pack_id', 'syn-words-mem-tr'],
      <String>['type', 'words'],
      <String>['lang', 'tr'],
      <String>['title', 'Sentetik Ezber Kelime Paketi'],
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
        (1, 1, 1, '[W1-AR]', 'w1', 'w1', '[W1-AR]', 'كتب', 'İsim', '[W1-GLOSS]', 'w1-gloss', NULL),
        (1, 1, 2, '[W2-AR]', 'w2', 'w2', '[W2-AR]', 'علم', 'Fiil', '[W2-GLOSS]', 'w2-gloss', NULL);
      ''',
    );
  } finally {
    db.dispose();
  }
  return filePath;
}

void main() {
  group('LeitnerScheduler & MemorizationMasker', () {
    test('schedules Leitner boxes, intervals, and status deterministically', () {
      final t0 = DateTime.utc(2026, 12, 4, 8, 0);

      // Box 1 + Good -> Box 2 (3 days), still learning
      final r1 = LeitnerScheduler.schedule(
        currentBox: 1,
        currentRepetitions: 0,
        currentEaseFactor: 2.5,
        rating: ReviewRating.good,
        now: t0,
      );
      expect(r1.box, 2);
      expect(r1.intervalDays, 3);
      expect(r1.repetitions, 1);
      expect(r1.status, MemorizationStatus.learning);
      expect(
        r1.nextReviewAt,
        t0.add(const Duration(days: 3)).millisecondsSinceEpoch,
      );

      // Box 2 + Good -> Box 3 (7 days), becomes memorized
      final r2 = LeitnerScheduler.schedule(
        currentBox: r1.box,
        currentRepetitions: r1.repetitions,
        currentEaseFactor: r1.easeFactor,
        rating: ReviewRating.good,
        now: t0.add(const Duration(days: 3)),
      );
      expect(r2.box, 3);
      expect(r2.intervalDays, 7);
      expect(r2.status, MemorizationStatus.memorized);

      // Box 3 + Easy -> Box 5 (30 days), clamped at maxBox
      final r3 = LeitnerScheduler.schedule(
        currentBox: r2.box,
        currentRepetitions: r2.repetitions,
        currentEaseFactor: r2.easeFactor,
        rating: ReviewRating.easy,
        now: t0.add(const Duration(days: 10)),
      );
      expect(r3.box, 5);
      expect(r3.intervalDays, 30);
      expect(r3.status, MemorizationStatus.memorized);

      // Box 5 + Again -> resets to Box 1 (1 day), learning
      final r4 = LeitnerScheduler.schedule(
        currentBox: r3.box,
        currentRepetitions: r3.repetitions,
        currentEaseFactor: r3.easeFactor,
        rating: ReviewRating.again,
        now: t0.add(const Duration(days: 40)),
      );
      expect(r4.box, 1);
      expect(r4.intervalDays, 1);
      expect(r4.repetitions, 0);
      expect(r4.status, MemorizationStatus.learning);
    });

    test('MemorizationMasker masks and reveals tokens without mutating text', () {
      const sample = '[TOK-0] [TOK-1] [TOK-2] [TOK-3]';

      final partial = MemorizationMasker.buildTokens(
        text: sample,
        level: MemorizeMaskLevel.partial,
      );
      expect(partial.length, 4);
      expect(partial[0].isCurrentlyHidden, isFalse);
      expect(partial[1].isCurrentlyHidden, isTrue);
      expect(partial[2].isCurrentlyHidden, isFalse);
      expect(partial[3].isCurrentlyHidden, isTrue);

      final firstOnly = MemorizationMasker.buildTokens(
        text: sample,
        level: MemorizeMaskLevel.firstWordOnly,
        revealedIndices: const <int>{1},
      );
      expect(firstOnly[0].isCurrentlyHidden, isFalse);
      expect(firstOnly[1].isCurrentlyHidden, isFalse);
      expect(firstOnly[2].isCurrentlyHidden, isTrue);
      expect(firstOnly[3].isCurrentlyHidden, isTrue);

      expect(
        MemorizationMasker.nextHiddenIndex(
          text: sample,
          level: MemorizeMaskLevel.firstWordOnly,
          revealedIndices: const <int>{1},
        ),
        2,
      );
    });
  });

  group('MemorizationRepository persistence across restart', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('minevra_mem_repo_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('persists queue, repetitions, Leitner schedule, and daily target', () {
      final dbPath = p.join(tempDir.path, 'user.db');
      final migrations = UserDatabase.loadDiskMigrations();
      final day1 = DateTime.utc(2026, 12, 4, 9, 0);

      // Session 1: write memorization progress and close DB.
      final db1 = UserDatabase.openAt(dbPath: dbPath, migrations: migrations);
      final repo1 = MemorizationRepository(db1.db);
      repo1.setDailyTarget(5, now: day1);
      final added = repo1.addAyahRange(
        sura: 1,
        startAyah: 1,
        endAyah: 3,
        targetRepetitions: 4,
        now: day1,
      );
      expect(added, 3);
      expect(repo1.listDue(now: day1).length, 3);

      repo1.incrementRepetition(1, 1, now: day1);
      repo1.incrementRepetition(1, 1, now: day1);
      final reviewed = repo1.recordReview(1, 1, ReviewRating.good, now: day1);
      expect(reviewed.box, 2);
      expect(reviewed.intervalDays, 3);
      expect(reviewed.completedRepetitions, 2);

      final memorized = repo1.markMemorized(1, 2, now: day1);
      expect(memorized.status, MemorizationStatus.memorized);
      expect(memorized.box, 3);
      expect(memorized.intervalDays, 7);
      db1.dispose();

      // Session 2: reopen DB and verify full state & due timing.
      final db2 = UserDatabase.openAt(dbPath: dbPath, migrations: migrations);
      final repo2 = MemorizationRepository(db2.db);
      expect(repo2.getDailyTarget(), 5);

      final entry1 = repo2.getEntry(1, 1);
      expect(entry1, isNotNull);
      expect(entry1!.box, 2);
      expect(entry1.completedRepetitions, 2);
      expect(entry1.targetRepetitions, 4);

      final entry2 = repo2.getEntry(1, 2);
      expect(entry2, isNotNull);
      expect(entry2!.status, MemorizationStatus.memorized);

      // On day 1 only 1:3 is still due.
      expect(
        repo2.listDue(now: day1).map((MemorizationEntry e) => e.refKey),
        <String>['1:3'],
      );
      // After 3 days, 1:1 becomes due again alongside 1:3.
      expect(
        repo2
            .listDue(now: day1.add(const Duration(days: 3)))
            .map((MemorizationEntry e) => e.refKey),
        <String>['1:3', '1:1'],
      );
      // After 7 days, 1:2 also becomes due.
      expect(
        repo2
            .listDue(now: day1.add(const Duration(days: 7)))
            .map((MemorizationEntry e) => e.refKey),
        <String>['1:3', '1:1', '1:2'],
      );

      final summary = repo2.getSummary(now: day1);
      expect(summary.dailyTargetAyahs, 5);
      expect(summary.reviewedToday, 2);
      expect(summary.memorizedToday, 1);
      expect(summary.repetitionsToday, 2);
      expect(summary.memorizedTotal, 1);
      expect(summary.queuedTotal, 2);
      expect(summary.dueCount, 1);
      db2.dispose();
    });
  });

  testWidgets(
    'MemorizeScreen supports masking, word-by-word mode, Leitner review, and TodayScreen card',
    (WidgetTester tester) async {
      final tempDir =
          Directory.systemTemp.createTempSync('minevra_mem_widget_test_');
      final dbPath = p.join(tempDir.path, 'user.db');
      final userDb = UserDatabase.openAt(
        dbPath: dbPath,
        migrations: UserDatabase.loadDiskMigrations(),
      );
      final settingsRepo = UserSettingsRepository(userDb.db);
      final registry = PackRegistry(userDb.db);
      final fixedNow = DateTime.utc(2026, 12, 4, 10, 0);

      try {
        final nowMs = fixedNow.millisecondsSinceEpoch;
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
        final wordsPath = _createSyntheticWordsPack(tempDir);
        registry.registerPack(
          InstalledPack(
            packId: 'syn-words-mem-tr',
            type: PackType.words,
            lang: 'tr',
            title: 'Sentetik Ezber Kelime Paketi',
            version: '1.0.0',
            schemaVersion: 1,
            filePath: wordsPath,
            sizeBytes: 1024,
            sha256: 'sha-w',
            license: 'CC0-1.0',
            source: 'synthetic',
            installedAt: nowMs,
            updatedAt: nowMs,
          ),
        );

        final memRepo = MemorizationRepository(userDb.db);
        memRepo.addAyahRange(
          sura: 1,
          startAyah: 1,
          endAyah: 2,
          targetRepetitions: 3,
          now: fixedNow,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              userDatabaseProvider.overrideWithValue(userDb),
              userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
              keepScreenOnServiceProvider.overrideWithValue(_NoopKeepScreenOn()),
              memorizeClockProvider.overrideWithValue(() => fixedNow),
              todayClockProvider.overrideWithValue(() => fixedNow),
            ],
            child: MaterialApp(
              locale: const Locale('tr'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.paper(),
              home: const MemorizeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ezber ve Tekrar'), findsOneWidget);
        expect(find.text('Ayet Ezberi'), findsOneWidget);
        expect(find.text('Kelime Kelime'), findsOneWidget);

        // Tap +1 Repeat and verify persistence.
        await tester.ensureVisible(find.text('+1 Tekrar (0/3)'));
        await tester.tap(find.text('+1 Tekrar (0/3)'));
        await tester.pumpAndSettle();
        expect(find.text('+1 Tekrar (1/3)'), findsOneWidget);

        // Switch to Word-by-Word mode and tap a word card to reveal gloss.
        await tester.ensureVisible(find.text('Kelime Kelime'));
        await tester.tap(find.text('Kelime Kelime'));
        await tester.pumpAndSettle();

        expect(find.text('[W1-AR]'), findsOneWidget);
        expect(find.text('[W1-GLOSS]'), findsNothing);

        await tester.tap(find.byKey(const ValueKey<String>('word_mem_1')));
        await tester.pumpAndSettle();
        expect(find.text('[W1-GLOSS]'), findsOneWidget);

        // Submit Leitner "İyi" review and verify DB updated.
        await tester.ensureVisible(find.text('İyi'));
        await tester.tap(find.text('İyi'));
        await tester.pumpAndSettle();

        final updated = memRepo.getEntry(1, 1);
        expect(updated, isNotNull);
        expect(updated!.box, 2);
        expect(updated.intervalDays, 3);

        // Render TodayScreen and verify the Memorize card reflects daily progress.
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('today_mem_scope'),
            overrides: <Override>[
              userDatabaseProvider.overrideWithValue(userDb),
              userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
              keepScreenOnServiceProvider.overrideWithValue(_NoopKeepScreenOn()),
              memorizeClockProvider.overrideWithValue(() => fixedNow),
              todayClockProvider.overrideWithValue(() => fixedNow),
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

        expect(find.text('Ezber ve Tekrar'), findsOneWidget);
        expect(find.text('1/3'), findsOneWidget);
      } finally {
        userDb.dispose();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    },
  );
}
