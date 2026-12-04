import 'package:flutter/foundation.dart';

/// Extensible pack types defined in `docs/PACK_SPEC.md`.
/// Unknown wire values map to [PackType.unknown] so future types never crash.
enum PackType {
  quran('quran'),
  translation('translation'),
  tafsir('tafsir'),
  words('words'),
  tajweed('tajweed'),
  topics('topics'),
  hadith('hadith'),
  reference('reference'),
  unknown('unknown');

  const PackType(this.wireValue);

  final String wireValue;

  static PackType fromWire(String raw) {
    for (final value in PackType.values) {
      if (value.wireValue == raw) return value;
    }
    return PackType.unknown;
  }
}

/// Script variants that a `quran` pack may optionally expose in `ayahs`.
enum ArabicScriptOption {
  uthmani('uthmani', 'text_uthmani'),
  simple('simple', 'text_simple'),
  madani('madani', 'text_madani'),
  indopak('indopak', 'text_indopak');

  const ArabicScriptOption(this.wireValue, this.columnName);

  final String wireValue;
  final String columnName;

  static ArabicScriptOption fromWire(String? raw) {
    for (final value in ArabicScriptOption.values) {
      if (value.wireValue == raw) return value;
    }
    return ArabicScriptOption.uthmani;
  }
}

/// Thrown when an installed pack requires a newer app version.
/// Per Section 1.4-A, the pack file is NEVER deleted.
class UnsupportedPackSchemaException implements Exception {
  const UnsupportedPackSchemaException({
    required this.packId,
    required this.packSchemaVersion,
    required this.maxSupportedSchemaVersion,
  });

  final String packId;
  final int packSchemaVersion;
  final int maxSupportedSchemaVersion;

  @override
  String toString() =>
      'UnsupportedPackSchemaException($packId: schema $packSchemaVersion > '
      'supported $maxSupportedSchemaVersion)';
}

/// Row representation of `installed_packs` in `user.db`.
@immutable
class InstalledPack {
  const InstalledPack({
    required this.packId,
    required this.type,
    required this.lang,
    required this.title,
    required this.version,
    required this.schemaVersion,
    required this.filePath,
    required this.sizeBytes,
    required this.sha256,
    required this.license,
    required this.source,
    required this.installedAt,
    required this.updatedAt,
    this.author,
    this.textSha256,
    this.isEnabled = true,
    this.sortOrder = 0,
  });

  final String packId;
  final PackType type;
  final String lang;
  final String title;
  final String? author;
  final String version;
  final int schemaVersion;
  final String filePath;
  final int sizeBytes;
  final String sha256;
  final String? textSha256;
  final String license;
  final String source;
  final bool isEnabled;
  final int sortOrder;
  final int installedAt;
  final int updatedAt;
}

/// Metadata read from a pack's `meta(key, value)` table.
@immutable
class PackMeta {
  const PackMeta({
    required this.packId,
    required this.type,
    required this.lang,
    required this.title,
    required this.version,
    required this.schemaVersion,
    required this.license,
    required this.source,
    this.author,
    this.textSha256,
    this.bismillahText,
  });

  final String packId;
  final PackType type;
  final String lang;
  final String title;
  final String? author;
  final String version;
  final int schemaVersion;
  final String license;
  final String source;
  final String? textSha256;
  final String? bismillahText;
}

/// Sura metadata read dynamically from a `quran` pack (never hardcoded).
@immutable
class SuraInfo {
  const SuraInfo({
    required this.sura,
    required this.nameAr,
    required this.nameTr,
    required this.nameEn,
    required this.nameTranslit,
    required this.ayahCount,
    required this.revelationPlace,
    required this.revelationOrder,
    required this.bismillahPre,
    this.themes,
    this.asbabNuzul,
    this.summary,
  });

  final int sura;
  final String nameAr;
  final String nameTr;
  final String nameEn;
  final String nameTranslit;
  final int ayahCount;
  final String revelationPlace;
  final int revelationOrder;
  final bool bismillahPre;
  final String? themes;
  final String? asbabNuzul;
  final String? summary;

  String localizedName(String languageCode) {
    if (languageCode == 'ar') return nameAr;
    if (languageCode == 'en') return nameEn;
    return nameTr;
  }
}

@immutable
class AyahRecord {
  const AyahRecord({
    required this.sura,
    required this.ayah,
    required this.textUthmani,
    required this.textSimple,
    required this.textNorm,
    required this.page,
    required this.juz,
    required this.hizbQuarter,
    this.sajda,
    this.textMadani,
    this.textIndopak,
  });

