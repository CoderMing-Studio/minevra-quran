import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/library/library_screen.dart';
import '../../features/memorize/memorize_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/reader/reader_screen.dart';
import '../../features/reference/reference_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/settings/about_screen.dart';
import '../../features/settings/app_settings_state.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/study/me_screen.dart';
import '../../features/today/today_screen.dart';
import '../motion/app_motion.dart';
import 'app_shell.dart';

final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final onboardingDone = ref.read(appSettingsProvider).onboardingCompleted;

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: onboardingDone ? '/today' : '/onboarding',
    routes: <RouteBase>[
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: rootKey,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final reduceMotion = ref.read(appSettingsProvider).reduceMotion;
          return AppMotion.fadeThroughPage<void>(
            key: state.pageKey,
            reduceMotion: reduceMotion,
            child: const OnboardingScreen(),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (
          BuildContext context,
          GoRouterState state,
          StatefulNavigationShell navigationShell,
        ) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/today',
                builder: (BuildContext context, GoRouterState state) =>
                    const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/quran',
                builder: (BuildContext context, GoRouterState state) =>
                    const ReaderScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/search',
                builder: (BuildContext context, GoRouterState state) =>
                    const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/library',
                builder: (BuildContext context, GoRouterState state) =>
                    const LibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/me',
                builder: (BuildContext context, GoRouterState state) =>
                    const MeScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/memorize',
        parentNavigatorKey: rootKey,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final reduceMotion = ref.read(appSettingsProvider).reduceMotion;
          final sura = int.tryParse(state.uri.queryParameters['sura'] ?? '');
          final ayah = int.tryParse(state.uri.queryParameters['ayah'] ?? '');
          return AppMotion.fadeThroughPage<void>(
            key: state.pageKey,
            reduceMotion: reduceMotion,
            child: MemorizeScreen(
              initialSura: sura,
              initialAyah: ayah,
            ),
          );
        },
      ),
      GoRoute(
        path: '/reference',
        parentNavigatorKey: rootKey,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final reduceMotion = ref.read(appSettingsProvider).reduceMotion;
          return AppMotion.fadeThroughPage<void>(
            key: state.pageKey,
            reduceMotion: reduceMotion,
            child: const ReferenceScreen(),
          );
        },
      ),
      GoRoute(
        path: '/about',
        parentNavigatorKey: rootKey,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final reduceMotion = ref.read(appSettingsProvider).reduceMotion;
          return AppMotion.fadeThroughPage<void>(
            key: state.pageKey,
            reduceMotion: reduceMotion,
            child: const AboutScreen(),
          );
        },
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: rootKey,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final reduceMotion = ref.read(appSettingsProvider).reduceMotion;
          return AppMotion.fadeThroughPage<void>(
            key: state.pageKey,
            reduceMotion: reduceMotion,
            child: const SettingsScreen(),
          );
        },
      ),
    ],
  );
});
