/// Immutable application identity and storage path constants.
///
/// [applicationId] must NEVER change after the first signed release;
/// otherwise Android treats updates as a separate app and user data is lost.
abstract final class AppInfo {
  /// Final Android applicationId — MUST NOT change after the first signed release.
  static const String applicationId = 'com.coderming.minevraquran';

  /// Display name shown in launcher and metadata.
  static const String appName = "Kur'an";

  /// Minimum supported Android API level.
  static const int minAndroidSdk = 24;

  /// Canonical file name for user-owned database under Application Support dir.
  static const String userDbFileName = 'user.db';

  /// Canonical directory name for downloaded content packs under Application Support dir.
  static const String packsDirectoryName = 'packs';

  /// Fixed offset added to CI run_number to keep versionCode strictly monotonic.
  static const int versionCodeOffset = 1000;

  /// Default catalog URL hosted in the `minevra-quran-data` repository.
  static const String defaultCatalogUrl =
      'https://raw.githubusercontent.com/CoderMing-Studio/minevra-quran-data/main/catalog.json';
}
