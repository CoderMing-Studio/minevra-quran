import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/app_info.dart';
import '../../core/utils/semver.dart';

/// Result of an explicit, user-triggered GitHub Releases update check.
@immutable
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.hasUpdate,
    required this.releaseUrl,
    this.apkDownloadUrl,
    this.releaseNotes,
  });

  final String currentVersion;
  final String latestVersion;
  final bool hasUpdate;
  final String releaseUrl;
  final String? apkDownloadUrl;
  final String? releaseNotes;
}

/// Optional, user-initiated GitHub Releases update checker.
///
/// Privacy rule (Section 1.4-C): NEVER runs automatically in the background.
/// Only executes when the user explicitly enables update checks and taps
/// "Check for updates".
class AppUpdateChecker {
  AppUpdateChecker({
    Dio? dio,
    this.apiUrl = AppInfo.githubLatestReleaseApiUrl,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 10),
              ),
            );

  final Dio _dio;
  final String apiUrl;

  Future<AppUpdateInfo> checkLatest({
    String currentVersion = AppInfo.appVersion,
  }) async {
    final response = await _dio.get<Map<String, Object?>>(
      apiUrl,
      options: Options(
        headers: const <String, String>{
          'Accept': 'application/vnd.github+json',
        },
      ),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Empty release response.');
    }

    final tagRaw = (data['tag_name'] as String? ?? '').trim();
    final latestVersion = tagRaw.replaceFirst(RegExp(r'^v'), '');
    if (latestVersion.isEmpty) {
      throw const FormatException('Release tag_name is missing.');
    }

    final htmlUrl =
        (data['html_url'] as String?)?.trim() ?? AppInfo.githubReleasesPageUrl;
    final body = (data['body'] as String?)?.trim();

    String? apkUrl;
    final rawAssets = data['assets'];
    if (rawAssets is List<Object?>) {
      for (final asset in rawAssets) {
        if (asset is! Map<String, Object?>) continue;
        final name = (asset['name'] as String? ?? '').toLowerCase();
        final url = (asset['browser_download_url'] as String?)?.trim();
        if (name.endsWith('.apk') && url != null && url.isNotEmpty) {
          apkUrl = url;
          break;
        }
      }
    }

    final hasUpdate = SemVer.isNewer(
      installed: currentVersion,
      candidate: latestVersion,
    );

    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      hasUpdate: hasUpdate,
      releaseUrl: htmlUrl,
      apkDownloadUrl: apkUrl,
      releaseNotes: (body != null && body.isNotEmpty) ? body : null,
    );
  }
}
