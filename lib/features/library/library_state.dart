import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalog/catalog_client.dart';
import '../../data/catalog/catalog_models.dart';
import '../../data/download/pack_download_manager.dart';
import '../../data/packs/pack_models.dart';
import '../../data/packs/pack_registry.dart';
import '../../data/user_db/user_database.dart';
import '../settings/app_settings_state.dart';

/// Overridden in `main.dart` with the opened `user.db`.
final Provider<UserDatabase?> userDatabaseProvider =
    Provider<UserDatabase?>((Ref ref) => null);

/// Overridden in `main.dart` with the platform packs root directory.
final Provider<String?> packsRootDirProvider =
    Provider<String?>((Ref ref) => null);

final Provider<Dio> dioProvider = Provider<Dio>(
  (Ref ref) => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  ),
);

final Provider<PackRegistry?> packRegistryProvider =
    Provider<PackRegistry?>((Ref ref) {
  final userDb = ref.watch(userDatabaseProvider);
  if (userDb == null) return null;
  final registry = PackRegistry(userDb.db);
  ref.onDispose(registry.dispose);
  return registry;
});

final Provider<CatalogClient?> catalogClientProvider =
    Provider<CatalogClient?>((Ref ref) {
  final settingsRepo = ref.watch(userSettingsRepositoryProvider);
  if (settingsRepo == null) return null;
  return CatalogClient(
    dio: ref.watch(dioProvider),
    settingsRepository: settingsRepo,
  );
});

enum LibraryFilter {
  all,
  installed,
  quran,
  translation,
  tafsir,
}

@immutable
class LibraryState {
  const LibraryState({
    this.catalogPacks = const <CatalogPack>[],
    this.installedPacks = const <String, InstalledPack>{},
    this.downloads = const <String, PackDownloadTaskState>{},
    this.customCatalogUrls = const <String>[],
    this.isLoadingCatalog = false,
    this.isFromCache = true,
    this.searchQuery = '',
    this.filter = LibraryFilter.all,
    this.selectedLang,
    this.errorMessage,
  });

  final List<CatalogPack> catalogPacks;
  final Map<String, InstalledPack> installedPacks;
  final Map<String, PackDownloadTaskState> downloads;
  final List<String> customCatalogUrls;
  final bool isLoadingCatalog;
  final bool isFromCache;
  final String searchQuery;
  final LibraryFilter filter;
  final String? selectedLang;
  final String? errorMessage;

  int get totalInstalledBytes {
    var sum = 0;
    for (final pack in installedPacks.values) {
      sum += pack.sizeBytes;
    }
    return sum;
  }

  LibraryState copyWith({
    List<CatalogPack>? catalogPacks,
    Map<String, InstalledPack>? installedPacks,
    Map<String, PackDownloadTaskState>? downloads,
    List<String>? customCatalogUrls,
    bool? isLoadingCatalog,
    bool? isFromCache,
    String? searchQuery,
    LibraryFilter? filter,
    String? selectedLang,
    bool clearSelectedLang = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LibraryState(
      catalogPacks: catalogPacks ?? this.catalogPacks,
      installedPacks: installedPacks ?? this.installedPacks,
      downloads: downloads ?? this.downloads,
      customCatalogUrls: customCatalogUrls ?? this.customCatalogUrls,
      isLoadingCatalog: isLoadingCatalog ?? this.isLoadingCatalog,
      isFromCache: isFromCache ?? this.isFromCache,
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
      selectedLang:
          clearSelectedLang ? null : (selectedLang ?? this.selectedLang),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class LibraryController extends Notifier<LibraryState> {
  PackDownloadManager? _downloadManager;

  @override
  LibraryState build() {
    final registry = ref.watch(packRegistryProvider);
    final catalogClient = ref.watch(catalogClientProvider);
    final packsRoot = ref.watch(packsRootDirProvider);

    if (registry != null && packsRoot != null) {
      _downloadManager = PackDownloadManager(
        dio: ref.watch(dioProvider),
        registry: registry,
        packsRootDir: packsRoot,
        onTaskUpdated: _onDownloadTaskUpdated,
      );
    } else {
      _downloadManager = null;
    }

    final installedMap = <String, InstalledPack>{};
    if (registry != null) {
      for (final p in registry.listAll()) {
        installedMap[p.packId] = p;
      }
    }

    final cached = catalogClient?.loadCached();
    final customUrls = catalogClient?.getCustomCatalogUrls() ?? const <String>[];

    return LibraryState(
      catalogPacks: cached?.packs ?? const <CatalogPack>[],
      installedPacks: installedMap,
      customCatalogUrls: customUrls,
      isFromCache: cached?.fromCache ?? true,
    );
  }

  void _onDownloadTaskUpdated(PackDownloadTaskState taskState) {
    final updated = Map<String, PackDownloadTaskState>.from(state.downloads)
      ..[taskState.packId] = taskState;
    state = state.copyWith(downloads: updated);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setFilter(LibraryFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void setSelectedLang(String? lang) {
    if (lang == null) {
      state = state.copyWith(clearSelectedLang: true);
    } else {
      state = state.copyWith(selectedLang: lang);
    }
  }

  Future<void> refreshCatalog() async {
    final client = ref.read(catalogClientProvider);
    if (client == null) return;

    state = state.copyWith(isLoadingCatalog: true, clearError: true);
    final result = await client.fetchCatalog();
    state = state.copyWith(
      catalogPacks: result.packs,
      isLoadingCatalog: false,
      isFromCache: result.fromCache,
      customCatalogUrls: client.getCustomCatalogUrls(),
      errorMessage: result.errorMessage,
    );
  }

  Future<void> downloadPack(CatalogPack pack) async {
    final manager = _downloadManager;
    if (manager == null) return;

    try {
      await manager.downloadAndInstall(pack);
      _reloadInstalledPacks();
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  void pauseDownload(String packId) {
    _downloadManager?.pause(packId);
  }

  void cancelDownload(CatalogPack pack) {
    _downloadManager?.cancel(pack);
  }

  Future<InstalledPack?> importLocalFile(String filePath) async {
    final manager = _downloadManager;
    if (manager == null) return null;

    try {
      final installed = await manager.importLocalPack(filePath);
      _reloadInstalledPacks();
      state = state.copyWith(clearError: true);
      return installed;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return null;
    }
  }

  void deletePack(String packId) {
    _downloadManager?.deleteInstalledPack(packId);
    _reloadInstalledPacks();
  }

  Future<void> addCustomCatalogUrl(String url) async {
    final client = ref.read(catalogClientProvider);
    if (client == null) return;

    client.addCustomCatalogUrl(url);
    state = state.copyWith(customCatalogUrls: client.getCustomCatalogUrls());
    await refreshCatalog();
  }

  void removeCustomCatalogUrl(String url) {
    final client = ref.read(catalogClientProvider);
    if (client == null) return;

    client.removeCustomCatalogUrl(url);
    state = state.copyWith(customCatalogUrls: client.getCustomCatalogUrls());
  }

  void _reloadInstalledPacks() {
    final registry = ref.read(packRegistryProvider);
    if (registry == null) return;
    final map = <String, InstalledPack>{};
    for (final p in registry.listAll()) {
      map[p.packId] = p;
    }
    state = state.copyWith(installedPacks: map);
  }
}

final NotifierProvider<LibraryController, LibraryState> libraryProvider =
    NotifierProvider<LibraryController, LibraryState>(LibraryController.new);
