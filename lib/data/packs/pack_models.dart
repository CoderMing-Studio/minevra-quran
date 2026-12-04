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
