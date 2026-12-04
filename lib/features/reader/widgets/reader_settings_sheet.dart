import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../settings/app_settings_state.dart';
import '../arabic_display_formatter.dart';
import '../reader_state.dart';
import 'word_analysis_sheet.dart';

/// Bottom sheet for Arabic font/script, harakat/pause marks, font sizes,
/// multi-translation selection, Keep Screen On, and Focus (Zen) mode.
class ReaderSettingsSheet extends ConsumerWidget {
  const ReaderSettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = ref.watch(readerProvider);
    final controller = ref.read(readerProvider.notifier);
    final appSettings = ref.watch(appSettingsProvider);
    final appSettingsNotifier = ref.read(appSettingsProvider.notifier);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.76,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.readerFontFamily,
              style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilterCountChip(
                  label: 'Amiri Quran',
                  selected:
                      state.display.fontFamily == ArabicFontFamily.amiriQuran,
                  onTap: () =>
                      controller.setArabicFont(ArabicFontFamily.amiriQuran),
                ),
                FilterCountChip(
                  label: 'Noto Naskh',
                  selected:
                      state.display.fontFamily == ArabicFontFamily.notoNaskh,
                  onTap: () =>
                      controller.setArabicFont(ArabicFontFamily.notoNaskh),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              l10n.readerScriptStyle,
              style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final script in state.availableScripts)
                  FilterCountChip(
                    label: _scriptLabel(l10n, script),
                    selected: state.display.script == script,
                    onTap: () => controller.setArabicScript(script),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeColor: colors.accent,
              title: Text(l10n.readerShowHarakat, style: typography.uiBody),
              value: state.display.showHarakat,
              onChanged: controller.setShowHarakat,
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeColor: colors.accent,
              title: Text(l10n.readerShowPauseMarks, style: typography.uiBody),
              value: state.display.showPauseMarks,
              onChanged: controller.setShowPauseMarks,
            ),
            const Divider(height: 16),
            Text(
              '${l10n.readerArabicSize}: ${state.display.arabicFontSize.round()}',
              style: typography.uiLabel,
            ),
            Slider(
              value: state.display.arabicFontSize,
              min: 18,
              max: 42,
              divisions: 12,
              activeColor: colors.accent,
              onChanged: controller.setArabicFontSize,
            ),
            Text(
              '${l10n.readerTranslationSize}: ${state.display.translationFontSize.toStringAsFixed(1)}',
              style: typography.uiLabel,
            ),
            Slider(
              value: state.display.translationFontSize,
              min: 13,
              max: 24,
              divisions: 11,
              activeColor: colors.accent,
              onChanged: controller.setTranslationFontSize,
            ),
            if (state.hasWordsPack) ...<Widget>[
              const Divider(height: 16),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeColor: colors.accent,
                title: Text(l10n.readerShowWordByWord, style: typography.uiBody),
                value: state.display.showWordByWord,
                onChanged: controller.setShowWordByWord,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeColor: colors.accent,
                title: Text(
                  l10n.readerShowTransliteration,
                  style: typography.uiBody,
                ),
                value: state.display.showTransliteration,
                onChanged: controller.setShowTransliteration,
              ),
            ],
            if (state.hasTajweedPack) ...<Widget>[
              const Divider(height: 16),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeColor: colors.accent,
                title: Text(l10n.readerShowTajweed, style: typography.uiBody),
                value: state.display.showTajweed,
                onChanged: controller.setShowTajweed,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () {
                    unawaited(
                      showAppBottomSheet<void>(
                        context: context,
                        title: l10n.tajweedLegendTitle,
                        builder: (BuildContext sheetContext) =>
                            const TajweedLegendSheet(),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.palette_outlined,
                    size: 16,
                    color: colors.accent,
                  ),
                  label: Text(
                    l10n.tajweedLegendTitle,
                    style: typography.uiLabel.copyWith(color: colors.accent),
                  ),
                ),
              ),
            ],
            if (state.installedTranslations.isNotEmpty) ...<Widget>[
              const Divider(height: 16),
              Text(
                l10n.readerTranslations,
                style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final pack in state.installedTranslations)
                    FilterCountChip(
                      label: pack.title,
                      selected:
                          state.selectedTranslationIds.contains(pack.packId),
                      onTap: () =>
                          controller.toggleTranslationPack(pack.packId),
                    ),
                ],
              ),
            ],
            const Divider(height: 20),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeColor: colors.accent,
              title: Text(
                l10n.settingsKeepScreenOn,
                style: typography.uiBody,
              ),
              subtitle: Text(
                l10n.settingsKeepScreenOnSubtitle,
                style: typography.uiLabel,
              ),
              value: appSettings.keepScreenOn,
              onChanged: (bool value) {
                appSettingsNotifier.setKeepScreenOn(value);
                controller.syncKeepScreenOn(isReaderVisible: true);
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeColor: colors.accent,
              title: Text(l10n.readerZenMode, style: typography.uiBody),
              subtitle: Text(
                l10n.readerZenModeSubtitle,
                style: typography.uiLabel,
              ),
              value: state.isZenMode,
              onChanged: (bool value) {
                controller.toggleZenMode(value);
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  String _scriptLabel(AppLocalizations l10n, ArabicScriptOption script) {
    return switch (script) {
      ArabicScriptOption.uthmani => l10n.readerScriptUthmani,
      ArabicScriptOption.simple => l10n.readerScriptSimple,
      ArabicScriptOption.madani => l10n.readerScriptMadani,
      ArabicScriptOption.indopak => l10n.readerScriptIndopak,
    };
  }
}
