import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/app_info.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/platform/reader_platform_services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/update/app_update_checker.dart';
import '../../data/user_db/user_backup_service.dart';
import '../../shared/widgets/widgets.dart';
import '../library/library_state.dart';
import '../memorize/memorize_state.dart';
import '../reader/reader_state.dart';
import '../study/study_state.dart';
import 'app_settings_state.dart';

final Provider<AppUpdateChecker> appUpdateCheckerProvider =
    Provider<AppUpdateChecker>((Ref ref) => AppUpdateChecker());

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busyBackup = false;
  bool _checkingUpdate = false;
  AppUpdateInfo? _lastUpdateInfo;
  String? _updateError;

  Future<void> _exportBackup() async {
    final userDb = ref.read(userDatabaseProvider);
    if (userDb == null || _busyBackup) return;
    final l10n = AppLocalizations.of(context);
    final shareService = ref.read(ayahShareServiceProvider);

    setState(() => _busyBackup = true);
    try {
      final service = UserBackupService(userDb.db);
      final jsonContent = service.exportToJsonString();
      final tempDir = await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final filePath =
          p.join(tempDir.path, 'minevra-quran-backup-$stamp.json');
      await File(filePath).writeAsString(jsonContent);
      await shareService.shareFile(
        filePath,
        subject: l10n.settingsBackupTitle,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsBackupExportSuccess)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.settingsBackupError}: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _busyBackup = false);
      }
    }
  }

  Future<void> _importBackup() async {
    final userDb = ref.read(userDatabaseProvider);
    if (userDb == null || _busyBackup) return;
    final l10n = AppLocalizations.of(context);

    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['json', 'gz'],
    );
    final filePath = picked?.files.single.path;
    if (filePath == null || !mounted) return;

    final mode = await showAppBottomSheet<BackupRestoreMode>(
      context: context,
      title: l10n.settingsBackupRestoreModeTitle,
      builder: (BuildContext sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.settingsBackupRestoreModeSubtitle,
            style: sheetContext.typography.uiBody.copyWith(
              color: sheetContext.colors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          PrimaryPillButton(
            label: l10n.settingsBackupModeMerge,
            icon: Icons.merge_type_rounded,
            expanded: true,
            onPressed: () =>
                Navigator.of(sheetContext).pop(BackupRestoreMode.merge),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () =>
                Navigator.of(sheetContext).pop(BackupRestoreMode.replace),
            icon: const Icon(Icons.restore_rounded, size: 18),
            label: Text(l10n.settingsBackupModeReplace),
          ),
        ],
      ),
    );
    if (mode == null || !mounted) return;

    setState(() => _busyBackup = true);
    try {
      final bytes = await File(filePath).readAsBytes();
      final service = UserBackupService(userDb.db);
      final report = service.restoreFromBytes(bytes, mode: mode);

      // Refresh in-memory providers so restored settings & study data appear immediately.
      ref.read(appSettingsProvider.notifier).reloadFromDb();
      ref.invalidate(studyProvider);
      ref.invalidate(memorizeProvider);
      ref.invalidate(readerProvider);

      if (!mounted) return;
      await _showRestoreReportSheet(report);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.settingsBackupError}: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _busyBackup = false);
      }
    }
  }

  Future<void> _showRestoreReportSheet(BackupRestoreReport report) {
    final l10n = AppLocalizations.of(context);
    return showAppBottomSheet<void>(
      context: context,
      title: l10n.settingsBackupRestoreSuccess,
      builder: (BuildContext sheetContext) {
        final colors = sheetContext.colors;
        final typography = sheetContext.typography;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '${l10n.settingsBackupRestoredCount}: ${report.totalRestoredRows}',
              style: typography.uiBody,
            ),
            if (report.missingPacks.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                l10n.settingsBackupMissingPacksTitle,
                style: typography.uiLabel.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: report.missingPacks
                    .map((BackupPackManifestEntry e) => TagPill(label: e.title))
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              PrimaryPillButton(
                label: l10n.readerGoToLibrary,
                icon: Icons.collections_bookmark_outlined,
                expanded: true,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  context.go('/library');
                },
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _checkUpdates() async {
    if (_checkingUpdate) return;
    setState(() {
      _checkingUpdate = true;
      _updateError = null;
    });
    try {
      final info = await ref.read(appUpdateCheckerProvider).checkLatest();
      if (!mounted) return;
      setState(() => _lastUpdateInfo = info);
    } catch (error) {
      if (!mounted) return;
      setState(() => _updateError = error.toString());
    } finally {
      if (mounted) {
        setState(() => _checkingUpdate = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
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
          const SizedBox(height: 12),
          // Backup & Restore card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.settingsBackupTitle, style: typography.titleSerif),
                const SizedBox(height: 6),
                Text(
                  l10n.settingsBackupSubtitle,
                  style: typography.uiBody.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: 12),
                PrimaryPillButton(
                  label: l10n.settingsBackupExportAction,
                  icon: Icons.backup_outlined,
                  expanded: true,
                  onPressed: _busyBackup ? null : () => unawaited(_exportBackup()),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _busyBackup ? null : () => unawaited(_importBackup()),
                  icon: const Icon(Icons.restore_page_outlined, size: 18),
                  label: Text(l10n.settingsBackupRestoreAction),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Optional in-app update check (OFF by default, manual trigger only)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: colors.accent,
                  title: Text(
                    l10n.settingsUpdateCheckTitle,
                    style: typography.uiBody.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.settingsUpdateCheckSubtitle,
                    style: typography.uiLabel,
                  ),
                  value: settings.updateCheckEnabled,
                  onChanged: notifier.setUpdateCheckEnabled,
                ),
                if (settings.updateCheckEnabled) ...<Widget>[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed:
                        _checkingUpdate ? null : () => unawaited(_checkUpdates()),
                    icon: const Icon(Icons.system_update_outlined, size: 18),
                    label: Text(
                      _checkingUpdate
                          ? l10n.settingsUpdateChecking
                          : l10n.settingsUpdateCheckNow,
                    ),
                  ),
                  if (_updateError != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      _updateError!,
                      style: typography.uiLabel.copyWith(color: colors.accent),
                    ),
                  ] else if (_lastUpdateInfo != null) ...<Widget>[
                    const SizedBox(height: 10),
                    if (_lastUpdateInfo!.hasUpdate) ...<Widget>[
                      Text(
                        '${l10n.settingsUpdateAvailable}: '
                        'v${_lastUpdateInfo!.latestVersion}',
                        style: typography.uiBody.copyWith(
                          color: colors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: () async {
                          final url = _lastUpdateInfo!.apkDownloadUrl ??
                              _lastUpdateInfo!.releaseUrl;
                          await Clipboard.setData(ClipboardData(text: url));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.settingsUpdateLinkCopied),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: Text(l10n.settingsUpdateCopyApkLink),
                      ),
                    ] else
                      Text(
                        '${l10n.settingsUpdateUpToDate} (v${AppInfo.appVersion})',
                        style: typography.uiLabel.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          // About -> Sources & Licenses
          AppCard(
            onTap: () => context.push('/about'),
            child: Row(
              children: <Widget>[
                Icon(Icons.info_outline_rounded, color: colors.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.aboutTitle,
                        style: typography.uiBody.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'v${AppInfo.appVersion} · ${l10n.aboutSourcesTitle}',
                        style: typography.uiLabel,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: colors.textMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
