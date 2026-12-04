import 'package:flutter/foundation.dart';

import '../packs/pack_models.dart';

@immutable
class CatalogPack {
  const CatalogPack({
    required this.id,
    required this.type,
    required this.lang,
    required this.title,
    required this.version,
    required this.schemaVersion,
    required this.sizeBytes,
    required this.compressedSize,
    required this.sha256,
    required this.license,
    required this.source,
    required this.url,
    this.author = '',
    this.textSha256,
    this.catalogSourceUrl,
  });

  factory CatalogPack.fromJson(
    Map<String, Object?> json, {
    String? catalogSourceUrl,
  }) {
    return CatalogPack(
      id: (json['id'] as String? ?? '').trim(),
      type: PackType.fromWire((json['type'] as String? ?? '').trim()),
      lang: (json['lang'] as String? ?? '').trim(),
      title: (json['title'] as String? ?? '').trim(),
      author: (json['author'] as String? ?? '').trim(),
      version: (json['version'] as String? ?? '').trim(),
      schemaVersion: (json['schema_version'] as num?)?.toInt() ?? 1,
      sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
      compressedSize: (json['compressed_size'] as num?)?.toInt() ?? 0,
      sha256: (json['sha256'] as String? ?? '').trim(),
      textSha256: (json['text_sha256'] as String?)?.trim(),
      license: (json['license'] as String? ?? '').trim(),
      source: (json['source'] as String? ?? '').trim(),
      url: (json['url'] as String? ?? '').trim(),
      catalogSourceUrl: catalogSourceUrl,
    );
  }

  final String id;
  final PackType type;
  final String lang;
  final String title;
  final String author;
  final String version;
  final int schemaVersion;
  final int sizeBytes;
  final int compressedSize;
  final String sha256;
  final String? textSha256;
  final String license;
  final String source;
  final String url;
  final String? catalogSourceUrl;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'type': type.wireValue,
      'lang': lang,
      'title': title,
      'author': author,
      'version': version,
      'schema_version': schemaVersion,
      'size_bytes': sizeBytes,
      'compressed_size': compressedSize,
      'sha256': sha256,
      if (textSha256 != null) 'text_sha256': textSha256,
      'license': license,
      'source': source,
      'url': url,
    };
  }
}

@immutable
class CatalogResult {
  const CatalogResult({
    required this.packs,
    required this.fromCache,
    this.updatedAt,
    this.errorMessage,
  });

  final List<CatalogPack> packs;
  final bool fromCache;
  final String? updatedAt;
  final String? errorMessage;
}