  final int sura;
  final int ayah;
  final String textUthmani;
  final String textSimple;
  final String textNorm;
  final int page;
  final int juz;
  final int hizbQuarter;
  final String? sajda;
  final String? textMadani;
  final String? textIndopak;

  /// Returns raw script text for [script] if available in the pack, falling back
  /// to [textUthmani]. Never mutates underlying stored text.
  String rawTextForScript(ArabicScriptOption script) {
    return switch (script) {
      ArabicScriptOption.uthmani => textUthmani,
      ArabicScriptOption.simple =>
        textSimple.isNotEmpty ? textSimple : textUthmani,
      ArabicScriptOption.madani =>
        (textMadani != null && textMadani!.isNotEmpty)
            ? textMadani!
            : textUthmani,
      ArabicScriptOption.indopak =>
        (textIndopak != null && textIndopak!.isNotEmpty)
            ? textIndopak!
            : textUthmani,
    };
  }
}

@immutable
class PageSummary {
  const PageSummary({
    required this.page,
    required this.firstSura,
    required this.firstAyah,
    required this.juz,
  });

  final int page;
  final int firstSura;
  final int firstAyah;
  final int juz;
}

@immutable
class JuzStart {
  const JuzStart({
    required this.juz,
    required this.sura,
    required this.ayah,
    required this.page,
  });

  final int juz;
  final int sura;
  final int ayah;
  final int page;
}

@immutable
class HizbStart {
  const HizbStart({
    required this.hizbQuarter,
    required this.sura,
    required this.ayah,
    required this.page,
    required this.juz,
  });

  final int hizbQuarter;
  final int sura;
  final int ayah;
  final int page;
  final int juz;

  /// 1-based hizb number derived from quarter index.
  int get hizbNumber => ((hizbQuarter - 1) ~/ 4) + 1;

  /// 0..3 quarter offset within the hizb.
  int get quarterIndex => (hizbQuarter - 1) % 4;
}

@immutable
class DailyPickRecord {
  const DailyPickRecord({
    required this.sura,
    required this.ayah,
    this.dayOfYear,
    this.note,
  });

  final int sura;
  final int ayah;
  final int? dayOfYear;
  final String? note;
}

@immutable
class TranslationVerse {
  const TranslationVerse({
    required this.sura,
    required this.ayah,
    required this.text,
    required this.textNorm,
  });

  final int sura;
  final int ayah;
  final String text;
  final String textNorm;
}

@immutable
class FootnoteRecord {
  const FootnoteRecord({
    required this.id,
    required this.sura,
    required this.ayah,
    required this.text,
  });

  final String id;
  final int sura;
  final int ayah;
  final String text;
}

@immutable
class TafsirBlock {
  const TafsirBlock({
    required this.id,
    required this.sura,
    required this.startAyah,
    required this.endAyah,
    required this.text,
    required this.textNorm,
  });

  final int id;
  final int sura;
  final int startAyah;
  final int endAyah;
  final String text;
  final String textNorm;
}

@immutable
class TopicRecord {
  const TopicRecord({
    required this.id,
    required this.title,
    required this.titleNorm,
    this.parentId,
    this.description,
  });

  final String id;
  final String? parentId;
  final String title;
  final String titleNorm;
  final String? description;
}

@immutable
class TopicAyahRange {
  const TopicAyahRange({
    required this.topicId,
    required this.sura,
    required this.startAyah,
    required this.endAyah,
  });

  final String topicId;
  final int sura;
  final int startAyah;
  final int endAyah;

  String get referenceLabel =>
      startAyah == endAyah ? '$sura:$startAyah' : '$sura:$startAyah-$endAyah';
}

@immutable
class WordRecord {
  const WordRecord({
    required this.sura,
    required this.ayah,
    required this.position,
    required this.textAr,
    required this.textNorm,
    required this.gloss,
    required this.glossNorm,
    this.transliteration,
    this.lemma,
    this.root,
    this.pos,
    this.contextMeaning,
    this.verbForm,
    this.pronounNote,
    this.morphology,
    this.irab,
  });

  final int sura;
  final int ayah;
  final int position;
  final String textAr;
  final String textNorm;
  final String? transliteration;
  final String? lemma;
  final String? root;
  final String? pos;
  final String gloss;
  final String glossNorm;
  final String? contextMeaning;
  final String? verbForm;
  final String? pronounNote;
  final String? morphology;
  final String? irab;

  String get referenceLabel => '$sura:$ayah';
}

@immutable
class TajweedSpan {
  const TajweedSpan({
    required this.sura,
    required this.ayah,
    required this.startOffset,
    required this.endOffset,
    required this.rule,
  });

  final int sura;
  final int ayah;
  final int startOffset;
  final int endOffset;
  final String rule;
}
