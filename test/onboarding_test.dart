import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minevraquran/data/user_db/user_database.dart';
import 'package:minevraquran/data/user_db/user_settings_repository.dart';
import 'package:minevraquran/features/library/library_state.dart';
import 'package:minevraquran/features/settings/app_settings_state.dart';
import 'package:minevraquran/main.dart';
import 'package:path/path.dart' as p;

void main() {
  testWidgets('launches onboarding on fresh user.db and completes into Today tab', (
    WidgetTester tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('minevra_onb_test_');
    final userDb = UserDatabase.openAt(
      dbPath: p.join(tempDir.path, 'user.db'),
      migrations: UserDatabase.loadDiskMigrations(),
    );
    final settingsRepo = UserSettingsRepository(userDb.db);

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            userDatabaseProvider.overrideWithValue(userDb),
            packsRootDirProvider.overrideWithValue(p.join(tempDir.path, 'packs')),
            userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          ],
          child: const QuranApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Fresh DB starts at onboarding step 0.
      expect(find.text('Hoş geldiniz'), findsOneWidget);

      await tester.tap(find.text('Sepya'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Şimdilik atla'));
      await tester.pumpAndSettle();

      // Now in main shell and persisted as completed in user.db.
      expect(find.text('Bugün'), findsWidgets);
      expect(settingsRepo.load().onboardingCompleted, isTrue);
    } finally {
      userDb.dispose();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  });
}
