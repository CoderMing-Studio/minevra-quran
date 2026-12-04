import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/semver.dart';
import '../../data/catalog/catalog_models.dart';
import '../../shared/widgets/widgets.dart';
import '../library/library_state.dart';
import '../settings/app_settings_state.dart';

/// First-launch wizard: Theme & Language -> Core Pack selection -> Sequential download.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  final Set<String> _selectedPackIds = <String>{};
  bool _isDownloadingQueue = false;
  int _downloadedCount = 0;

  Future<void> _goToPackStep() async {
    setState(() => _step = 1);
    final library = ref.read(libraryProvider);
    if (library.catalogPacks.isEmpty && !library.isLoadingCatalog) {
      await ref.read(libraryProvider.notifier).refreshCatalog();
    }
  }

  Future<void> _downloadSelectedAndFinish() async {
    final libraryState = ref.read(libraryProvider);
    final libraryCtrl = ref.read(libraryProvider.notifier);
    final toDownload = libraryState.catalogPacks
        .where((CatalogPack p) => _selectedPackIds.contains(p.id))
        .toList(growable: false);

    if (toDownload.isEmpty) {
      _finish();
      return;
    }

    setState(() {
      _isDownloadingQueue = true;
      _downloadedCount = 0;
    });

    for (final pack in toDownload) {
      await libraryCtrl.downloadPack(pack);
      if (!mounted) return;
      setState(() => _downloadedCount++);
    }

    if (!mounted) return;
    setState(() => _isDownloadingQueue = false);
    _finish();
  }

  void _finish() {
    ref.read(appSettingsProvider.notifier).completeOnboarding();
    if (mounted) {
      context.go('/today');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final settings = ref.watch(appSettingsProvider);
    final settingsCtrl = ref.read(appSettingsProvider.notifier);
    final library = ref.watch(libraryProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                _step == 0
                    ? l10n.onboardingWelcomeTitle
                    : l10n.onboardingStepPacks,
                style: typography.displaySerif,
              ),
              const SizedBox(height: 6),
              Text(
                _step == 0
                    ? l10n.onboardingWelcomeSubtitle
                    : l10n.onboardingPacksSubtitle,
                style: typography.uiBody.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _step == 0
                    ? _buildAppearanceStep(
                        l10n: l10n,
                        typography: typography,
                        settings: settings,
                        settingsCtrl: settingsCtrl,
                      )
                    : _buildPackSelectionStep(
                        l10n: l10n,
                        colors: colors,
                        typography: typography,
                        library: library,
                      ),
              ),
              const SizedBox(height: 12),
              if (_isDownloadingQueue) ...<Widget>[
                LinearProgressIndicator(
                  value: _selectedPackIds.isEmpty
                      ? null
                      : _downloadedCount / _selectedPackIds.length,
                  color: colors.accent,
                  backgroundColor: colors.surfaceAlt,
                ),
                const SizedBox(height: 8),
                Text(
                  '${l10n.onboardingDownloading} ($_downloadedCount/${_selectedPackIds.length})',
                  style: typography.uiLabel,
                  textAlign: TextAlign.center,
                ),
              ] else if (_step == 0)
                PrimaryPillButton(
                  label: l10n.onboardingNext,
                  expanded: true,
                  onPressed: () => unawaited(_goToPackStep()),
                )
              else
                Row(
                  children: <Widget>[
                    FilterCountChip(
                      label: l10n.onboardingBack,
                      onTap: () => setState(() => _step = 0),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _finish,
                      child: Text(
                        l10n.onboardingSkip,
                        style: typography.uiLabel,
                      ),
                    ),
                    const Spacer(),
                    PrimaryPillButton(
                      label: _selectedPackIds.isEmpty
                          ? l10n.onboardingFinish
                          : l10n.onboardingDownloadAndFinish,
                      onPressed: () => unawaited(_downloadSelectedAndFinish()),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppearanceStep({
    required AppLocalizations l10n,
    required AppTypography typography,
    required AppSettings settings,
    required AppSettingsNotifier settingsCtrl,
  }) {
    return ListView(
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
                    onTap: () => settingsCtrl.setThemeMode(AppThemeMode.system),
                  ),
                  FilterCountChip(
                    label: l10n.themePaper,
                    selected: settings.themeMode == AppThemeMode.paper,
                    onTap: () => settingsCtrl.setThemeMode(AppThemeMode.paper),
                  ),
                  FilterCountChip(
                    label: l10n.themeDark,
                    selected: settings.themeMode == AppThemeMode.dark,
                    onTap: () => settingsCtrl.setThemeMode(AppThemeMode.dark),
                  ),
                  FilterCountChip(
                    label: l10n.themeAmoled,
                    selected: settings.themeMode == AppThemeMode.amoled,
                    onTap: () => settingsCtrl.setThemeMode(AppThemeMode.amoled),
                  ),
                  FilterCountChip(
                    label: l10n.themeSepia,
                    selected: settings.themeMode == AppThemeMode.sepia,
                    onTap: () => settingsCtrl.setThemeMode(AppThemeMode.sepia),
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
                    onTap: () => settingsCtrl.setLocale(const Locale('tr')),
                  ),
                  FilterCountChip(
                    label: l10n.langEnglish,
                    selected: settings.locale.languageCode == 'en',
                    onTap: () => settingsCtrl.setLocale(const Locale('en')),
                  ),
                  FilterCountChip(
                    label: l10n.langArabic,
                    selected: settings.locale.languageCode == 'ar',
                    onTap: () => settingsCtrl.setLocale(const Locale('ar')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPackSelectionStep({
    required AppLocalizations l10n,
    required AppColors colors,
    required AppTypography typography,
    required LibraryState library,
  }) {
    if (library.isLoadingCatalog && library.catalogPacks.isEmpty) {
      return ListView.separated(
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => const AppSkeleton(height: 82),
      );
    }

    if (library.catalogPacks.isEmpty) {
      return EmptyStateView(
        title: l10n.emptyDefaultTitle,
        message: l10n.libraryOfflineNotice,
        actionLabel: l10n.libraryRefresh,
        onAction: () =>
            unawaited(ref.read(libraryProvider.notifier).refreshCatalog()),
      );
    }

    return ListView.separated(
      itemCount: library.catalogPacks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int index) {
        final pack = library.catalogPacks[index];
        final selected = _selectedPackIds.contains(pack.id);
        return AppCard(
          onTap: _isDownloadingQueue
              ? null
              : () {
                  setState(() {
                    if (selected) {
                      _selectedPackIds.remove(pack.id);
                    } else {
                      _selectedPackIds.add(pack.id);
                    }
                  });
                },
          child: Row(
            children: <Widget>[
              Checkbox(
                value: selected,
                activeColor: colors.accent,
                onChanged: _isDownloadingQueue
                    ? null
                    : (bool? checked) {
                        setState(() {
                          if (checked ?? false) {
                            _selectedPackIds.add(pack.id);
                          } else {
                            _selectedPackIds.remove(pack.id);
                          }
                        });
                      },
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      pack.title,
                      style: typography.uiBody.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${pack.type.wireValue} · ${pack.lang.toUpperCase()} · ${formatBytes(pack.compressedSize > 0 ? pack.compressedSize : pack.sizeBytes)}',
                      style: typography.uiLabel,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
