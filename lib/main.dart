import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'core/app_info.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/user_db/user_database.dart';
import 'data/user_db/user_settings_repository.dart';
import 'features/library/library_state.dart';
import 'features/reader/ayah_action_handlers.dart';
import 'features/settings/app_settings_state.dart';
import 'features/study/study_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final supportDir = await getApplicationSupportDirectory();
  final packsRoot = p.join(supportDir.path, AppInfo.packsDirectoryName);
  final userDb = await UserDatabase.openDefault();
  final settingsRepo = UserSettingsRepository(userDb.db);

  runApp(
    ProviderScope(
      overrides: <Override>[
        userDatabaseProvider.overrideWithValue(userDb),
        packsRootDirProvider.overrideWithValue(packsRoot),
        userSettingsRepositoryProvider.overrideWithValue(settingsRepo),
        ayahNoteActionHandlerProvider.overrideWithValue(
          const StudyAyahNoteActionHandler(),
        ),
        ayahTagActionHandlerProvider.overrideWithValue(
          const StudyAyahTagActionHandler(),
        ),
      ],
      child: const QuranApp(),
    ),
  );
}

class QuranApp extends ConsumerWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(appRouterProvider);

    final (ThemeData lightTheme, ThemeData darkTheme, ThemeMode mode) =
        switch (settings.themeMode) {
      AppThemeMode.system => (
          AppTheme.paper(),
          AppTheme.dark(),
          ThemeMode.system,
        ),
      AppThemeMode.paper => (
          AppTheme.paper(),
          AppTheme.paper(),
          ThemeMode.light,
        ),
      AppThemeMode.dark => (
          AppTheme.dark(),
          AppTheme.dark(),
          ThemeMode.dark,
        ),
      AppThemeMode.amoled => (
          AppTheme.amoled(),
          AppTheme.amoled(),
          ThemeMode.dark,
        ),
      AppThemeMode.sepia => (
          AppTheme.sepia(),
          AppTheme.sepia(),
          ThemeMode.light,
        ),
    };

    return MaterialApp.router(
      title: AppInfo.appName,
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: mode,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
      builder: (BuildContext context, Widget? child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            disableAnimations:
                mediaQuery.disableAnimations || settings.reduceMotion,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
