import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';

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

/// In-memory settings notifier for Step 1 (persisted to user.db in Step 2).
class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  void setThemeMode(AppThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void setLocale(Locale locale) {
    state = state.copyWith(locale: locale);
  }

  void setReduceMotion(bool value) {
    state = state.copyWith(reduceMotion: value);
  }
}

final NotifierProvider<AppSettingsNotifier, AppSettings> appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);
