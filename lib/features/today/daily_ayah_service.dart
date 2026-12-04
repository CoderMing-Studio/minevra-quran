import 'package:flutter/foundation.dart';

import '../../data/packs/pack_models.dart';
import '../../data/packs/pack_reader.dart';

@immutable
class DailyAyahPick {
  const DailyAyahPick({
    required this.ayah,
    required this.suraInfo,
    this.translationText,
    this.fromCuratedList = false,
  });

  final AyahRecord ayah;
  final SuraInfo? suraInfo;
  final String? translationText;
  final bool fromCuratedList;
}

/// Deterministically selects the "Ayah of the Day" for a given calendar date.
///
/// Priority:
/// 1. If the installed `quran` pack includes a `daily_picks` table, picks from
///    it deterministically by day-of-year.
/// 2. Otherwise hashes `(year, month, day)` modulo total ayahs in the pack.
abstract final class DailyAyahService {
  static DailyAyahPick? pickForDate({
    required DateTime date,
    required PackReader quranReader,
    PackReader? translationReader,
  }) {
    final daySeed = _daySeed(date);
    final dayOfYear = _dayOfYear(date);

    final curated = quranReader.getDailyPicks();
    if (curated.isNotEmpty) {
      DailyPickRecord? exact;
      for (final item in curated) {
        if (item.dayOfYear == dayOfYear) {
          exact = item;
          break;
        }
      }
      final chosen = exact ?? curated[daySeed % curated.length];
      final ayah = quranReader.getAyah(chosen.sura, chosen.ayah);
      if (ayah != null) {
        return _buildPick(
          ayah: ayah,
          quranReader: quranReader,
          translationReader: translationReader,
          fromCuratedList: true,
        );
      }
    }

    final total = quranReader.getTotalAyahCount();
    if (total <= 0) return null;

    final offset = daySeed % total;
    final ayah = quranReader.getAyahAtOffset(offset);
    if (ayah == null) return null;

    return _buildPick(
      ayah: ayah,
      quranReader: quranReader,
      translationReader: translationReader,
      fromCuratedList: false,
    );
  }

  static DailyAyahPick _buildPick({
    required AyahRecord ayah,
    required PackReader quranReader,
    required PackReader? translationReader,
    required bool fromCuratedList,
  }) {
    final suraInfo = quranReader.getSura(ayah.sura);
    final translation =
        translationReader?.getTranslationVerse(ayah.sura, ayah.ayah);
    return DailyAyahPick(
      ayah: ayah,
      suraInfo: suraInfo,
      translationText: translation?.text,
      fromCuratedList: fromCuratedList,
    );
  }

  static int _dayOfYear(DateTime date) {
    final startOfYear = DateTime.utc(date.year, 1, 1);
    final current = DateTime.utc(date.year, date.month, date.day);
    return current.difference(startOfYear).inDays + 1;
  }

  static int _daySeed(DateTime date) {
    // Deterministic integer mixing based solely on YYYY-MM-DD.
    final yyyymmdd = date.year * 10000 + date.month * 100 + date.day;
    return ((yyyymmdd * 2654435761) & 0x7fffffff);
  }
}
