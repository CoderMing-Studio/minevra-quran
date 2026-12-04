import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/user_db/reading_repository.dart';
import '../../../shared/widgets/widgets.dart';
import '../reader_state.dart';

/// Bottom sheet for managing multiple concurrent hatim / reading tracks
/// and adjusting the daily ayah reading goal.
class ReadingTracksSheet extends ConsumerStatefulWidget {
  const ReadingTracksSheet({super.key});

  @override
  ConsumerState<ReadingTracksSheet> createState() => _ReadingTracksSheetState();
}

class _ReadingTracksSheetState extends ConsumerState<ReadingTracksSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _targetDaysController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _targetDaysController.dispose();
    super.dispose();
  }

  void _addTrack() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final days = int.tryParse(_targetDaysController.text.trim());
    ref.read(readerProvider.notifier).createReadingTrack(
          title: title,
          targetDays: days,
        );
    _titleController.clear();
    _targetDaysController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final state = ref.watch(readerProvider);
    final controller = ref.read(readerProvider.notifier);

    const presetGoals = <int>[10, 20, 50, 100];

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.readerDailyGoalTitle,
              style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              '${state.dailyGoal.ayahsReadToday} / ${state.dailyGoal.dailyTargetAyahs} ${l10n.readerAyahUnit}',
              style: typography.uiLabel,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final goal in presetGoals)
                  FilterCountChip(
                    label: '$goal ${l10n.readerAyahUnit}',
                    selected: state.dailyGoal.dailyTargetAyahs == goal,
                    onTap: () => controller.setDailyTargetAyahs(goal),
                  ),
              ],
            ),
            const Divider(height: 24),
            Text(
              l10n.readerTracksTitle,
              style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            for (final ReadingTrack track in state.tracks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  useAltSurface: track.isActive,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  onTap: () {
                    controller.switchTrack(track.id);
                    Navigator.of(context).pop();
                  },
                  child: Row(
                    children: <Widget>[
                      Icon(
                        track.isActive
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color:
                            track.isActive ? colors.accent : colors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              track.title,
                              style: typography.uiBody.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${track.currentSura}:${track.currentAyah} · '
                              '${track.completedCount}/${state.totalAyahCount}',
                              style: typography.uiLabel,
                            ),
                          ],
                        ),
                      ),
                      if (state.tracks.length > 1)
                        IconButton(
                          tooltip: l10n.libraryDelete,
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: colors.textMuted,
                          ),
                          onPressed: () => controller.deleteTrack(track.id),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l10n.readerNewTrackHint,
                      hintStyle: typography.uiLabel,
                      filled: true,
                      fillColor: colors.surfaceAlt,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.pillRadius,
                        ),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.pillRadius,
                        ),
                        borderSide: BorderSide(color: colors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _targetDaysController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l10n.readerTargetDaysHint,
                      hintStyle: typography.uiLabel,
                      filled: true,
                      fillColor: colors.surfaceAlt,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.pillRadius,
                        ),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.pillRadius,
                        ),
                        borderSide: BorderSide(color: colors.border),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PrimaryPillButton(
              label: l10n.readerAddTrack,
              icon: Icons.add_rounded,
              expanded: true,
              onPressed: _addTrack,
            ),
          ],
        ),
      ),
    );
  }
}
