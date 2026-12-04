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
import 'package:minevraquran/features/reader/arabic_display_formatter.dart';
import 'package:minevraquran/features/reader/ayah_action_handlers.dart';
import 'package:minevraquran/features/reader/reader_screen.dart';
import 'package:minevraquran/features/reader/reader_state.dart';
import 'package:minevraquran/features/settings/app_settings_state.dart';
import 'package:minevraquran/features/today/daily_ayah_service.dart';
import 'package:minevraquran/features/today/today_screen.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

class _FakeKeepScreenOnService implements KeepScreenOnService {
  bool lastEnabled = false;

  @override
  Future<void> setEnabled(bool enabled) async {
    lastEnabled = enabled;
  }
}

class _FakeShareService implements AyahShareService {
  String? lastSharedText;
  String? lastSharedFile;

  @override
  Future<void> shareText(String text, {String? subject}) async {
    lastSharedText = text;
  }

  @override
  Future<void> shareFile(
    String filePath, {
    String? text,
    String? subject,
  }) async {
    lastSharedFile = filePath;
  }
}

class _SpyNoteHandler implements AyahNoteActionHandler {
  AyahRef? openedRef;

  @override
  Future<void> openNoteForAyah(BuildContext context, AyahRef ref) async {
    openedRef = ref;
  }
}

class _SpyTagHandler implements AyahTagActionHandler {
  AyahRef? openedRef;

  @override
  Future<void> openTagsForAyah(BuildContext context, AyahRef ref) async {
    openedRef = ref;
  }
}

