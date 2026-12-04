import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../study_state.dart';

/// Multi-tag picker (`#tag`), optional collection assignment, favorite toggle,
/// and named bookmark creator for a specific ayah.
class AyahTagPickerSheet extends ConsumerStatefulWidget {
  const AyahTagPickerSheet({
    super.key,
    required this.sura,
    required this.ayah,
  });

  final int sura;
  final int ayah;

  @override
  ConsumerState<AyahTagPickerSheet> createState() => _AyahTagPickerSheetState();
}

class _AyahTagPickerSheetState extends ConsumerState<AyahTagPickerSheet> {
  final TextEditingController _newTagController = TextEditingController();
  final TextEditingController _bookmarkTitleController =
      TextEditingController();

  @override
  void dispose() {
    _newTagController.dispose();
    _bookmarkTitleController.dispose();
    super.dispose();
  }

  void _addTagAndAttach() {
    final raw = _newTagController.text.trim();
    if (raw.isEmpty) return;
    final ctrl = ref.read(studyProvider.notifier);
    final created = ctrl.createTag(raw);
    if (created != null) {
      ctrl.toggleTagForAyah(
        sura: widget.sura,
        ayah: widget.ayah,
        tagId: created.id,
      );
    }
    _newTagController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = ref.watch(studyProvider);
    final ctrl = ref.read(studyProvider.notifier);
    final attachedTagIds = ctrl.getTagIdsForAyah(widget.sura, widget.ayah);
    final isFav = state.isFavorite(widget.sura, widget.ayah);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _newTagController,
                    onSubmitted: (_) => _addTagAndAttach(),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l10n.studyNewTagHint,
                      hintStyle: typography.uiLabel,
                      filled: true,
                      fillColor: colors.surfaceAlt,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                        borderSide: BorderSide(color: colors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PrimaryPillButton(
                  label: l10n.studyAddTag,
                  onPressed: _addTagAndAttach,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (state.tags.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final tag in state.tags)
                    FilterCountChip(
                      label: '#${tag.name}',
                      selected: attachedTagIds.contains(tag.id),
                      onTap: () => ctrl.toggleTagForAyah(
                        sura: widget.sura,
                        ayah: widget.ayah,
                        tagId: tag.id,
                      ),
                    ),
                ],
              ),
            const Divider(height: 24),
            Row(
              children: <Widget>[
                FilterCountChip(
                  label: isFav
                      ? l10n.studyFavorited
                      : l10n.studyAddFavorite,
                  selected: isFav,
                  onTap: () => ctrl.toggleFavorite(widget.sura, widget.ayah),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _bookmarkTitleController,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l10n.studyNamedBookmarkHint,
                      hintStyle: typography.uiLabel,
                      filled: true,
                      fillColor: colors.surfaceAlt,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                        borderSide: BorderSide(color: colors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PrimaryPillButton(
                  label: l10n.actionBookmark,
                  onPressed: () {
                    ctrl.saveNamedBookmark(
                      title: _bookmarkTitleController.text,
                      sura: widget.sura,
                      ayah: widget.ayah,
                    );
                    _bookmarkTitleController.clear();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.readerBookmarkAdded)),
                    );
                  },
                ),
              ],
            ),
            if (state.collections.isNotEmpty) ...<Widget>[
              const Divider(height: 24),
              Text(
                l10n.studyAddToCollection,
                style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final col in state.collections)
                    FilterCountChip(
                      label: col.title,
                      count: col.itemCount,
                      onTap: () {
                        ctrl.addAyahToCollection(
                          collectionId: col.id,
                          sura: widget.sura,
                          startAyah: widget.ayah,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.studyAddedToCollection),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
