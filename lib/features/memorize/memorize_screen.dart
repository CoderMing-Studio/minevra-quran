import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../data/packs/pack_models.dart';
import '../../data/user_db/memorization_repository.dart';
import '../../shared/widgets/widgets.dart';
import '../reader/arabic_display_formatter.dart';
import '../reader/reader_state.dart';
import 'memorization_masker.dart';
import 'memorize_state.dart';

enum _MemorizeTab {
  practice,
  queue,
  memorized,
}

class MemorizeScreen extends ConsumerStatefulWidget {
  const MemorizeScreen({
    super.key,
    this.initialSura,
    this.initialAyah,
  });

  final int? initialSura;
  final int? initialAyah;

  @override
  ConsumerState<MemorizeScreen> createState() => _MemorizeScreenState();
}

class _MemorizeScreenState extends ConsumerState<MemorizeScreen> {
  _MemorizeTab _tab = _MemorizeTab.practice;
  bool _appliedInitialTarget = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialSura != null && widget.initialAyah != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _appliedInitialTarget) return;
        _appliedInitialTarget = true;
        ref
            .read(memorizeProvider.notifier)
            .selectAyah(widget.initialSura!, widget.initialAyah!);
      });
    }
  }

  void _openRangeSheet({required bool switchToPractice}) {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(memorizeProvider);
    if (state.suras.isEmpty) return;

    var selectedSura = state.activeSura;
    var startAyah = state.rangeStartAyah;
    var endAyah = state.rangeEndAyah;
    var targetReps = state.targetRepetitions;
    final langCode = Localizations.localeOf(context).languageCode;

    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: l10n.memorizeRangeTitle,
        builder: (BuildContext sheetContext) {
          return StatefulBuilder(
            builder: (BuildContext innerContext, StateSetter setSheetState) {
              final colors = innerContext.colors;
              final typography = innerContext.typography;
              final suraInfo = state.suras.firstWhere(
                (SuraInfo s) => s.sura == selectedSura,
                orElse: () => state.suras.first,
              );
              final maxAyah = math.max(1, suraInfo.ayahCount);
              startAyah = startAyah.clamp(1, maxAyah);
              endAyah = endAyah.clamp(startAyah, maxAyah);

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.memorizeSuraLabel, style: typography.uiLabel),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<int>(
                    value: suraInfo.sura,
                    isExpanded: true,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: colors.border),
                      ),
                    ),
                    items: state.suras
                        .map(
                          (SuraInfo s) => DropdownMenuItem<int>(
                            value: s.sura,
                            child: Text(
                              '${s.sura}. ${s.localizedName(langCode)} (${s.ayahCount})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (int? value) {
                      if (value == null) return;
                      final nextInfo = state.suras.firstWhere(
                        (SuraInfo s) => s.sura == value,
                        orElse: () => state.suras.first,
                      );
                      setSheetState(() {
                        selectedSura = value;
                        startAyah = 1;
                        endAyah = math.min(nextInfo.ayahCount, 3);
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _NumberStepperTile(
                          label: l10n.memorizeStartAyah,
                          value: startAyah,
                          min: 1,
                          max: maxAyah,
                          onChanged: (int v) {
                            setSheetState(() {
                              startAyah = v;
                              if (endAyah < startAyah) endAyah = startAyah;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _NumberStepperTile(
                          label: l10n.memorizeEndAyah,
                          value: endAyah,
                          min: startAyah,
                          max: maxAyah,
                          onChanged: (int v) {
                            setSheetState(() {
                              endAyah = v;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _NumberStepperTile(
                    label: l10n.memorizeTargetRepetitions,
                    value: targetReps,
                    min: 1,
                    max: 50,
                    onChanged: (int v) {
                      setSheetState(() {
                        targetReps = v;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  PrimaryPillButton(
                    label: l10n.memorizeApplyRange,
                    icon: Icons.check_rounded,
                    expanded: true,
                    onPressed: () {
                      final ctrl = ref.read(memorizeProvider.notifier);
                      if (switchToPractice) {
                        ctrl.setRange(
                          sura: selectedSura,
                          startAyah: startAyah,
                          endAyah: endAyah,
                          targetRepetitions: targetReps,
                        );
                        setState(() => _tab = _MemorizeTab.practice);
                      } else {
                        ctrl.addRangeToQueue(
                          sura: selectedSura,
                          startAyah: startAyah,
                          endAyah: endAyah,
                          targetRepetitions: targetReps,
                        );
                      }
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(memorizeProvider);
    final readerState = ref.watch(readerProvider);
    final langCode = Localizations.localeOf(context).languageCode;
    final now = ref.watch(memorizeClockProvider)();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.memorizeTitle),
        actions: <Widget>[
          if (state.hasQuranPack)
            IconButton(
              tooltip: l10n.memorizeRangeAction,
              icon: const Icon(Icons.tune_rounded),
              onPressed: () => _openRangeSheet(switchToPractice: true),
            ),
        ],
      ),
      body: !state.hasQuranPack
          ? AppEmptyState(
              icon: Icons.psychology_alt_outlined,
              title: l10n.memorizeTitle,
              message: l10n.readerNoPackMessage,
              action: PrimaryPillButton(
                label: l10n.readerGoToLibrary,
                icon: Icons.collections_bookmark_outlined,
                onPressed: () => context.go('/library'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: <Widget>[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      FilterCountChip(
                        label: l10n.memorizeTabPractice,
                        count: state.dueEntries.length,
                        selected: _tab == _MemorizeTab.practice,
                        onSelected: () =>
                            setState(() => _tab = _MemorizeTab.practice),
                      ),
                      const SizedBox(width: 8),
                      FilterCountChip(
                        label: l10n.memorizeTabQueue,
                        count: state.queueEntries.length,
                        selected: _tab == _MemorizeTab.queue,
                        onSelected: () =>
                            setState(() => _tab = _MemorizeTab.queue),
                      ),
                      const SizedBox(width: 8),
                      FilterCountChip(
                        label: l10n.memorizeTabMemorized,
                        count: state.memorizedEntries.length,
                        selected: _tab == _MemorizeTab.memorized,
                        onSelected: () =>
                            setState(() => _tab = _MemorizeTab.memorized),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_tab == _MemorizeTab.practice)
                  _PracticeTabView(
                    state: state,
                    readerState: readerState,
                    langCode: langCode,
                    onConfigureRange: () =>
                        _openRangeSheet(switchToPractice: true),
                  )
                else if (_tab == _MemorizeTab.queue)
                  _QueueTabView(
                    state: state,
                    langCode: langCode,
                    now: now,
                    onAddRange: () => _openRangeSheet(switchToPractice: false),
                    onSelectEntry: (MemorizationEntry entry) {
                      ref
                          .read(memorizeProvider.notifier)
                          .selectAyah(entry.sura, entry.ayah);
                      setState(() => _tab = _MemorizeTab.practice);
                    },
                  )
                else
                  _MemorizedTabView(
                    state: state,
                    langCode: langCode,
                    now: now,
                    onSelectEntry: (MemorizationEntry entry) {
                      ref
                          .read(memorizeProvider.notifier)
                          .selectAyah(entry.sura, entry.ayah);
                      setState(() => _tab = _MemorizeTab.practice);
                    },
                  ),
              ],
            ),
    );
  }
}

class _PracticeTabView extends ConsumerWidget {
  const _PracticeTabView({
    required this.state,
    required this.readerState,
    required this.langCode,
    required this.onConfigureRange,
  });

  final MemorizeState state;
  final ReaderState readerState;
  final String langCode;
  final VoidCallback onConfigureRange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final ctrl = ref.read(memorizeProvider.notifier);

    final suraLabel =
        state.activeSuraInfo?.localizedName(langCode) ?? '${state.activeSura}';
    final entry = state.activeEntry;
    final completedReps = entry?.completedRepetitions ?? 0;
    final targetReps = entry?.targetRepetitions ?? state.targetRepetitions;
    final isMemorized = entry?.status == MemorizationStatus.memorized;
    final currentBox = entry?.box ?? 1;

    final ayahRecord = state.activeAyahRecord;
    final formattedArabic = ayahRecord == null
        ? ''
        : ArabicDisplayFormatter.formatAyahText(
            ayah: ayahRecord,
            script: readerState.display.script,
            showHarakat: readerState.display.showHarakat,
            showPauseMarks: readerState.display.showPauseMarks,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: <Widget>[
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: state.canGoPrevious ? ctrl.previousInRange : null,
              ),
              Expanded(
                child: Column(
                  children: <Widget>[
                    Text(
                      '$suraLabel · ${state.activeSura}:${state.activeAyah}',
                      style: typography.titleSerif.copyWith(fontSize: 17),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${state.rangeStartAyah}–${state.rangeEndAyah} · '
                      '${l10n.memorizeBoxLabel} $currentBox',
                      style: typography.tagMono,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: state.canGoNext ? ctrl.nextInRange : null,
              ),
              IconButton(
                tooltip: l10n.memorizeRangeAction,
                icon: Icon(Icons.edit_calendar_outlined, color: colors.accent),
                onPressed: onConfigureRange,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (state.hasWordsPack) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _ModePillButton(
                  label: l10n.memorizeModeAyah,
                  selected: state.mode == MemorizeMode.ayah,
                  onTap: () => ctrl.setMode(MemorizeMode.ayah),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ModePillButton(
                  label: l10n.memorizeModeWordByWord,
                  selected: state.mode == MemorizeMode.wordByWord,
                  onTap: () => ctrl.setMode(MemorizeMode.wordByWord),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        if (state.mode == MemorizeMode.ayah)
          _AyahMaskCard(
            formattedArabic: formattedArabic,
            translationText: state.activeTranslationText,
            state: state,
            readerState: readerState,
          )
        else
          _WordByWordMemorizeCard(
            state: state,
            readerState: readerState,
          ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    l10n.memorizeRepetitionLabel,
                    style: typography.uiLabel.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.text,
                    ),
                  ),
                  const Spacer(),
                  if (isMemorized)
                    TagPill(
                      label: l10n.memorizeMemorizedBadge,
                      selected: true,
                    )
                  else
                    Text(
                      '$completedReps / $targetReps',
                      style: typography.tagMono.copyWith(color: colors.accent),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                child: LinearProgressIndicator(
                  value: targetReps <= 0
                      ? 1.0
                      : (completedReps / targetReps).clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor: colors.surfaceAlt,
                  color: colors.accent,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: PrimaryPillButton(
                      label: '${l10n.memorizeCountRepetition} '
                          '($completedReps/$targetReps)',
                      icon: Icons.add_rounded,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ctrl.incrementRepetition();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: l10n.memorizeResetRepetition,
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: ctrl.resetRepetition,
                  ),
                  IconButton(
                    tooltip: l10n.memorizeMarkMemorized,
                    icon: Icon(
                      isMemorized
                          ? Icons.verified_rounded
                          : Icons.check_circle_outline_rounded,
                      color: isMemorized ? colors.accent : colors.text,
                    ),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      ctrl.markCurrentMemorized();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.memorizeLeitnerTitle,
                style: typography.uiLabel.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _RatingButton(
                      label: l10n.memorizeRatingAgain,
                      sublabel: '1d',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ctrl.submitReview(ReviewRating.again);
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _RatingButton(
                      label: l10n.memorizeRatingHard,
                      sublabel: '${LeitnerScheduler.intervalForBox(currentBox)}d',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ctrl.submitReview(ReviewRating.hard);
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _RatingButton(
                      label: l10n.memorizeRatingGood,
                      sublabel:
                          '${LeitnerScheduler.intervalForBox(math.min(5, currentBox + 1))}d',
                      accent: true,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ctrl.submitReview(ReviewRating.good);
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _RatingButton(
                      label: l10n.memorizeRatingEasy,
                      sublabel:
                          '${LeitnerScheduler.intervalForBox(math.min(5, currentBox + 2))}d',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ctrl.submitReview(ReviewRating.easy);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AyahMaskCard extends ConsumerWidget {
  const _AyahMaskCard({
    required this.formattedArabic,
    required this.translationText,
    required this.state,
    required this.readerState,
  });

  final String formattedArabic;
  final String? translationText;
  final MemorizeState state;
  final ReaderState readerState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final ctrl = ref.read(memorizeProvider.notifier);

    final tokens = MemorizationMasker.buildTokens(
      text: formattedArabic,
      level: state.maskLevel,
      revealedIndices: state.revealedTokenIndices,
    );
    final hasHiddenLeft = tokens.any((MaskedToken t) => t.isCurrentlyHidden);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                _MaskLevelChip(
                  label: l10n.memorizeMaskVisible,
                  selected: state.maskLevel == MemorizeMaskLevel.visible,
                  onTap: () => ctrl.setMaskLevel(MemorizeMaskLevel.visible),
                ),
                const SizedBox(width: 6),
                _MaskLevelChip(
                  label: l10n.memorizeMaskPartial,
                  selected: state.maskLevel == MemorizeMaskLevel.partial,
                  onTap: () => ctrl.setMaskLevel(MemorizeMaskLevel.partial),
                ),
                const SizedBox(width: 6),
                _MaskLevelChip(
                  label: l10n.memorizeMaskFirstWord,
                  selected: state.maskLevel == MemorizeMaskLevel.firstWordOnly,
                  onTap: () =>
                      ctrl.setMaskLevel(MemorizeMaskLevel.firstWordOnly),
                ),
                const SizedBox(width: 6),
                _MaskLevelChip(
                  label: l10n.memorizeMaskHidden,
                  selected: state.maskLevel == MemorizeMaskLevel.hidden,
                  onTap: () => ctrl.setMaskLevel(MemorizeMaskLevel.hidden),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              alignment: WrapAlignment.start,
              spacing: 8,
              runSpacing: 10,
              children: tokens.map((MaskedToken token) {
                final hidden = token.isCurrentlyHidden;
                return InkWell(
                  key: ValueKey<String>('mask_token_${token.index}'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: token.isHiddenByMask
                      ? () {
                          HapticFeedback.selectionClick();
                          ctrl.toggleRevealToken(token.index);
                        }
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: hidden
                          ? colors.surfaceAlt
                          : (token.isRevealed
                              ? colors.accent.withValues(alpha: 0.12)
                              : Colors.transparent),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: hidden
                            ? colors.border
                            : (token.isRevealed
                                ? colors.accent.withValues(alpha: 0.4)
                                : Colors.transparent),
                      ),
                    ),
                    child: Text(
                      hidden ? '••••' : token.text,
                      style: typography.arabicQuran.copyWith(
                        fontFamily:
                            readerState.display.fontFamily.fontFamilyName,
                        fontSize: 24,
                        height: 1.7,
                        color: hidden ? colors.textMuted : colors.text,
                      ),
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          ),
          if (state.showTranslationHint &&
              translationText != null &&
              translationText!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 10),
            Text(
              translationText!,
              style: typography.translation.copyWith(color: colors.textMuted),
            ),
          ],
          const SizedBox(height: 14),
          Divider(color: colors.border, height: 1),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              TextButton.icon(
                onPressed: hasHiddenLeft
                    ? () {
                        HapticFeedback.selectionClick();
                        ctrl.revealNextHint(formattedArabic);
                      }
                    : null,
                icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                label: Text(l10n.memorizeHintNext),
              ),
              TextButton.icon(
                onPressed: hasHiddenLeft
                    ? () => ctrl.revealAllTokens(formattedArabic)
                    : ctrl.hideAllTokens,
                icon: Icon(
                  hasHiddenLeft
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                ),
                label: Text(
                  hasHiddenLeft ? l10n.memorizeShowAll : l10n.memorizeHideAll,
                ),
              ),
              if (translationText != null && translationText!.isNotEmpty)
                TextButton.icon(
                  onPressed: ctrl.toggleTranslationHint,
                  icon: const Icon(Icons.translate_rounded, size: 18),
                  label: Text(
                    state.showTranslationHint
                        ? l10n.memorizeHideTranslation
                        : l10n.memorizeShowTranslation,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WordByWordMemorizeCard extends ConsumerWidget {
  const _WordByWordMemorizeCard({
    required this.state,
    required this.readerState,
  });

  final MemorizeState state;
  final ReaderState readerState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final ctrl = ref.read(memorizeProvider.notifier);

    if (state.activeWords.isEmpty) {
      return AppCard(
        child: Text(
          l10n.memorizeWordsPackMissing,
          style: typography.uiBody.copyWith(color: colors.textMuted),
        ),
      );
    }

    final arToMeaning =
        state.wordQuizDirection == WordQuizDirection.arabicToMeaning;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  arToMeaning
                      ? l10n.memorizeWordDirArToMeaning
                      : l10n.memorizeWordDirMeaningToAr,
                  style: typography.uiLabel.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: ctrl.toggleWordQuizDirection,
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(l10n.memorizeTapToReveal),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.activeWords.map((WordRecord word) {
                final revealed =
                    state.revealedWordPositions.contains(word.position);
                return InkWell(
                  key: ValueKey<String>('word_mem_${word.position}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ctrl.toggleRevealWord(word.position);
                  },
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 96),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: revealed ? colors.surface : colors.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: revealed ? colors.accent : colors.border,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          arToMeaning
                              ? word.textAr
                              : (revealed ? word.textAr : '••••'),
                          style: typography.arabicQuran.copyWith(
                            fontFamily:
                                readerState.display.fontFamily.fontFamilyName,
                            fontSize: 20,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            arToMeaning
                                ? (revealed ? word.gloss : '••••')
                                : word.gloss,
                            textAlign: TextAlign.center,
                            style: typography.uiLabel.copyWith(
                              color: revealed ? colors.text : colors.textMuted,
                            ),
                          ),
                        ),
                        if (revealed &&
                            word.root != null &&
                            word.root!.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            word.root!,
                            style: typography.tagMono.copyWith(
                              color: colors.accent,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueTabView extends ConsumerWidget {
  const _QueueTabView({
    required this.state,
    required this.langCode,
    required this.now,
    required this.onAddRange,
    required this.onSelectEntry,
  });

  final MemorizeState state;
  final String langCode;
  final DateTime now;
  final VoidCallback onAddRange;
  final ValueChanged<MemorizationEntry> onSelectEntry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ctrl = ref.read(memorizeProvider.notifier);
    final entries = state.queueEntries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PrimaryPillButton(
          label: l10n.memorizeAddRange,
          icon: Icons.playlist_add_rounded,
          expanded: true,
          onPressed: onAddRange,
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          AppCard(
            child: Text(
              l10n.memorizeEmptyQueue,
              style: context.typography.uiBody.copyWith(
                color: context.colors.textMuted,
              ),
            ),
          )
        else
          for (final entry in entries) ...<Widget>[
            _MemorizationEntryTile(
              entry: entry,
              suras: state.suras,
              langCode: langCode,
              now: now,
              onTap: () => onSelectEntry(entry),
              onDelete: () => ctrl.removeFromQueue(entry.sura, entry.ayah),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _MemorizedTabView extends ConsumerWidget {
  const _MemorizedTabView({
    required this.state,
    required this.langCode,
    required this.now,
    required this.onSelectEntry,
  });

  final MemorizeState state;
  final String langCode;
  final DateTime now;
  final ValueChanged<MemorizationEntry> onSelectEntry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final ctrl = ref.read(memorizeProvider.notifier);
    final summary = state.summary;
    final entries = state.memorizedEntries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(l10n.memorizeDailyGoalTitle, style: typography.titleSerif),
                  const Spacer(),
                  Text(
                    '${summary.reviewedToday}/${summary.dailyTargetAyahs}',
                    style: typography.tagMono.copyWith(color: colors.accent),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                child: LinearProgressIndicator(
                  value: summary.dailyProgress,
                  minHeight: 7,
                  backgroundColor: colors.surfaceAlt,
                  color: colors.accent,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Text(
                    l10n.memorizeDailyTargetLabel,
                    style: typography.uiLabel,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    onPressed: summary.dailyTargetAyahs > 1
                        ? () => ctrl.setDailyTarget(summary.dailyTargetAyahs - 1)
                        : null,
                  ),
                  Text(
                    '${summary.dailyTargetAyahs}',
                    style: typography.tagMono.copyWith(fontSize: 15),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    onPressed: summary.dailyTargetAyahs < 50
                        ? () => ctrl.setDailyTarget(summary.dailyTargetAyahs + 1)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (var box = 1; box <= 5; box++)
                    TagPill(
                      label:
                          '${l10n.memorizeBoxLabel} $box: ${summary.boxCounts[box] ?? 0}',
                      selected: (summary.boxCounts[box] ?? 0) > 0,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          AppCard(
            child: Text(
              l10n.memorizeEmptyMemorized,
              style: typography.uiBody.copyWith(color: colors.textMuted),
            ),
          )
        else
          for (final entry in entries) ...<Widget>[
            _MemorizationEntryTile(
              entry: entry,
              suras: state.suras,
              langCode: langCode,
              now: now,
              onTap: () => onSelectEntry(entry),
              onDelete: () => ctrl.removeFromQueue(entry.sura, entry.ayah),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _MemorizationEntryTile extends StatelessWidget {
  const _MemorizationEntryTile({
    required this.entry,
    required this.suras,
    required this.langCode,
    required this.now,
    required this.onTap,
    required this.onDelete,
  });

  final MemorizationEntry entry;
  final List<SuraInfo> suras;
  final String langCode;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;

    String suraName = '${entry.sura}';
    for (final s in suras) {
      if (s.sura == entry.sura) {
        suraName = s.localizedName(langCode);
        break;
      }
    }

    final due = entry.isDue(now);
    final String scheduleLabel;
    if (due || entry.nextReviewAt == null) {
      scheduleLabel = l10n.memorizeDueNow;
    } else {
      final diffMs = entry.nextReviewAt! - now.millisecondsSinceEpoch;
      final days = math.max(1, (diffMs / Duration.millisecondsPerDay).ceil());
      scheduleLabel = '$days ${l10n.memorizeDaysLater}';
    }

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          TagPill(
            label: '${l10n.memorizeBoxLabel} ${entry.box}',
            selected: due,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '$suraName · ${entry.sura}:${entry.ayah}',
                  style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '$scheduleLabel · '
                  '${entry.completedRepetitions}/${entry.targetRepetitions}',
                  style: typography.uiLabel.copyWith(
                    color: due ? colors.accent : colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.memorizeRemoveEntry,
            icon: Icon(Icons.delete_outline_rounded, color: colors.textMuted),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _MaskLevelChip extends StatelessWidget {
  const _MaskLevelChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.pillRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? colors.text : colors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppTheme.pillRadius),
          border: Border.all(
            color: selected ? colors.text : colors.border,
          ),
        ),
        child: Text(
          label,
          style: typography.uiLabel.copyWith(
            color: selected ? colors.bg : colors.text,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ModePillButton extends StatelessWidget {
  const _ModePillButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.pillRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? colors.text : colors.surface,
          borderRadius: BorderRadius.circular(AppTheme.pillRadius),
          border: Border.all(
            color: selected ? colors.text : colors.border,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: typography.uiLabel.copyWith(
            color: selected ? colors.bg : colors.text,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.label,
    required this.sublabel,
    required this.onTap,
    this.accent = false,
  });

  final String label;
  final String sublabel;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: accent ? colors.accent : colors.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: accent ? colors.accent : colors.border,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.uiLabel.copyWith(
                color: accent ? Colors.white : colors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sublabel,
              style: typography.tagMono.copyWith(
                fontSize: 11,
                color: accent
                    ? Colors.white.withValues(alpha: 0.85)
                    : colors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberStepperTile extends StatelessWidget {
  const _NumberStepperTile({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: typography.uiLabel),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove_rounded, size: 18),
                onPressed: value > min ? () => onChanged(value - 1) : null,
              ),
              Text(
                '$value',
                style: typography.tagMono.copyWith(
                  fontSize: 15,
                  color: colors.text,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add_rounded, size: 18),
                onPressed: value < max ? () => onChanged(value + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