/// Creates a purely synthetic Quran pack with a 286-ayah long sura (Sura 2)
/// and an optional `daily_picks` table so Step 5 acceptance criteria can be
/// verified without any real Quranic text.
String _createSyntheticLongQuranPack(
  Directory dir, {
  bool includeDailyPicks = false,
}) {
  final filePath = p.join(dir.path, 'synthetic_long_quran.sqlite');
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
        bismillah_pre INTEGER NOT NULL DEFAULT 1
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

    final metaRows = <List<String>>[
      <String>['pack_id', 'synthetic-long-quran'],
      <String>['type', 'quran'],
      <String>['lang', 'ar'],
      <String>['title', 'Synthetic Long Quran'],
      <String>['author', 'Test'],
      <String>['version', '1.0.0'],
      <String>['schema_version', '1'],
      <String>['license', 'CC0-1.0'],
      <String>['source', 'synthetic'],
      <String>['bismillah', '[TEST-BISMILLAH]'],
    ];
    for (final pair in metaRows) {
      db.execute('INSERT INTO meta(key, value) VALUES (?, ?)', pair);
    }

    db.execute(
      '''
      INSERT INTO suras VALUES
        (1, '[TEST-SURA-1]', 'Test Sure 1', 'Test Sura 1', 'Test-1', 7, 'meccan', 5, 0),
        (2, '[TEST-SURA-2]', 'Test Uzun Sure 2', 'Test Long Sura 2', 'Test-2', 286, 'medinan', 87, 1);
      ''',
    );

    final stmt = db.prepare(
      '''
      INSERT INTO ayahs(
        sura, ayah, text_uthmani, text_simple, text_norm,
        page, juz, hizb_quarter, sajda
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
    );
    try {
      for (var a = 1; a <= 7; a++) {
        stmt.execute(<Object?>[
          1,
          a,
          '[TEST-AR 1:$a] كِتَابۖ',
          '[TEST-AR 1:$a] كتاب',
          'test-ar 1:$a كتاب',
          1,
          1,
          1,
          null,
        ]);
      }
      for (var a = 1; a <= 286; a++) {
        final page = 2 + ((a - 1) ~/ 6);
        final juz = a <= 141 ? 1 : (a <= 252 ? 2 : 3);
        final hizbQuarter = 1 + ((a - 1) ~/ 30);
        stmt.execute(<Object?>[
          2,
          a,
          '[TEST-AR 2:$a] نُورٌۗ',
          '[TEST-AR 2:$a] نور',
          'test-ar 2:$a نور',
          page,
          juz,
          hizbQuarter,
          a == 286 ? 'recommended' : null,
        ]);
      }
    } finally {
      stmt.dispose();
    }

    if (includeDailyPicks) {
      db.execute('''
        CREATE TABLE daily_picks (
          day_of_year INTEGER PRIMARY KEY,
          sura INTEGER NOT NULL,
          ayah INTEGER NOT NULL,
          note TEXT
        );
      ''');
      db.execute(
        "INSERT INTO daily_picks VALUES (15, 2, 42, 'Synthetic curated pick');",
      );
    }
  } finally {
    db.dispose();
  }
  return filePath;
}

void main() {
  test('ArabicDisplayFormatter toggles harakat and pause marks without mutating source', () {
    const sample = AyahRecord(
      sura: 1,
      ayah: 1,
      textUthmani: 'كِتَابٌۖ نُورٌۗ',
      textSimple: 'كتاب نور',
      textNorm: 'كتاب نور',
      page: 1,
      juz: 1,
      hizbQuarter: 1,
    );

    final full = ArabicDisplayFormatter.formatAyahText(
      ayah: sample,
      script: ArabicScriptOption.uthmani,
      showHarakat: true,
      showPauseMarks: true,
    );
    expect(full, sample.textUthmani);

    final noHarakat = ArabicDisplayFormatter.formatAyahText(
      ayah: sample,
      script: ArabicScriptOption.uthmani,
      showHarakat: false,
      showPauseMarks: true,
    );
    expect(noHarakat.contains('َ'), isFalse);
    expect(noHarakat.contains('ۖ'), isTrue);

    final noPause = ArabicDisplayFormatter.formatAyahText(
      ayah: sample,
      script: ArabicScriptOption.uthmani,
      showHarakat: true,
      showPauseMarks: false,
    );
    expect(noPause.contains('ۖ'), isFalse);
    expect(noPause.contains('ۗ'), isFalse);
    expect(noPause.contains('َ'), isTrue);
  });

  test('DailyAyahService is deterministic by date and prefers daily_picks when present', () {
    final tempDir = Directory.systemTemp.createTempSync('minevra_daily_test_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    final registry = PackRegistry(userDb.db);

    try {
      final packPath =
          _createSyntheticLongQuranPack(tempDir, includeDailyPicks: true);
      final now = DateTime.now().millisecondsSinceEpoch;
      registry.registerPack(
        InstalledPack(
          packId: 'synthetic-long-quran',
          type: PackType.quran,
          lang: 'ar',
          title: 'Synthetic Long Quran',
          version: '1.0.0',
          schemaVersion: 1,
          filePath: packPath,
          sizeBytes: File(packPath).lengthSync(),
          sha256: 'dummy',
          license: 'CC0-1.0',
          source: 'synthetic',
          installedAt: now,
          updatedAt: now,
        ),
      );

      final reader = registry.openReader('synthetic-long-quran');
      final dateJan15 = DateTime.utc(2026, 1, 15);
      final pick1 = DailyAyahService.pickForDate(
        date: dateJan15,
        quranReader: reader,
      );
      final pick2 = DailyAyahService.pickForDate(
        date: dateJan15,
        quranReader: reader,
      );

      expect(pick1, isNotNull);
      expect(pick1!.fromCuratedList, isTrue);
      expect(pick1.ayah.sura, 2);
      expect(pick1.ayah.ayah, 42);
      expect(pick2!.ayah.sura, pick1.ayah.sura);
      expect(pick2.ayah.ayah, pick1.ayah.ayah);
    } finally {
      registry.dispose();
      userDb.dispose();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });

  test('ReaderController preserves position across mode switches, app restarts, and concurrent tracks', () {
    final tempDir = Directory.systemTemp.createTempSync('minevra_reader_ctrl_');
    final dbPath = p.join(tempDir.path, 'user.db');
    final packPath = _createSyntheticLongQuranPack(tempDir);

    UserDatabase openDb() => UserDatabase.openAt(
          dbPath: dbPath,
          migrations: UserDatabase.loadDiskMigrations(),
        );

    final db1 = openDb();
    try {
      final registry1 = PackRegistry(db1.db);
      final now = DateTime.now().millisecondsSinceEpoch;
      registry1.registerPack(
        InstalledPack(
          packId: 'synthetic-long-quran',
          type: PackType.quran,
          lang: 'ar',
          title: 'Synthetic Long Quran',
          version: '1.0.0',
          schemaVersion: 1,
          filePath: packPath,
          sizeBytes: File(packPath).lengthSync(),
          sha256: 'dummy',
          license: 'CC0-1.0',
          source: 'synthetic',
          installedAt: now,
          updatedAt: now,
        ),
      );
      registry1.dispose();

      final container1 = ProviderContainer(
        overrides: <Override>[
          userDatabaseProvider.overrideWithValue(db1),
          userSettingsRepositoryProvider
              .overrideWithValue(UserSettingsRepository(db1.db)),
          keepScreenOnServiceProvider
              .overrideWithValue(_FakeKeepScreenOnService()),
        ],
      );

      final ctrl1 = container1.read(readerProvider.notifier);
      ctrl1.goToAyah(2, 120, recordProgress: true);
      final stateBeforeModeSwitch = container1.read(readerProvider);
      expect(stateBeforeModeSwitch.currentSura, 2);
      expect(stateBeforeModeSwitch.currentAyah, 120);
      final pageAt120 = stateBeforeModeSwitch.currentPage;

      // Switch Stream -> Mushaf -> Stream and verify position is preserved.
      ctrl1.setMode(ReaderMode.mushaf);
      expect(container1.read(readerProvider).mode, ReaderMode.mushaf);
      expect(container1.read(readerProvider).currentSura, 2);
      expect(container1.read(readerProvider).currentAyah, 120);
      expect(container1.read(readerProvider).currentPage, pageAt120);

      ctrl1.setMode(ReaderMode.stream);
      expect(container1.read(readerProvider).currentSura, 2);
      expect(container1.read(readerProvider).currentAyah, 120);

      // Concurrent reading tracks (hatim streams).
      final firstTrackId = container1.read(readerProvider).activeTrack!.id;
      ctrl1.createReadingTrack(title: 'Ramazan Hatmi', targetDays: 30);
      ctrl1.goToAyah(1, 5, recordProgress: true);
      expect(container1.read(readerProvider).tracks.length, 2);
      expect(container1.read(readerProvider).currentSura, 1);
      expect(container1.read(readerProvider).currentAyah, 5);

      // Switch back to first track and verify its saved position (2:120).
      ctrl1.switchTrack(firstTrackId);
      expect(container1.read(readerProvider).currentSura, 2);
      expect(container1.read(readerProvider).currentAyah, 120);

      container1.dispose();
    } finally {
      db1.dispose();
    }

    // Reopen user.db (simulating full app restart) and verify position persists.
    final db2 = openDb();
    try {
      final container2 = ProviderContainer(
        overrides: <Override>[
          userDatabaseProvider.overrideWithValue(db2),
          userSettingsRepositoryProvider
              .overrideWithValue(UserSettingsRepository(db2.db)),
          keepScreenOnServiceProvider
              .overrideWithValue(_FakeKeepScreenOnService()),
        ],
      );
      final restored = container2.read(readerProvider);
      expect(restored.hasQuranPack, isTrue);
      expect(restored.currentSura, 2);
      expect(restored.currentAyah, 120);
      expect(restored.tracks.length, 2);
      container2.dispose();
    } finally {
      db2.dispose();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });

  testWidgets('ReaderScreen scrolls 286-ayah sura, triggers floating pill & Zen mode', (
    WidgetTester tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('minevra_reader_ui_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    final settingsRepo = UserSettingsRepository(userDb.db);
    final packPath = _createSyntheticLongQuranPack(tempDir);
    final keepOn = _FakeKeepScreenOnService();
    final shareService = _FakeShareService();
    final noteHandler = _SpyNoteHandler();
    final tagHandler = _SpyTagHandler();

    final reg = PackRegistry(userDb.db);
    final now = DateTime.now().millisecondsSinceEpoch;
    reg.registerPack(
      InstalledPack(
        packId: 'synthetic-long-quran',
        type: PackType.quran,
        lang: 'ar',
        title: 'Synthetic Long Quran',
        version: '1.0.0',
        schemaVersion: 1,
        filePath: packPath,
        sizeBytes: File(packPath).lengthSync(),
        sha256: 'dummy',
        license: 'CC0-1.0',
        source: 'synthetic',
        installedAt: now,
        updatedAt: now,
      ),
    );
    reg.dispose();

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            userDatabaseProvider.overrideWithValue(userDb),
            userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
            keepScreenOnServiceProvider.overrideWithValue(keepOn),
            ayahShareServiceProvider.overrideWithValue(shareService),
            ayahNoteActionHandlerProvider.overrideWithValue(noteHandler),
            ayahTagActionHandlerProvider.overrideWithValue(tagHandler),
            todayClockProvider.overrideWithValue(
              () => DateTime.utc(2026, 12, 4, 9, 0),
            ),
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

      // Jump to Sura 2 (286 ayahs) via controller and scroll smoothly.
      final element = tester.element(find.byType(ReaderScreen));
      final container = ProviderScope.containerOf(element);
      container.read(readerProvider.notifier).goToAyah(2, 1);
      await tester.pumpAndSettle();

      expect(find.text('2:1'), findsOneWidget);
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -1800),
        1200,
      );
      await tester.pumpAndSettle();

      // Jump back to 2:1, tap ayah to open floating action pill, test Note/Tag handlers.
      container.read(readerProvider.notifier).goToAyah(2, 1);
      await tester.pumpAndSettle();

      await tester.tap(find.text('2:1'));
      await tester.pumpAndSettle();
      expect(find.text('Kopyala'), findsOneWidget);
      expect(find.text('Not'), findsOneWidget);

      await tester.tap(find.text('Not'));
      await tester.pumpAndSettle();
      expect(noteHandler.openedRef, const AyahRef(sura: 2, ayah: 1));

      await tester.ensureVisible(find.text('Etiket'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Etiket'));
      await tester.pumpAndSettle();
      expect(tagHandler.openedRef, const AyahRef(sura: 2, ayah: 1));

      // Toggle Focus (Zen) mode and exit it.
      await tester.tap(find.byTooltip('Odak (Zen) modu'));
      await tester.pumpAndSettle();
      expect(find.text('Odaktan çık'), findsOneWidget);

      await tester.tap(find.text('Odaktan çık'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Odak (Zen) modu'), findsOneWidget);

      // Verify TodayScreen renders deterministic daily ayah + greeting.
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey<String>('today_scope'),
          overrides: <Override>[
            userDatabaseProvider.overrideWithValue(userDb),
            userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
            keepScreenOnServiceProvider.overrideWithValue(keepOn),
            ayahShareServiceProvider.overrideWithValue(shareService),
            ayahNoteActionHandlerProvider.overrideWithValue(noteHandler),
            ayahTagActionHandlerProvider.overrideWithValue(tagHandler),
            todayClockProvider.overrideWithValue(
              () => DateTime.utc(2026, 12, 4, 9, 0),
            ),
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
      expect(find.text('Hayırlı sabahlar'), findsOneWidget);
      expect(find.text('Günün Ayeti'), findsOneWidget);
      expect(find.text('Kaldığın yerden devam'), findsOneWidget);
    } finally {
      userDb.dispose();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });
}
