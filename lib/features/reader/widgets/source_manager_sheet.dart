import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/packs/pack_models.dart';
import '../../../shared/widgets/widgets.dart';
import '../reader_state.dart';

enum _SourceTab {
  translations,
  tafsirs,
}

/// Drag-and-drop source manager for parallel translations and tafsirs,
/// including default translation selection and pack metadata display.
class SourceManagerSheet extends ConsumerStatefulWidget {
  const SourceManagerSheet({super.key});

  @override
  ConsumerState<SourceManagerSheet> createState() => _SourceManagerSheetState();
}

class _SourceManagerSheetState extends ConsumerState<SourceManagerSheet> {
  _SourceTab _tab = _SourceTab.translations;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = ref.watch(readerProvider);
    final controller = ref.read(readerProvider.notifier);

    final maxHeight = MediaQuery.of(context).size.height * 0.72;

    return SizedBox(
      height: maxHeight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FilterCountChip(
                label: l10n.libraryTypeTranslation,
                count: state.installedTranslations.length,
                selected: _tab == _SourceTab.translations,
                onTap: () => setState(() => _tab = _SourceTab.translations),
              ),
              const SizedBox(width: 8),
              FilterCountChip(
                label: l10n.libraryTypeTafsir,
                count: state.installedTafsirs.length,
                selected: _tab == _SourceTab.tafsirs,
                onTap: () => setState(() => _tab = _SourceTab.tafsirs),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.sourcesDragHint,
            style: typography.uiLabel.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _tab == _SourceTab.translations
                ? _buildTranslationList(context, state, controller)
                : _buildTafsirList(context, state, controller),
          ),
        ],
      ),
    );
  }

  Widget _buildTranslationList(
    BuildContext context,
    ReaderState state,
    ReaderController controller,
  ) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    if (state.installedTranslations.isEmpty) {
      return EmptyStateView(
        title: l10n.sourcesEmptyTranslations,
        icon: Icons.translate_rounded,
      );
    }

    return ReorderableListView.builder(
      itemCount: state.installedTranslations.length,
      onReorder: controller.reorderTranslations,
      itemBuilder: (BuildContext context, int index) {
        final pack = state.installedTranslations[index];
        final isSelected = state.selectedTranslationIds.contains(pack.packId);
        final isDefault = state.defaultTranslationId == pack.packId;

        return _SourceTile(
          key: ValueKey<String>('tr_${pack.packId}'),
          pack: pack,
          index: index,
          isSelected: isSelected,
          isDefault: isDefault,
          showDefaultAction: true,
          colors: colors,
          typography: typography,
          onToggle: () => controller.toggleTranslationPack(pack.packId),
          onSetDefault: () => controller.setDefaultTranslation(pack.packId),
        );
      },
    );
  }

  Widget _buildTafsirList(
    BuildContext context,
    ReaderState state,
    ReaderController controller,
  ) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    if (state.installedTafsirs.isEmpty) {
      return EmptyStateView(
        title: l10n.sourcesEmptyTafsirs,
        icon: Icons.auto_stories_outlined,
      );
    }

    return ReorderableListView.builder(
      itemCount: state.installedTafsirs.length,
      onReorder: controller.reorderTafsirs,
      itemBuilder: (BuildContext context, int index) {
        final pack = state.installedTafsirs[index];
        final isSelected = state.selectedTafsirIds.contains(pack.packId);

        return _SourceTile(
          key: ValueKey<String>('tf_${pack.packId}'),
          pack: pack,
          index: index,
          isSelected: isSelected,
          isDefault: false,
          showDefaultAction: false,
          colors: colors,
          typography: typography,
          onToggle: () => controller.toggleTafsirPack(pack.packId),
        );
      },
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    super.key,
    required this.pack,
    required this.index,
    required this.isSelected,
    required this.isDefault,
    required this.showDefaultAction,
    required this.colors,
    required this.typography,
    required this.onToggle,
    this.onSetDefault,
  });

  final InstalledPack pack;
  final int index;
  final bool isSelected;
  final bool isDefault;
  final bool showDefaultAction;
  final AppColors colors;
  final AppTypography typography;
  final VoidCallback onToggle;
  final VoidCallback? onSetDefault;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subtitleParts = <String>[
      if (pack.author != null && pack.author!.isNotEmpty) pack.author!,
      'v${pack.version}',
      pack.lang.toUpperCase(),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected ? colors.surfaceAlt : colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius - 4),
        border: Border.all(
          color: isSelected ? colors.accent : colors.border,
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        leading: ReorderableDragStartListener(
          index: index,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(Icons.drag_handle_rounded, color: colors.textMuted),
          ),
        ),
        title: Text(
          pack.title,
          style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitleParts.join(' · '),
          style: typography.uiLabel,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (showDefaultAction)
              IconButton(
                tooltip: l10n.sourcesDefaultTranslation,
                icon: Icon(
                  isDefault ? Icons.star_rounded : Icons.star_border_rounded,
                  color: isDefault ? colors.accent : colors.textMuted,
                ),
                onPressed: onSetDefault,
              ),
            Checkbox(
              value: isSelected,
              activeColor: colors.accent,
              onChanged: (_) => onToggle(),
            ),
          ],
        ),
        onTap: onToggle,
      ),
    );
  }
}
