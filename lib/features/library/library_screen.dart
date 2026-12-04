import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/semver.dart';
import '../../data/catalog/catalog_models.dart';
import '../../data/download/pack_download_manager.dart';
import '../../data/packs/pack_models.dart';
import '../../shared/widgets/widgets.dart';
import 'library_state.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = ref.watch(libraryProvider);
    final controller = ref.read(libraryProvider.notifier);

    final mergedItems = _buildMergedEntries(state);
    final languages = mergedItems
        .map((_LibraryEntry e) => e.lang)
        .where((String l) => l.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final countAll = mergedItems.length;
    final countInstalled =
        mergedItems.where((_LibraryEntry e) => e.installed != null).length;
    final countQuran =
        mergedItems.where((_LibraryEntry e) => e.type == PackType.quran).length;
    final countTranslation = mergedItems
        .where((_LibraryEntry e) => e.type == PackType.translation)
        .length;
    final countTafsir = mergedItems
        .where((_LibraryEntry e) => e.type == PackType.tafsir)
        .length;

    final filtered = _applyFilters(mergedItems, state);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navLibrary),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.libraryStorage,
            icon: const Icon(Icons.storage_outlined),
            onPressed: () => _openStorageSheet(context),
          ),
          IconButton(
            tooltip: l10n.libraryAddSource,
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => _openAddSourceSheet(context),
          ),
          IconButton(
            tooltip: l10n.libraryRefresh,
            icon: state.isLoadingCatalog
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.accent,
                    ),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: state.isLoadingCatalog
                ? null
                : () => unawaited(controller.refreshCatalog()),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: controller.setSearchQuery,
              style: typography.uiBody,
              decoration: InputDecoration(
                hintText: l10n.librarySearchHint,
                hintStyle: typography.uiBody.copyWith(color: colors.textMuted),
                prefixIcon: Icon(Icons.search_rounded, color: colors.textMuted),
                suffixIcon: state.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded, color: colors.textMuted),
                        onPressed: () {
                          _searchController.clear();
                          controller.setSearchQuery('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: colors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                  borderSide: BorderSide(color: colors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                  borderSide: BorderSide(color: colors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                  borderSide: BorderSide(color: colors.accent),
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: <Widget>[
                FilterCountChip(
                  label: l10n.libraryFilterAll,
                  count: countAll,
                  selected: state.filter == LibraryFilter.all,
                  onTap: () => controller.setFilter(LibraryFilter.all),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.libraryFilterInstalled,
                  count: countInstalled,
                  selected: state.filter == LibraryFilter.installed,
                  onTap: () => controller.setFilter(LibraryFilter.installed),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.libraryTypeQuran,
                  count: countQuran,
                  selected: state.filter == LibraryFilter.quran,
                  onTap: () => controller.setFilter(LibraryFilter.quran),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.libraryTypeTranslation,
                  count: countTranslation,
                  selected: state.filter == LibraryFilter.translation,
                  onTap: () => controller.setFilter(LibraryFilter.translation),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.libraryTypeTafsir,
                  count: countTafsir,
                  selected: state.filter == LibraryFilter.tafsir,
                  onTap: () => controller.setFilter(LibraryFilter.tafsir),
                ),
              ],
            ),
          ),
          if (languages.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                children: <Widget>[
                  FilterCountChip(
                    label: l10n.libraryFilterAll,
                    selected: state.selectedLang == null,
                    onTap: () => controller.setSelectedLang(null),
                  ),
                  for (final lang in languages) ...<Widget>[
                    const SizedBox(width: 8),
                    FilterCountChip(
                      label: lang.toUpperCase(),
                      selected: state.selectedLang == lang,
                      onTap: () => controller.setSelectedLang(lang),
                    ),
                  ],
                ],
              ),
            ),
          if (state.isFromCache && state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
              child: AppCard(
                useAltSurface: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.cloud_off_rounded,
                        size: 18, color: colors.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.libraryOfflineNotice,
                        style: typography.uiLabel,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: state.isLoadingCatalog && mergedItems.isEmpty
                ? ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: 4,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, __) => const AppSkeleton(height: 108),
                  )
                : filtered.isEmpty
                    ? EmptyStateView(
                        title: mergedItems.isEmpty
                            ? l10n.emptyDefaultTitle
                            : l10n.libraryEmptySearch,
                        icon: Icons.collections_bookmark_outlined,
                        actionLabel: mergedItems.isEmpty
                            ? l10n.libraryRefresh
                            : null,
                        onAction: mergedItems.isEmpty
                            ? () => unawaited(controller.refreshCatalog())
                            : null,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (BuildContext context, int index) {
                          final entry = filtered[index];
                          return _PackCard(
                            entry: entry,
                            taskState: state.downloads[entry.id],
                            onDownload: entry.catalog != null
                                ? () => unawaited(
                                      controller.downloadPack(entry.catalog!),
                                    )
                                : null,
                            onPause: () => controller.pauseDownload(entry.id),
                            onCancel: entry.catalog != null
                                ? () => controller.cancelDownload(entry.catalog!)
                                : null,
                            onDelete: entry.installed != null
                                ? () => controller.deletePack(entry.id)
                                : null,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  List<_LibraryEntry> _buildMergedEntries(LibraryState state) {
    final map = <String, _LibraryEntry>{};
    for (final c in state.catalogPacks) {
      map[c.id] = _LibraryEntry(
        id: c.id,
        type: c.type,
        lang: c.lang,
        title: c.title,
        author: c.author,
        catalog: c,
        installed: state.installedPacks[c.id],
      );
    }
    for (final inst in state.installedPacks.values) {
      if (!map.containsKey(inst.packId)) {
        map[inst.packId] = _LibraryEntry(
          id: inst.packId,
          type: inst.type,
          lang: inst.lang,
          title: inst.title,
          author: inst.author ?? '',
          catalog: null,
          installed: inst,
        );
      }
    }
    return map.values.toList(growable: false);
  }

  List<_LibraryEntry> _applyFilters(
    List<_LibraryEntry> entries,
    LibraryState state,
  ) {
    final q = state.searchQuery.trim().toLowerCase();
    return entries.where((_LibraryEntry e) {
      if (state.filter == LibraryFilter.installed && e.installed == null) {
        return false;
      }
      if (state.filter == LibraryFilter.quran && e.type != PackType.quran) {
        return false;
      }
      if (state.filter == LibraryFilter.translation &&
          e.type != PackType.translation) {
        return false;
      }
      if (state.filter == LibraryFilter.tafsir && e.type != PackType.tafsir) {
        return false;
      }
      if (state.selectedLang != null && e.lang != state.selectedLang) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack =
            '${e.title} ${e.author} ${e.lang} ${e.id}'.toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList(growable: false);
  }

  void _openStorageSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.libraryStorage,
        builder: (BuildContext sheetContext) {
          return Consumer(
            builder: (BuildContext ctx, WidgetRef sheetRef, _) {
              final st = sheetRef.watch(libraryProvider);
              final ctrl = sheetRef.read(libraryProvider.notifier);
              final colors = ctx.colors;
              final typography = ctx.typography;
              final installedList = st.installedPacks.values.toList();

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppCard(
                    useAltSurface: true,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(l10n.libraryStorageTotal, style: typography.uiBody),
                        Text(
                          formatBytes(st.totalInstalledBytes),
                          style: typography.uiBody.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (installedList.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        l10n.libraryStorageEmpty,
                        style: typography.uiLabel,
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 320),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: installedList.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (_, int i) {
                          final p = installedList[i];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(p.title, style: typography.uiBody),
                            subtitle: Text(
                              'v${p.version} · ${formatBytes(p.sizeBytes)}',
                              style: typography.uiLabel,
                            ),
                            trailing: IconButton(
                              tooltip: l10n.libraryDelete,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: colors.accent,
                              ),
                              onPressed: () => ctrl.deletePack(p.packId),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _openAddSourceSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final urlController = TextEditingController();

    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.libraryAddSource,
        builder: (BuildContext sheetContext) {
          return Consumer(
            builder: (BuildContext ctx, WidgetRef sheetRef, _) {
              final st = sheetRef.watch(libraryProvider);
              final ctrl = sheetRef.read(libraryProvider.notifier);
              final colors = ctx.colors;
              final typography = ctx.typography;

              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(ctx).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    PrimaryPillButton(
                      label: l10n.libraryImportFile,
                      icon: Icons.upload_file_outlined,
                      expanded: true,
                      onPressed: () async {
                        final picked = await FilePicker.platform.pickFiles(
                          type: FileType.any,
                        );
                        final path = picked?.files.single.path;
                        if (path == null) return;
                        final imported = await ctrl.importLocalFile(path);
                        if (ctx.mounted && imported != null) {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(l10n.libraryImportSuccess)),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(l10n.libraryCustomCatalog, style: typography.uiLabel),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: urlController,
                            style: typography.uiBody,
                            decoration: InputDecoration(
                              hintText: l10n.libraryCustomCatalogHint,
                              hintStyle: typography.uiLabel,
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PrimaryPillButton(
                          label: l10n.libraryAddUrl,
                          onPressed: () async {
                            final text = urlController.text.trim();
                            if (text.isEmpty) return;
                            try {
                              await ctrl.addCustomCatalogUrl(text);
                              urlController.clear();
                            } catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text(e.toString())),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                    if (st.customCatalogUrls.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      for (final url in st.customCatalogUrls)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            url,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.uiLabel.copyWith(
                              color: colors.text,
                            ),
                          ),
                          trailing: IconButton(
                            icon: Icon(Icons.close_rounded,
                                size: 18, color: colors.textMuted),
                            onPressed: () => ctrl.removeCustomCatalogUrl(url),
                          ),
                        ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ).whenComplete(urlController.dispose),
    );
  }
}

class _LibraryEntry {
  const _LibraryEntry({
    required this.id,
    required this.type,
    required this.lang,
    required this.title,
    required this.author,
    required this.catalog,
    required this.installed,
  });

  final String id;
  final PackType type;
  final String lang;
  final String title;
  final String author;
  final CatalogPack? catalog;
  final InstalledPack? installed;

  bool get hasUpdate =>
      installed != null &&
      catalog != null &&
      SemVer.isNewer(
        installed: installed!.version,
        candidate: catalog!.version,
      );
}

class _PackCard extends StatelessWidget {
  const _PackCard({
    required this.entry,
    required this.taskState,
    required this.onDownload,
    required this.onPause,
    required this.onCancel,
    required this.onDelete,
  });

  final _LibraryEntry entry;
  final PackDownloadTaskState? taskState;
  final VoidCallback? onDownload;
  final VoidCallback onPause;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    final version = entry.installed?.version ?? entry.catalog?.version ?? '';
    final sizeBytes = entry.installed?.sizeBytes ??
        entry.catalog?.compressedSize ??
        entry.catalog?.sizeBytes ??
        0;

    final status = taskState?.status ?? DownloadStatus.idle;
    final isDownloading = status == DownloadStatus.downloading;
    final isPaused = status == DownloadStatus.paused;
    final isProcessing =
        status == DownloadStatus.verifying || status == DownloadStatus.extracting;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(entry.title, style: typography.titleSerif),
                    if (entry.author.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(entry.author, style: typography.uiLabel),
                    ],
                  ],
                ),
              ),
              if (entry.hasUpdate)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                  ),
                  child: Text(
                    l10n.libraryUpdateAvailable,
                    style: typography.uiLabel.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              TagPill(label: entry.type.wireValue),
              TagPill(label: entry.lang.toUpperCase()),
              if (version.isNotEmpty) TagPill(label: 'v$version'),
              if (sizeBytes > 0) TagPill(label: formatBytes(sizeBytes)),
            ],
          ),
          if (isDownloading || isPaused || isProcessing) ...<Widget>[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: isProcessing ? null : taskState?.progress,
              backgroundColor: colors.surfaceAlt,
              color: colors.accent,
              minHeight: 5,
              borderRadius: BorderRadius.circular(AppTheme.pillRadius),
            ),
            const SizedBox(height: 6),
            Text(
              switch (status) {
                DownloadStatus.verifying => l10n.libraryVerifying,
                DownloadStatus.extracting => l10n.libraryExtracting,
                DownloadStatus.paused => l10n.libraryPaused,
                _ =>
                  '${formatBytes(taskState?.receivedBytes ?? 0)} / ${formatBytes(taskState?.totalBytes ?? 0)}',
              },
              style: typography.uiLabel,
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              if (isDownloading) ...<Widget>[
                FilterCountChip(label: l10n.libraryPause, onTap: onPause),
                const SizedBox(width: 8),
                if (onCancel != null)
                  FilterCountChip(label: l10n.libraryCancel, onTap: onCancel),
              ] else if (isPaused) ...<Widget>[
                PrimaryPillButton(
                  label: l10n.libraryResume,
                  icon: Icons.play_arrow_rounded,
                  onPressed: onDownload,
                ),
                const SizedBox(width: 8),
                if (onCancel != null)
                  FilterCountChip(label: l10n.libraryCancel, onTap: onCancel),
              ] else if (!isProcessing) ...<Widget>[
                if (entry.installed == null && onDownload != null)
                  PrimaryPillButton(
                    label: l10n.libraryDownload,
                    icon: Icons.download_rounded,
                    onPressed: onDownload,
                  )
                else if (entry.hasUpdate && onDownload != null)
                  PrimaryPillButton(
                    label: l10n.libraryUpdate,
                    icon: Icons.system_update_alt_rounded,
                    onPressed: onDownload,
                  )
                else if (entry.installed != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.check_circle_rounded,
                          size: 18, color: colors.accent),
                      const SizedBox(width: 6),
                      Text(
                        l10n.libraryInstalled,
                        style: typography.uiLabel.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                const Spacer(),
                if (onDelete != null)
                  IconButton(
                    tooltip: l10n.libraryDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: colors.textMuted,
                    ),
                    onPressed: onDelete,
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
