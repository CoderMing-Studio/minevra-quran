import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../reader/reader_state.dart';
import '../search_state.dart';

/// Hierarchical topics index backed by an installed `topics` pack.
class TopicsIndexView extends ConsumerStatefulWidget {
  const TopicsIndexView({super.key});

  @override
  ConsumerState<TopicsIndexView> createState() => _TopicsIndexViewState();
}

class _TopicsIndexViewState extends ConsumerState<TopicsIndexView> {
  final TextEditingController _topicSearchController = TextEditingController();

  @override
  void dispose() {
    _topicSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = ref.watch(searchProvider);
    final controller = ref.read(searchProvider.notifier);

    if (!state.hasTopicsPack) {
      return EmptyStateView(
        title: l10n.topicsNoPackTitle,
        message: l10n.topicsNoPackMessage,
        icon: Icons.account_tree_outlined,
        actionLabel: l10n.readerGoToLibrary,
        onAction: () => context.go('/library'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _topicSearchController,
            onChanged: controller.searchTopics,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 18,
                color: colors.textMuted,
              ),
              hintText: l10n.topicsSearchHint,
              hintStyle: typography.uiLabel,
              filled: true,
              fillColor: colors.surface,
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
        if (state.topicBreadcrumb.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: <Widget>[
                FilterCountChip(
                  label: l10n.topicsRootLabel,
                  onTap: () => controller.navigateTopicBreadcrumb(-1),
                ),
                for (var i = 0; i < state.topicBreadcrumb.length; i++) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: colors.textMuted,
                    ),
                  ),
                  FilterCountChip(
                    label: state.topicBreadcrumb[i].title,
                    selected: i == state.topicBreadcrumb.length - 1,
                    onTap: () => controller.navigateTopicBreadcrumb(i),
                  ),
                ],
              ],
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: <Widget>[
              if (state.currentTopics.isNotEmpty)
                for (final topic in state.currentTopics)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      onTap: () => controller.openTopic(topic),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.folder_outlined,
                            size: 20,
                            color: colors.accent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  topic.title,
                                  style: typography.uiBody.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (topic.description != null &&
                                    topic.description!.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 2),
                                  Text(
                                    topic.description!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: typography.uiLabel,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: colors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
              if (state.selectedTopicAyahs.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  l10n.topicsRelatedAyahs,
                  style: typography.uiBody.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final range in state.selectedTopicAyahs)
                      FilterCountChip(
                        label: range.referenceLabel,
                        onTap: () {
                          ref
                              .read(readerProvider.notifier)
                              .goToAyah(range.sura, range.startAyah);
                          context.go('/quran');
                        },
                      ),
                  ],
                ),
              ],
              if (state.currentTopics.isEmpty &&
                  state.selectedTopicAyahs.isEmpty)
                EmptyStateView(
                  title: l10n.searchNoResults,
                  icon: Icons.search_off_rounded,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
