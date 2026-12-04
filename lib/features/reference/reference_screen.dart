import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/packs/pack_models.dart';
import '../../shared/widgets/widgets.dart';
import '../reader/reader_state.dart';
import 'reference_state.dart';
import 'widgets/reference_entry_sheet.dart';

enum _ResourceTab {
  references,
  hadiths,
}

class ReferenceScreen extends ConsumerStatefulWidget {
  const ReferenceScreen({super.key});

  @override
  ConsumerState<ReferenceScreen> createState() => _ReferenceScreenState();
}

class _ReferenceScreenState extends ConsumerState<ReferenceScreen> {
  _ResourceTab? _selectedTab;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _jumpToAyah(int sura, int ayah) {
    ref.read(readerProvider.notifier).goToAyah(sura, ayah);
    context.go('/quran');
  }

  void _openReferenceEntry(ReferenceEntryRecord entry) {
    final packId = entry.packId;
    if (packId == null) return;
    final detail = ref.read(referenceProvider.notifier).loadEntryDetail(
          packId: packId,
          entryId: entry.id,
        );
    if (detail == null) return;
    unawaited(
      showReferenceEntrySheet(
        context: context,
        entry: detail.entry,
        ayahs: detail.ayahs,
        onJumpToAyah: _jumpToAyah,
      ),
    );
  }

  void _openHadith(HadithRecord hadith) {
    final packId = hadith.packId;
    if (packId == null) return;
    final detail = ref.read(referenceProvider.notifier).loadHadithDetail(
          packId: packId,
          hadithId: hadith.id,
        );
    if (detail == null) return;
    unawaited(
      showHadithDetailSheet(
        context: context,
        hadith: detail.hadith,
        ayahs: detail.ayahs,
        onJumpToAyah: _jumpToAyah,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = ref.watch(referenceProvider);
    final ctrl = ref.read(referenceProvider.notifier);

    if (!state.hasAnyResourcePacks) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.referenceScreenTitle)),
        body: EmptyStateView(
          icon: Icons.auto_stories_outlined,
          title: l10n.referenceScreenTitle,
          message: l10n.referenceNoPackMessage,
          actionLabel: l10n.readerGoToLibrary,
          onAction: () => context.go('/library'),
        ),
      );
    }

    final activeTab = _selectedTab ??
        (state.hasReferencePacks
            ? _ResourceTab.references
            : _ResourceTab.hadiths);
    final effectiveTab =
        activeTab == _ResourceTab.references && !state.hasReferencePacks
            ? _ResourceTab.hadiths
            : (activeTab == _ResourceTab.hadiths && !state.hasHadithPacks
                ? _ResourceTab.references
                : activeTab);

    final filteredEntries = state.filteredEntries;
    final filteredHadiths = state.filteredHadiths;
    final categoryCounts = state.categoryCounts;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.referenceScreenTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          if (state.hasReferencePacks && state.hasHadithPacks) ...<Widget>[
            Row(
              children: <Widget>[
                FilterCountChip(
                  label: l10n.referenceTabEntries,
                  count: state.entries.length,
                  selected: effectiveTab == _ResourceTab.references,
                  onTap: () =>
                      setState(() => _selectedTab = _ResourceTab.references),
                ),
                const SizedBox(width: 8),
                FilterCountChip(
                  label: l10n.referenceTabHadiths,
                  count: state.hadiths.length,
                  selected: effectiveTab == _ResourceTab.hadiths,
                  onTap: () =>
                      setState(() => _selectedTab = _ResourceTab.hadiths),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _searchController,
            onChanged: ctrl.setFilterQuery,
            decoration: InputDecoration(
              hintText: l10n.referenceFilterHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: state.filterQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        ctrl.setFilterQuery('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: colors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: colors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: colors.border),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (effectiveTab == _ResourceTab.references) ...<Widget>[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  FilterCountChip(
                    label: l10n.referenceFilterAll,
                    count: state.entries.length,
                    selected: state.selectedCategory == null,
                    onTap: () => ctrl.setCategory(null),
                  ),
                  for (final cat in ReferenceCategory.values)
                    if ((categoryCounts[cat] ?? 0) > 0) ...<Widget>[
                      const SizedBox(width: 8),
                      FilterCountChip(
                        label: localizedReferenceCategoryLabel(l10n, cat),
                        count: categoryCounts[cat],
                        selected: state.selectedCategory == cat,
                        onTap: () => ctrl.setCategory(cat),
                      ),
                    ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (filteredEntries.isEmpty)
              AppCard(
                child: Text(
                  l10n.searchNoResults,
                  style: typography.uiBody.copyWith(color: colors.textMuted),
                ),
              )
            else
              for (final entry in filteredEntries) ...<Widget>[
                AppCard(
                  onTap: () => _openReferenceEntry(entry),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              entry.title,
                              style: typography.titleSerif.copyWith(fontSize: 17),
                            ),
                          ),
                          TagPill(
                            label: localizedReferenceCategoryLabel(
                              l10n,
                              entry.category,
                            ),
                          ),
                        ],
                      ),
                      if (entry.summary != null &&
                          entry.summary!.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          entry.summary!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: typography.uiBody.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ] else ...<Widget>[
            if (state.hadithCollections.length > 1) ...<Widget>[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    FilterCountChip(
                      label: l10n.referenceFilterAll,
                      count: state.hadiths.length,
                      selected: state.selectedCollectionId == null,
                      onTap: () => ctrl.setCollection(null),
                    ),
                    for (final col in state.hadithCollections) ...<Widget>[
                      const SizedBox(width: 8),
                      FilterCountChip(
                        label: col.title,
                        selected: state.selectedCollectionId == col.id,
                        onTap: () => ctrl.setCollection(col.id),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (filteredHadiths.isEmpty)
              AppCard(
                child: Text(
                  l10n.searchNoResults,
                  style: typography.uiBody.copyWith(color: colors.textMuted),
                ),
              )
            else
              for (final hadith in filteredHadiths) ...<Widget>[
                AppCard(
                  onTap: () => _openHadith(hadith),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          if (hadith.collectionTitle != null)
                            TagPill(label: hadith.collectionTitle!),
                          if (hadith.hadithNo != null)
                            TagPill(
                              label:
                                  '${l10n.hadithNumberLabel} ${hadith.hadithNo}',
                            ),
                          if (hadith.grade != null)
                            TagPill(
                              label:
                                  '${l10n.hadithGradeLabel}: ${hadith.grade}',
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        hadith.text,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: typography.translation,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ],
      ),
    );
  }
}
