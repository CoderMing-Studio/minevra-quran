import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/widgets/widgets.dart';
import 'app_settings_state.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.settingsTheme, style: typography.titleSerif),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    FilterCountChip(
                      label: l10n.themeSystem,
                      selected: settings.themeMode == AppThemeMode.system,
                      onTap: () => notifier.setThemeMode(AppThemeMode.system),
                    ),
                    FilterCountChip(
                      label: l10n.themePaper,
                      selected: settings.themeMode == AppThemeMode.paper,
                      onTap: () => notifier.setThemeMode(AppThemeMode.paper),
                    ),
                    FilterCountChip(
                      label: l10n.themeDark,
                      selected: settings.themeMode == AppThemeMode.dark,
                      onTap: () => notifier.setThemeMode(AppThemeMode.dark),
                    ),
                    FilterCountChip(
                      label: l10n.themeAmoled,
                      selected: settings.themeMode == AppThemeMode.amoled,
                      onTap: () => notifier.setThemeMode(AppThemeMode.amoled),
                    ),
                    FilterCountChip(
                      label: l10n.themeSepia,
                      selected: settings.themeMode == AppThemeMode.sepia,
                      onTap: () => notifier.setThemeMode(AppThemeMode.sepia),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.settingsLanguage, style: typography.titleSerif),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    FilterCountChip(
                      label: l10n.langTurkish,
                      selected: settings.locale.languageCode == 'tr',
                      onTap: () => notifier.setLocale(const Locale('tr')),
                    ),
                    FilterCountChip(
                      label: l10n.langEnglish,
                      selected: settings.locale.languageCode == 'en',
                      onTap: () => notifier.setLocale(const Locale('en')),
                    ),
                    FilterCountChip(
                      label: l10n.langArabic,
                      selected: settings.locale.languageCode == 'ar',
                      onTap: () => notifier.setLocale(const Locale('ar')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: <Widget>[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: colors.accent,
                  title: Text(
                    l10n.settingsReduceMotion,
                    style: typography.uiBody.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.settingsReduceMotionSubtitle,
                    style: typography.uiLabel,
                  ),
                  value: settings.reduceMotion,
                  onChanged: notifier.setReduceMotion,
                ),
                const Divider(height: 16),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: colors.accent,
                  title: Text(
                    l10n.settingsKeepScreenOn,
                    style: typography.uiBody.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.settingsKeepScreenOnSubtitle,
                    style: typography.uiLabel,
                  ),
                  value: settings.keepScreenOn,
                  onChanged: notifier.setKeepScreenOn,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
