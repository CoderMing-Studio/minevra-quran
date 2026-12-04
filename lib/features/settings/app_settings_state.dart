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
    this.onboardingCompleted = true,
    this.keepScreenOn = true,
    this.updateCheckEnabled = false,
  });

  final AppThemeMode themeMode;
  final Locale locale;
  final bool reduceMotion;
  final bool onboardingCompleted;
  final bool keepScreenOn;
  final bool updateCheckEnabled;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    Locale? locale,
    bool? reduceMotion,
    bool? onboardingCompleted,
    bool? keepScreenOn,
    bool? updateCheckEnabled,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      updateCheckEnabled: updateCheckEnabled ?? this.updateCheckEnabled,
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

  void setKeepScreenOn(bool value) {
    state = state.copyWith(keepScreenOn: value);
    ref.read(userSettingsRepositoryProvider)?.saveKeepScreenOn(value);
  }

  void setUpdateCheckEnabled(bool value) {
    state = state.copyWith(updateCheckEnabled: value);
    ref.read(userSettingsRepositoryProvider)?.saveUpdateCheckEnabled(value);
  }

  void reloadFromDb() {
    final repo = ref.read(userSettingsRepositoryProvider);
    if (repo != null) {
      state = repo.load();
    }
  }

  void completeOnboarding() {
    state = state.copyWith(onboardingCompleted: true);
    ref.read(userSettingsRepositoryProvider)?.saveOnboardingCompleted(true);
  }
}

final NotifierProvider<AppSettingsNotifier, AppSettings> appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);
