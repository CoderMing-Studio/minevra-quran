import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../tajweed_palette.dart';

/// Detailed word analysis bottom sheet.
/// Strictly hides any field not provided by the installed `words` pack.
class WordAnalysisSheet extends StatelessWidget {
  const WordAnalysisSheet({
    super.key,
    required this.word,
    required this.fontFamily,
    this.onTapRoot,
  });

  final WordRecord word;
  final String fontFamily;
  final ValueChanged<String>? onTapRoot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    final rows = <({String label, String value})>[
      if (word.transliteration != null)
        (label: l10n.wordTransliteration, value: word.transliteration!),
      if (word.gloss.trim().isNotEmpty)
        (label: l10n.wordGloss, value: word.gloss.trim()),
      if (word.contextMeaning != null)
        (label: l10n.wordContextMeaning, value: word.contextMeaning!),
      if (word.pos != null) (label: l10n.wordPos, value: word.pos!),
      if (word.lemma != null) (label: l10n.wordLemma, value: word.lemma!),
      if (word.verbForm != null)
        (label: l10n.wordVerbForm, value: word.verbForm!),
      if (word.pronounNote != null)
        (label: l10n.wordPronounNote, value: word.pronounNote!),
      if (word.morphology != null)
        (label: l10n.wordMorphology, value: word.morphology!),
      if (word.irab != null) (label: l10n.wordIrab, value: word.irab!),
    ];

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: colors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius - 4),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    word.textAr,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: typography.arabicQuran.copyWith(
                      fontFamily: fontFamily,
                      fontSize: 32,
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${word.sura}:${word.ayah} · #${word.position}',
                    style: typography.tagMono,
                  ),
                ],
              ),
            ),
            if (word.root != null) ...<Widget>[
              const SizedBox(height: 12),
              AppCard(
                useAltSurface: true,
                onTap: onTapRoot != null ? () => onTapRoot!(word.root!) : null,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    Text(
                      l10n.wordRoot,
                      style: typography.uiLabel,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        word.root!,
                        textDirection: TextDirection.rtl,
                        style: typography.arabicAlt.copyWith(
                          fontSize: 20,
                          color: colors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      l10n.wordViewRootOccurrences,
                      style: typography.uiLabel.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: colors.accent,
                    ),
                  ],
                ),
              ),
            ],
            if (rows.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(row.label, style: typography.uiLabel),
                      const SizedBox(height: 2),
                      Text(
                        row.value,
                        style: typography.uiBody.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Lists all occurrences of a given Arabic root across the Quran,
/// grouped by derived lemma/form.
class RootOccurrencesSheet extends StatelessWidget {
  const RootOccurrencesSheet({
    super.key,
    required this.root,
    required this.occurrences,
    required this.onJumpToAyah,
  });

  final String root;
  final List<WordRecord> occurrences;
  final void Function(int sura, int ayah) onJumpToAyah;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final maxHeight = MediaQuery.of(context).size.height * 0.74;

    final grouped = <String, List<WordRecord>>{};
    for (final w in occurrences) {
      final groupKey = w.lemma ?? w.textAr;
      grouped.putIfAbsent(groupKey, () => <WordRecord>[]).add(w);
    }
    final groups = grouped.entries.toList(growable: false);

    return SizedBox(
      height: maxHeight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                root,
                textDirection: TextDirection.rtl,
                style: typography.arabicAlt.copyWith(
                  fontSize: 22,
                  color: colors.accent,
                ),
              ),
              const Spacer(),
              FilterCountChip(
                label: l10n.wordOccurrencesCount,
                count: occurrences.length,
                selected: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: occurrences.isEmpty
                ? EmptyStateView(
                    title: l10n.searchNoResults,
                    icon: Icons.search_off_rounded,
                  )
                : ListView.builder(
                    itemCount: groups.length,
                    itemBuilder: (BuildContext context, int index) {
                      final entry = groups[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Text(
                                    entry.key,
                                    textDirection: TextDirection.rtl,
                                    style: typography.arabicAlt.copyWith(
                                      fontSize: 20,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${entry.value.length}',
                                    style: typography.tagMono.copyWith(
                                      color: colors.accent,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: <Widget>[
                                  for (final item in entry.value)
                                    FilterCountChip(
                                      label:
                                          '${item.referenceLabel} · ${item.gloss}',
                                      onTap: () {
                                        Navigator.of(context).pop();
                                        onJumpToAyah(item.sura, item.ayah);
                                      },
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Tajweed color legend bottom sheet.
class TajweedLegendSheet extends StatelessWidget {
  const TajweedLegendSheet({super.key});

  String _ruleLabel(AppLocalizations l10n, String rule) {
    return switch (rule) {
      'ghunnah' => l10n.tajweedRuleGhunnah,
      'idgham' => l10n.tajweedRuleIdgham,
      'ikhfa' => l10n.tajweedRuleIkhfa,
      'iqlab' => l10n.tajweedRuleIqlab,
      'qalqalah' => l10n.tajweedRuleQalqalah,
      'madd' => l10n.tajweedRuleMadd,
      _ => rule,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final typography = context.typography;
    final brightness = Theme.of(context).brightness;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final rule in TajweedPalette.knownRules)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: <Widget>[
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: TajweedPalette.colorForRule(
                      rule,
                      brightness: brightness,
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _ruleLabel(l10n, rule),
                    style: typography.uiBody,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
