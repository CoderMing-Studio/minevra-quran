import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';

/// Displays sura metadata (Meccan/Medinan, ayah count, revelation order)
/// and optional themes / asbab al-nuzul / summary when provided by the pack.
class SuraInfoSheet extends StatelessWidget {
  const SuraInfoSheet({
    super.key,
    required this.sura,
  });

  final SuraInfo sura;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final langCode = Localizations.localeOf(context).languageCode;
    final place = sura.revelationPlace.toLowerCase() == 'medinan'
        ? l10n.readerMedinan
        : l10n.readerMeccan;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              sura.nameAr,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: typography.arabicAlt.copyWith(fontSize: 26),
            ),
            const SizedBox(height: 4),
            Text(
              '${sura.sura}. ${sura.localizedName(langCode)}',
              textAlign: TextAlign.center,
              style: typography.titleSerif,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: <Widget>[
                FilterCountChip(label: place, selected: true),
                FilterCountChip(
                  label: '${sura.ayahCount} ${l10n.readerAyahUnit}',
                ),
                FilterCountChip(
                  label: '${l10n.suraInfoRevelationOrder}: ${sura.revelationOrder}',
                ),
              ],
            ),
            if (sura.themes != null && sura.themes!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                l10n.suraInfoThemes,
                style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(sura.themes!, style: typography.translation),
            ],
            if (sura.asbabNuzul != null &&
                sura.asbabNuzul!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                l10n.suraInfoAsbab,
                style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(sura.asbabNuzul!, style: typography.translation),
            ],
            if (sura.summary != null && sura.summary!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                l10n.suraInfoSummary,
                style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(sura.summary!, style: typography.translation),
            ],
            if ((sura.themes == null || sura.themes!.isEmpty) &&
                (sura.asbabNuzul == null || sura.asbabNuzul!.isEmpty) &&
                (sura.summary == null || sura.summary!.isEmpty)) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                l10n.suraInfoNoExtra,
                textAlign: TextAlign.center,
                style: typography.uiLabel.copyWith(color: colors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
