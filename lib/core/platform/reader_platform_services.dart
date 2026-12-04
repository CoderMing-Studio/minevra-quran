import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Platform abstraction for keeping the screen awake while reading.
abstract class KeepScreenOnService {
  Future<void> setEnabled(bool enabled);
}

class WakelockKeepScreenOnService implements KeepScreenOnService {
  const WakelockKeepScreenOnService();

  @override
  Future<void> setEnabled(bool enabled) async {
    try {
      await WakelockPlus.toggle(enable: enabled);
    } on MissingPluginException {
      // Safe no-op in headless widget tests or unsupported platforms.
    } on PlatformException {
      // Ignore transient platform channel errors.
    }
  }
}

/// Platform abstraction for sharing ayah text, quote card images, or exported files.
abstract class AyahShareService {
  Future<void> shareText(String text, {String? subject});

  Future<void> shareFile(
    String filePath, {
    String? text,
    String? subject,
  });
}

class SharePlusAyahShareService implements AyahShareService {
  const SharePlusAyahShareService();

  @override
  Future<void> shareText(String text, {String? subject}) async {
    try {
      await Share.share(text, subject: subject);
    } on MissingPluginException {
      // Safe no-op in headless widget tests.
    } on PlatformException {
      // Ignore transient platform channel errors.
    }
  }

  @override
  Future<void> shareFile(
    String filePath, {
    String? text,
    String? subject,
  }) async {
    try {
      await Share.shareXFiles(
        <XFile>[XFile(filePath)],
        text: text,
        subject: subject,
      );
    } on MissingPluginException {
      // Safe no-op in headless widget tests.
    } on PlatformException {
      // Ignore transient platform channel errors.
    }
  }
}

final Provider<KeepScreenOnService> keepScreenOnServiceProvider =
    Provider<KeepScreenOnService>(
  (Ref ref) => const WakelockKeepScreenOnService(),
);

final Provider<AyahShareService> ayahShareServiceProvider =
    Provider<AyahShareService>(
  (Ref ref) => const SharePlusAyahShareService(),
);
