import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/core/l10n/generated/app_localizations.dart';
import 'package:minevraquran/core/theme/app_theme.dart';
import 'package:minevraquran/data/user_db/reading_repository.dart';
import 'package:minevraquran/data/user_db/study_repository.dart';
import 'package:minevraquran/data/user_db/user_database.dart';
import 'package:minevraquran/data/user_db/user_settings_repository.dart';
import 'package:minevraquran/features/library/library_state.dart';
import 'package:minevraquran/features/settings/app_settings_state.dart';
import 'package:minevraquran/features/study/me_screen.dart';
import 'package:minevraquran/features/study/widgets/reading_stats_chart.dart';
import 'package:path/path.dart' as p;

void main() {
  test('StudyRepository persists notes, tags, highlights, bookmarks, collections across restart and exports readable JSON/MD', () {
    final tempDir = Directory.systemTemp.createTempSync('minevra_study_test_');
    final dbPath = p.join(tempDir.path, 'user.db');

    UserDatabase openDb() => UserDatabase.openAt(
          dbPath: dbPath,
          migrations: UserDatabase.loadDiskMigrations(),
        );

    final db1 = openDb();
    try {
      final repo = StudyRepository(db1.db);

      repo.saveNote(
        sura: 2,
        startAyah: 255,
        title: 'Ayetel Kürsi Notu',
        bodyMd: '**Önemli** tefekkür notu\n- madde 1',
      );
      final tag1 = repo.createOrGetTag('#araştır');
      final tag2 = repo.createOrGetTag('kıssa');
      repo.toggleAyahTag(sura: 2, ayah: 255, tagId: tag1.id);
      repo.toggleAyahTag(sura: 2, ayah: 255, tagId: tag2.id);

      repo.setAyahHighlight(sura: 2, ayah: 255, color: 'amber');
      repo.addPassageHighlight(
        sura: 2,
        ayah: 255,
        packId: 'test-translation-tr',
        targetType: 'translation',
        startOffset: 0,
        endOffset: 10,
        excerpt: 'Deneme pasaj',
        color: 'mint',
      );

      repo.saveNamedBookmark(
        title: 'Sabah Okuması',
        sura: 2,
        ayah: 255,
      );
      repo.toggleFavorite(2, 255);

      final col = repo.createCollection('Dua Ayetleri');
      repo.addCollectionItem(collectionId: col.id, sura: 2, startAyah: 255);
    } finally {
      db1.dispose();
    }

    // Reopen user.db (simulating app restart)
    final db2 = openDb();
    try {
      final repo2 = StudyRepository(db2.db);
      expect(repo2.listNotes().length, 1);
      expect(repo2.listNotes().first.title, 'Ayetel Kürsi Notu');
      expect(repo2.listTags().length, 2);
      expect(repo2.listTaggedAyahs().length, 2);
      expect(repo2.listAyahHighlights().first.color, 'amber');
      expect(repo2.listPassageHighlights().first.excerpt, 'Deneme pasaj');
      expect(repo2.listBookmarks().first.title, 'Sabah Okuması');
      expect(repo2.listFavorites().length, 1);
      expect(repo2.listCollections().first.itemCount, 1);

      // Export JSON and verify it parses cleanly with all sections intact.
      final jsonStr = repo2.exportToJson();
      final decoded = jsonDecode(jsonStr) as Map<String, Object?>;
      expect(decoded['schema'], 'minevraquran-study-export-v1');
      expect((decoded['notes'] as List<Object?>).length, 1);
      expect((decoded['passage_highlights'] as List<Object?>).length, 1);
      expect((decoded['tagged_ayahs'] as List<Object?>).length, 2);
      expect((decoded['collections'] as List<Object?>).length, 1);

      // Export Markdown and verify readable content.
      final mdStr = repo2.exportToMarkdown();
      expect(mdStr, contains('## Notes'));
      expect(mdStr, contains('Ayetel Kürsi Notu'));
      expect(mdStr, contains('#araştır'));
      expect(mdStr, contains('Deneme pasaj'));
      expect(mdStr, contains('Dua Ayetleri'));
    } finally {
      db2.dispose();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  });

  test('StudyRepository computes streak and daily/weekly/monthly stats accurately', () {
    final tempDir = Directory.systemTemp.createTempSync('minevra_stats_test_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    try {
      final readingRepo = ReadingRepository(userDb.db);
      final track = readingRepo.ensureDefaultTrack(defaultTitle: 'Hatim 1');

      final day3 = DateTime(2026, 12, 4, 10);
      final day2 = DateTime(2026, 12, 3, 10);
      final day1 = DateTime(2026, 12, 2, 10);

      readingRepo.markAyahRead(
        trackId: track.id,
        sura: 1,
        ayah: 1,
        page: 1,
        juz: 1,
        nowOverride: day1,
      );
      readingRepo.markAyahRead(
        trackId: track.id,
        sura: 1,
        ayah: 2,
        page: 1,
        juz: 1,
        nowOverride: day2,
      );
      readingRepo.markAyahRead(
        trackId: track.id,
        sura: 1,
        ayah: 3,
        page: 2,
        juz: 1,
        nowOverride: day3,
      );

      final studyRepo = StudyRepository(userDb.db);
      final stats = studyRepo.computeStats(nowOverride: day3);
      expect(stats.todayAyahs, 1);
      expect(stats.weekAyahs, 3);
      expect(stats.monthAyahs, 3);
      expect(stats.currentStreakDays, 3);
      expect(stats.distinctPagesRead, 2);
      expect(stats.completedJuzCount, 1);
      expect(stats.last7Days.length, 7);
    } finally {
      userDb.dispose();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  });

  testWidgets('MeScreen renders stats chart, notes, tags, highlights and collections', (
    WidgetTester tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('minevra_me_ui_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    final settingsRepo = UserSettingsRepository(userDb.db);
    final studyRepo = StudyRepository(userDb.db);
    studyRepo.saveNote(
      sura: 1,
      startAyah: 1,
      title: 'İlk Not',
      bodyMd: '**Kalın** not gövdesi',
    );
    final tag = studyRepo.createOrGetTag('tefekkür');
    studyRepo.toggleAyahTag(sura: 1, ayah: 1, tagId: tag.id);

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            userDatabaseProvider.overrideWithValue(userDb),
            userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          ],
          child: MaterialApp(
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: AppTheme.paper(),
            home: const MeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Okuma istatistikleri'), findsOneWidget);
      expect(find.byType(ReadingStatsBarChart), findsOneWidget);
      expect(find.text('İlk Not'), findsOneWidget);

      await tester.tap(find.text('Etiketler'));
      await tester.pumpAndSettle();
      expect(find.text('#tefekkür'), findsWidgets);
    } finally {
      userDb.dispose();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    }
  });
}
