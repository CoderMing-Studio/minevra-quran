import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/user_db/user_settings_repository.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.locale = const Locale('tr'),
    this.reduceMotion = false,
  });

  final AppThemeMode themeMode;
  final Locale locale;
  final bool reduceMotion;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    Locale? locale,
    bool? reduceMotion,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      reduceMotion: reduceMotion ?? this.reduceMotion,
    );
  }
}

/// Overridden in `main.dart` with the real `user.db`-backed repository.
/// Stays `null` in isolated widget tests so they run without filesystem setup.
final Provider<UserSettingsRepository?> userSettingsRepositoryProvider =
    Provider<UserSettingsRepository?>((Ref ref) => null);

class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final repo = ref.watch(userSettingsRepositoryProvider);
    if (repo != null) {
      return repo.load();
    }
    return const AppSettings();
  }

  void setThemeMode(AppThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    ref.read(userSettingsRepositoryProvider)?.saveThemeMode(mode);
  }

  void setLocale(Locale locale) {
    state = state.copyWith(locale: locale);
    ref.read(userSettingsRepositoryProvider)?.saveLocale(locale);
  }

  void setReduceMotion(bool value) {
    state = state.copyWith(reduceMotion: value);
    ref.read(userSettingsRepositoryProvider)?.saveReduceMotion(value);
  }
}

final NotifierProvider<AppSettingsNotifier, AppSettings> appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);
