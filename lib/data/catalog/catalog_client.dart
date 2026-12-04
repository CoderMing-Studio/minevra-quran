import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/app_info.dart';
import '../../core/utils/semver.dart';
import '../user_db/user_settings_repository.dart';
import 'catalog_models.dart';

/// Fetches pack catalogs from default + custom URLs and caches them in `user.db`.
///
/// Network requests happen ONLY when [fetchCatalog] is explicitly invoked by
/// user action (or during onboarding). Offline calls fall back to the last
/// cached catalog cleanly.
class CatalogClient {
  CatalogClient({
    required Dio dio,
    required UserSettingsRepository settingsRepository,
    this.defaultCatalogUrl = AppInfo.defaultCatalogUrl,
  })  : _dio = dio,
        _settings = settingsRepository;

  final Dio _dio;
  final UserSettingsRepository _settings;
  final String defaultCatalogUrl;

  static const String _cacheKey = 'catalog.cached_json';
  static const String _customUrlsKey = 'catalog.custom_urls';

  List<String> getCustomCatalogUrls() {
    final raw = _settings.getRaw(_customUrlsKey);
    if (raw == null || raw.isEmpty) return const <String>[];
    try {
      final decoded = jsonDecode(raw) as List<Object?>;
      return decoded
          .whereType<String>()
          .map((String s) => s.trim())
          .where((String s) => s.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }

  void addCustomCatalogUrl(String url) {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !(uri.scheme == 'https' || uri.scheme == 'http') ||
        uri.host.isEmpty) {
      throw const FormatException('Catalog URL must be a valid http(s) URL.');
    }

    final current = List<String>.from(getCustomCatalogUrls());
    if (!current.contains(trimmed) && trimmed != defaultCatalogUrl) {
      current.add(trimmed);
      _settings.setRaw(_customUrlsKey, jsonEncode(current));
    }
  }

  void removeCustomCatalogUrl(String url) {
    final current = List<String>.from(getCustomCatalogUrls())..remove(url);
    _settings.setRaw(_customUrlsKey, jsonEncode(current));
  }

  /// Reads the last successfully fetched catalog from `user.db` without network.
  CatalogResult loadCached() {
    final raw = _settings.getRaw(_cacheKey);
    if (raw == null || raw.isEmpty) {
      return const CatalogResult(packs: <CatalogPack>[], fromCache: true);
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, Object?>;
      final packs = _parsePacksList(decoded['packs'], catalogSourceUrl: null);
      return CatalogResult(
        packs: packs,
        fromCache: true,
        updatedAt: decoded['updated_at'] as String?,
      );
    } catch (_) {
      return const CatalogResult(packs: <CatalogPack>[], fromCache: true);
    }
  }

  /// Fetches default + custom catalogs over the network and updates the cache.
  /// Falls back to [loadCached] when offline or on network failure.
  Future<CatalogResult> fetchCatalog() async {
    final urls = <String>[defaultCatalogUrl, ...getCustomCatalogUrls()];
    final mergedById = <String, CatalogPack>{};
    String? latestUpdatedAt;
    var anySucceeded = false;
    String? lastError;

    for (final url in urls) {
      try {
        final response = await _dio.get<Object?>(
          url,
          options: Options(responseType: ResponseType.plain),
        );
        final body = response.data?.toString() ?? '';
        final decoded = jsonDecode(body) as Map<String, Object?>;
        final packs = _parsePacksList(decoded['packs'], catalogSourceUrl: url);

        anySucceeded = true;
        final updatedAt = decoded['updated_at'] as String?;
        if (updatedAt != null && updatedAt.isNotEmpty) {
          latestUpdatedAt = updatedAt;
        }

        for (final pack in packs) {
          if (pack.id.isEmpty || pack.url.isEmpty) continue;
          final existing = mergedById[pack.id];
          if (existing == null ||
              SemVer.isNewer(
                installed: existing.version,
                candidate: pack.version,
              )) {
            mergedById[pack.id] = pack;
          }
        }
      } catch (e) {
        lastError = e.toString();
      }
    }

    if (!anySucceeded) {
      final cached = loadCached();
      return CatalogResult(
        packs: cached.packs,
        fromCache: true,
        updatedAt: cached.updatedAt,
        errorMessage: lastError,
      );
    }

    final sortedPacks = mergedById.values.toList()
      ..sort((CatalogPack a, CatalogPack b) {
        final typeCmp = a.type.wireValue.compareTo(b.type.wireValue);
        if (typeCmp != 0) return typeCmp;
        final langCmp = a.lang.compareTo(b.lang);
        if (langCmp != 0) return langCmp;
        return a.title.compareTo(b.title);
      });

    final cachePayload = <String, Object?>{
      'catalog_version': 1,
      'updated_at': latestUpdatedAt ?? DateTime.now().toUtc().toIso8601String(),
      'packs': sortedPacks.map((CatalogPack p) => p.toJson()).toList(),
    };
    _settings.setRaw(_cacheKey, jsonEncode(cachePayload));

    return CatalogResult(
      packs: sortedPacks,
      fromCache: false,
      updatedAt: cachePayload['updated_at'] as String?,
      errorMessage: lastError,
    );
  }

  List<CatalogPack> _parsePacksList(
    Object? rawPacks, {
    required String? catalogSourceUrl,
  }) {
    if (rawPacks is! List<Object?>) return const <CatalogPack>[];
    final result = <CatalogPack>[];
    for (final item in rawPacks) {
      if (item is Map<String, Object?>) {
        result.add(
          CatalogPack.fromJson(item, catalogSourceUrl: catalogSourceUrl),
        );
      }
    }
    return result;
  }
}
