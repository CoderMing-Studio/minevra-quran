import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../study/widgets/simple_markdown_view.dart';

String localizedReferenceCategoryLabel(
  AppLocalizations l10n,
  ReferenceCategory category,
) {
  switch (category) {
    case ReferenceCategory.concept:
      return l10n.referenceCategoryConcept;
    case ReferenceCategory.person:
      return l10n.referenceCategoryPerson;
    case ReferenceCategory.story:
      return l10n.referenceCategoryStory;
    case ReferenceCategory.place:
      return l10n.referenceCategoryPlace;
    case ReferenceCategory.chronology:
      return l10n.referenceCategoryChronology;
    case ReferenceCategory.other:
      return l10n.referenceCategoryOther;
  }
}

Future<void> showReferenceEntrySheet({
  required BuildContext context,
  required ReferenceEntryRecord entry,
  required List<AyahLinkRecord> ayahs,
  required void Function(int sura, int ayah) onJumpToAyah,
}) {
  return showAppBottomSheet<void>(
    context: context,
    title: entry.title,
    builder: (BuildContext sheetContext) {
      final l10n = AppLocalizations.of(sheetContext);
      final colors = sheetContext.colors;
      final typography = sheetContext.typography;

      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.72,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  TagPill(
                    label: localizedReferenceCategoryLabel(
                      l10n,
                      entry.category,
                    ),
                  ),
                  if (entry.packTitle != null && entry.packTitle!.isNotEmpty)
                    TagPill(label: entry.packTitle!),
                ],
              ),
              if (entry.summary != null && entry.summary!.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  entry.summary!,
                  style: typography.translation.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SimpleMarkdownView(markdown: entry.bodyMd),
              if (ayahs.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Divider(color: colors.border, height: 1),
                const SizedBox(height: 10),
                Text(
                  l10n.referenceLinkedAyahs,
                  style: typography.uiLabel.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ayahs
                      .map(
                        (AyahLinkRecord link) => TagPill(
                          label: link.referenceLabel,
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onJumpToAyah(link.sura, link.ayah);
                          },
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
              if (entry.source != null && entry.source!.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  '${l10n.referenceSourceLabel}: ${entry.source!}',
                  style: typography.uiLabel.copyWith(color: colors.textMuted),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

Future<void> showHadithDetailSheet({
  required BuildContext context,
  required HadithRecord hadith,
  required List<AyahLinkRecord> ayahs,
  required void Function(int sura, int ayah) onJumpToAyah,
}) {
  final headerTitle = hadith.collectionTitle ?? hadith.packTitle ?? hadith.id;
  return showAppBottomSheet<void>(
    context: context,
    title: headerTitle,
    builder: (BuildContext sheetContext) {
      final l10n = AppLocalizations.of(sheetContext);
      final colors = sheetContext.colors;
      final typography = sheetContext.typography;

      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.72,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  if (hadith.bookNo != null)
                    TagPill(label: '${l10n.hadithBookLabel} ${hadith.bookNo}'),
                  if (hadith.hadithNo != null)
                    TagPill(
                      label: '${l10n.hadithNumberLabel} ${hadith.hadithNo}',
                    ),
                  if (hadith.grade != null)
                    TagPill(label: '${l10n.hadithGradeLabel}: ${hadith.grade}'),
                ],
              ),
              if (hadith.textAr != null && hadith.textAr!.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  hadith.textAr!,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: typography.arabicQuran.copyWith(
                    fontSize: 21,
                    height: 1.8,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(hadith.text, style: typography.translation),
              if (ayahs.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Divider(color: colors.border, height: 1),
                const SizedBox(height: 10),
                Text(
                  l10n.referenceLinkedAyahs,
                  style: typography.uiLabel.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ayahs
                      .map(
                        (AyahLinkRecord link) => TagPill(
                          label: link.referenceLabel,
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onJumpToAyah(link.sura, link.ayah);
                          },
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
              if (hadith.source != null && hadith.source!.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  '${l10n.referenceSourceLabel}: ${hadith.source!}',
                  style: typography.uiLabel.copyWith(color: colors.textMuted),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
