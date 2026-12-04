import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../arabic_display_formatter.dart';
import '../reader_state.dart';
import 'rich_markup_text.dart';

/// Comparison mode bottom sheet displaying all installed translations stacked
/// vertically for a single ayah.
class AyahCompareSheet extends StatelessWidget {
  const AyahCompareSheet({
    super.key,
    required this.ayah,
    required this.display,
    required this.entries,
    this.onTapFootnote,
    this.onTapCrossRef,
  });

  final AyahRecord ayah;
  final ReaderDisplaySettings display;
  final List<TranslationComparisonEntry> entries;
  final void Function(String packId, String footnoteId)? onTapFootnote;
  final CrossRefTapCallback? onTapCrossRef;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final maxHeight = MediaQuery.of(context).size.height * 0.78;

    final arabicText = ArabicDisplayFormatter.formatAyahText(
      ayah: ayah,
      script: display.script,
      showHarakat: display.showHarakat,
      showPauseMarks: display.showPauseMarks,
    );

    return SizedBox(
      height: maxHeight,
      child: entries.isEmpty
          ? EmptyStateView(
              title: l10n.sourcesEmptyTranslations,
              icon: Icons.compare_arrows_rounded,
            )
          : ListView.builder(
              itemCount: entries.length + 1,
              itemBuilder: (BuildContext context, int index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      useAltSurface: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            '${ayah.sura}:${ayah.ayah}',
                            style: typography.tagMono.copyWith(
                              color: colors.accent,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            arabicText,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.right,
                            style: typography.arabicQuran.copyWith(
                              fontFamily: display.fontFamily.fontFamilyName,
                              fontSize: 24,
                              height: 1.9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final entry = entries[index - 1];
                final metaLine = <String>[
                  if (entry.pack.author != null &&
                      entry.pack.author!.isNotEmpty)
                    entry.pack.author!,
                  'v${entry.pack.version}',
                  entry.pack.license,
                ].join(' · ');

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          entry.pack.title,
                          style: typography.uiBody.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(metaLine, style: typography.uiLabel),
                        const SizedBox(height: 8),
                        if (entry.verse != null)
                          RichMarkupText(
                            text: entry.verse!.text,
                            style: typography.translation.copyWith(
                              fontSize: display.translationFontSize,
                            ),
                            onTapFootnote: onTapFootnote != null
                                ? (String fnId) =>
                                    onTapFootnote!(entry.pack.packId, fnId)
                                : null,
                            onTapCrossRef: onTapCrossRef,
                          )
                        else
                          Text(
                            '—',
                            style: typography.uiLabel,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
