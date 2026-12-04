import 'package:flutter/material.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../core/theme/app_theme.dart';
import '../../features/settings/app_settings_state.dart';

/// Persists application settings in `user.db`'s `settings` table (no SharedPreferences).
class UserSettingsRepository {
  const UserSettingsRepository(this._db);

  final Database _db;

  static const String _keyThemeMode = 'ui.theme_mode';
  static const String _keyLocale = 'ui.locale';
  static const String _keyReduceMotion = 'ui.reduce_motion';
  static const String _keyOnboardingCompleted = 'onboarding.completed';
  static const String _keyKeepScreenOn = 'reader.keep_screen_on';
  static const String _keyUpdateCheckEnabled = 'app.update_check_enabled';

  AppSettings load() {
    final rows = _db.select(
      'SELECT key, value FROM settings WHERE key IN (?, ?, ?, ?, ?, ?)',
      <Object?>[
        _keyThemeMode,
        _keyLocale,
        _keyReduceMotion,
        _keyOnboardingCompleted,
        _keyKeepScreenOn,
        _keyUpdateCheckEnabled,
      ],
    );

    final map = <String, String>{};
    for (final row in rows) {
      map[row['key'] as String] = row['value'] as String;
    }

    final themeMode = _parseThemeMode(map[_keyThemeMode]);
    final locale = _parseLocale(map[_keyLocale]);
    final reduceMotion = map[_keyReduceMotion] == 'true';
    final onboardingCompleted = map[_keyOnboardingCompleted] == 'true';
    final keepScreenOn = map[_keyKeepScreenOn] != 'false';
    final updateCheckEnabled = map[_keyUpdateCheckEnabled] == 'true';

    return AppSettings(
      themeMode: themeMode,
      locale: locale,
      reduceMotion: reduceMotion,
      onboardingCompleted: onboardingCompleted,
      keepScreenOn: keepScreenOn,
      updateCheckEnabled: updateCheckEnabled,
    );
  }

  String? getRaw(String key) {
    final rows = _db.select(
      'SELECT value FROM settings WHERE key = ? LIMIT 1',
      <Object?>[key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  void setRaw(String key, String value) {
    _upsert(key, value);
  }

  void saveThemeMode(AppThemeMode mode) {
    _upsert(_keyThemeMode, mode.name);
  }

  void saveLocale(Locale locale) {
    _upsert(_keyLocale, locale.languageCode);
  }

  void saveReduceMotion(bool value) {
    _upsert(_keyReduceMotion, value ? 'true' : 'false');
  }

  void saveOnboardingCompleted(bool value) {
    _upsert(_keyOnboardingCompleted, value ? 'true' : 'false');
  }

  void saveKeepScreenOn(bool value) {
    _upsert(_keyKeepScreenOn, value ? 'true' : 'false');
  }

  void saveUpdateCheckEnabled(bool value) {
    _upsert(_keyUpdateCheckEnabled, value ? 'true' : 'false');
  }

  void _upsert(String key, String value) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _db.execute(
      '''
      INSERT INTO settings(key, value, updated_at)
      VALUES (?, ?, ?)
      ON CONFLICT(key) DO UPDATE SET
        value = excluded.value,
        updated_at = excluded.updated_at
      ''',
      <Object?>[key, value, now],
    );
  }

  AppThemeMode _parseThemeMode(String? raw) {
    for (final mode in AppThemeMode.values) {
      if (mode.name == raw) return mode;
    }
    return AppThemeMode.system;
  }

  Locale _parseLocale(String? raw) {
    if (raw == 'en' || raw == 'ar' || raw == 'tr') {
      return Locale(raw!);
    }
    return const Locale('tr');
  }
}
