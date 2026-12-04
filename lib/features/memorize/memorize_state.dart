import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/packs/pack_models.dart';
import '../../data/packs/pack_reader.dart';
import '../../data/user_db/memorization_repository.dart';
import '../library/library_state.dart';
import '../reader/reader_state.dart';
import 'memorization_masker.dart';

/// Practice mode on the Memorize screen.
enum MemorizeMode {
  ayah,
  wordByWord,
}

/// Prompt/reveal direction in word-by-word memorization mode.
enum WordQuizDirection {
  arabicToMeaning,
  meaningToArabic,
}

/// Overridable clock provider so Leitner scheduling tests can pin dates.
final Provider<DateTime Function()> memorizeClockProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);

final Provider<MemorizationRepository?> memorizationRepositoryProvider =
    Provider<MemorizationRepository?>((Ref ref) {
  final userDb = ref.watch(userDatabaseProvider);
  if (userDb == null) return null;
  return MemorizationRepository(userDb.db);
});

@immutable
class MemorizeState {
  const MemorizeState({
    this.hasQuranPack = false,
    this.hasWordsPack = false,
    this.suras = const <SuraInfo>[],
    this.activeSura = 1,
    this.rangeStartAyah = 1,
    this.rangeEndAyah = 1,
    this.activeAyah = 1,
    this.targetRepetitions = MemorizationRepository.defaultTargetRepetitions,
    this.maskLevel = MemorizeMaskLevel.partial,
    this.revealedTokenIndices = const <int>{},
    this.showTranslationHint = false,
    this.mode = MemorizeMode.ayah,
    this.wordQuizDirection = WordQuizDirection.arabicToMeaning,
    this.revealedWordPositions = const <int>{},
    this.activeAyahRecord,
    this.activeTranslationText,
    this.activeWords = const <WordRecord>[],
    this.allEntries = const <MemorizationEntry>[],
    this.dueEntries = const <MemorizationEntry>[],
    this.summary = MemorizationSummary.empty,
  });

  final bool hasQuranPack;
  final bool hasWordsPack;
  final List<SuraInfo> suras;
  final int activeSura;
  final int rangeStartAyah;
  final int rangeEndAyah;
  final int activeAyah;
  final int targetRepetitions;
  final MemorizeMaskLevel maskLevel;
  final Set<int> revealedTokenIndices;
  final bool showTranslationHint;
  final MemorizeMode mode;
  final WordQuizDirection wordQuizDirection;
  final Set<int> revealedWordPositions;
  final AyahRecord? activeAyahRecord;
  final String? activeTranslationText;
  final List<WordRecord> activeWords;
  final List<MemorizationEntry> allEntries;
  final List<MemorizationEntry> dueEntries;
  final MemorizationSummary summary;

  SuraInfo? get activeSuraInfo {
    for (final s in suras) {
      if (s.sura == activeSura) return s;
    }
    return null;
  }

  MemorizationEntry? get activeEntry {
    for (final entry in allEntries) {
      if (entry.sura == activeSura && entry.ayah == activeAyah) {
        return entry;
      }
    }
    return null;
  }

  List<MemorizationEntry> get queueEntries => allEntries
      .where((MemorizationEntry e) => e.status != MemorizationStatus.memorized)
      .toList(growable: false);

  List<MemorizationEntry> get memorizedEntries => allEntries
      .where((MemorizationEntry e) => e.status == MemorizationStatus.memorized)
      .toList(growable: false);

  bool get canGoPrevious => activeAyah > rangeStartAyah;
  bool get canGoNext => activeAyah < rangeEndAyah;

  MemorizeState copyWith({
    bool? hasQuranPack,
    bool? hasWordsPack,
    List<SuraInfo>? suras,
    int? activeSura,
    int? rangeStartAyah,
    int? rangeEndAyah,
    int? activeAyah,
    int? targetRepetitions,
    MemorizeMaskLevel? maskLevel,
    Set<int>? revealedTokenIndices,
    bool? showTranslationHint,
    MemorizeMode? mode,
    WordQuizDirection? wordQuizDirection,
    Set<int>? revealedWordPositions,
    AyahRecord? activeAyahRecord,
    bool clearActiveAyahRecord = false,
    String? activeTranslationText,
    bool clearActiveTranslationText = false,
    List<WordRecord>? activeWords,
    List<MemorizationEntry>? allEntries,
    List<MemorizationEntry>? dueEntries,
    MemorizationSummary? summary,
  }) {
    return MemorizeState(
      hasQuranPack: hasQuranPack ?? this.hasQuranPack,
      hasWordsPack: hasWordsPack ?? this.hasWordsPack,
      suras: suras ?? this.suras,
      activeSura: activeSura ?? this.activeSura,
      rangeStartAyah: rangeStartAyah ?? this.rangeStartAyah,
      rangeEndAyah: rangeEndAyah ?? this.rangeEndAyah,
      activeAyah: activeAyah ?? this.activeAyah,
      targetRepetitions: targetRepetitions ?? this.targetRepetitions,
      maskLevel: maskLevel ?? this.maskLevel,
      revealedTokenIndices: revealedTokenIndices ?? this.revealedTokenIndices,
      showTranslationHint: showTranslationHint ?? this.showTranslationHint,
      mode: mode ?? this.mode,
      wordQuizDirection: wordQuizDirection ?? this.wordQuizDirection,
      revealedWordPositions:
          revealedWordPositions ?? this.revealedWordPositions,
      activeAyahRecord: clearActiveAyahRecord
          ? null
          : (activeAyahRecord ?? this.activeAyahRecord),
      activeTranslationText: clearActiveTranslationText
          ? null
          : (activeTranslationText ?? this.activeTranslationText),
      activeWords: activeWords ?? this.activeWords,
      allEntries: allEntries ?? this.allEntries,
      dueEntries: dueEntries ?? this.dueEntries,
      summary: summary ?? this.summary,
    );
  }
}

class MemorizeController extends Notifier<MemorizeState> {
  @override
  MemorizeState build() {
    ref.watch(libraryProvider);
    ref.watch(memorizationRepositoryProvider);
    ref.watch(memorizeClockProvider);
    return _loadState(initial: true);
  }

  DateTime _now() => ref.read(memorizeClockProvider)();

  MemorizeState _loadState({
    required bool initial,
    int? suraOverride,
    int? ayahOverride,
    int? rangeStartOverride,
    int? rangeEndOverride,
    int? targetRepetitionsOverride,
    MemorizeMaskLevel? maskLevelOverride,
    Set<int>? revealedTokensOverride,
    bool? showTranslationOverride,
    MemorizeMode? modeOverride,
    WordQuizDirection? wordDirOverride,
    Set<int>? revealedWordsOverride,
  }) {
    final repo = ref.read(memorizationRepositoryProvider);
    final registry = ref.read(packRegistryProvider);
    final readerState = ref.read(readerProvider);
    final now = _now();

    final allEntries = repo?.listAll() ?? const <MemorizationEntry>[];
    final dueEntries = repo?.listDue(now: now) ?? const <MemorizationEntry>[];
    final summary = repo?.getSummary(now: now) ?? MemorizationSummary.empty;

    final quranPacks =
        registry?.getEnabledPacksByType(PackType.quran) ?? const <InstalledPack>[];
    final wordsPacks =
        registry?.getEnabledPacksByType(PackType.words) ?? const <InstalledPack>[];
    final hasQuranPack = quranPacks.isNotEmpty;
    final hasWordsPack = wordsPacks.isNotEmpty;

    PackReader? quranReader;
    List<SuraInfo> suras = const <SuraInfo>[];
    if (hasQuranPack && registry != null) {
      try {
        quranReader = registry.openReader(quranPacks.first.packId);
        suras = quranReader.getSuras();
      } on Object {
        quranReader = null;
      }
    }

    int activeSura;
    int activeAyah;
    int rangeStart;
    int rangeEnd;

    if (initial) {
      if (dueEntries.isNotEmpty) {
        activeSura = dueEntries.first.sura;
        activeAyah = dueEntries.first.ayah;
      } else if (allEntries.isNotEmpty) {
        activeSura = allEntries.first.sura;
        activeAyah = allEntries.first.ayah;
      } else if (suras.isNotEmpty) {
        activeSura = suras.first.sura;
        activeAyah = 1;
      } else {
        activeSura = 1;
        activeAyah = 1;
      }
      final suraInfo = _findSura(suras, activeSura);
      final maxAyah = suraInfo?.ayahCount ?? math.max(activeAyah, 1);
      rangeStart = activeAyah;
      rangeEnd = math.min(maxAyah, activeAyah + 2);
    } else {
      activeSura = suraOverride ?? state.activeSura;
      activeAyah = ayahOverride ?? state.activeAyah;
      rangeStart = rangeStartOverride ?? state.rangeStartAyah;
      rangeEnd = rangeEndOverride ?? state.rangeEndAyah;
    }

    final suraInfo = _findSura(suras, activeSura);
    if (suraInfo != null && suraInfo.ayahCount > 0) {
      rangeStart = rangeStart.clamp(1, suraInfo.ayahCount);
      rangeEnd = rangeEnd.clamp(rangeStart, suraInfo.ayahCount);
      activeAyah = activeAyah.clamp(1, suraInfo.ayahCount);
    }

    AyahRecord? ayahRecord;
    if (quranReader != null) {
      ayahRecord = quranReader.getAyah(activeSura, activeAyah);
    }

    String? translationText;
    if (registry != null) {
      final preferredTrId = readerState.defaultTranslationId ??
          (readerState.selectedTranslationIds.isNotEmpty
              ? readerState.selectedTranslationIds.first
              : null);
      if (preferredTrId != null) {
        try {
          final trReader = registry.openReader(preferredTrId);
          translationText =
              trReader.getTranslationVerse(activeSura, activeAyah)?.text;
        } on Object {
          translationText = null;
        }
      }
    }

    List<WordRecord> words = const <WordRecord>[];
    if (hasWordsPack && registry != null) {
      try {
        final wordsReader = registry.openReader(wordsPacks.first.packId);
        words = wordsReader.getWordsByAyah(activeSura, activeAyah);
      } on Object {
        words = const <WordRecord>[];
      }
    }

    final existingEntry = _findEntry(allEntries, activeSura, activeAyah);
    final targetReps = targetRepetitionsOverride ??
        existingEntry?.targetRepetitions ??
        (initial
            ? MemorizationRepository.defaultTargetRepetitions
            : state.targetRepetitions);

    final effectiveMode = !hasWordsPack
        ? MemorizeMode.ayah
        : (modeOverride ?? (initial ? MemorizeMode.ayah : state.mode));

    return MemorizeState(
      hasQuranPack: hasQuranPack,
      hasWordsPack: hasWordsPack,
      suras: suras,
      activeSura: activeSura,
      rangeStartAyah: rangeStart,
      rangeEndAyah: rangeEnd,
      activeAyah: activeAyah,
      targetRepetitions: targetReps,
      maskLevel: maskLevelOverride ??
          (initial ? MemorizeMaskLevel.partial : state.maskLevel),
      revealedTokenIndices: revealedTokensOverride ??
          (initial ? const <int>{} : state.revealedTokenIndices),
      showTranslationHint: showTranslationOverride ??
          (initial ? false : state.showTranslationHint),
      mode: effectiveMode,
      wordQuizDirection: wordDirOverride ??
          (initial ? WordQuizDirection.arabicToMeaning : state.wordQuizDirection),
      revealedWordPositions: revealedWordsOverride ??
          (initial ? const <int>{} : state.revealedWordPositions),
      activeAyahRecord: ayahRecord,
      activeTranslationText: translationText,
      activeWords: words,
      allEntries: allEntries,
      dueEntries: dueEntries,
      summary: summary,
    );
  }

  SuraInfo? _findSura(List<SuraInfo> suras, int sura) {
    for (final s in suras) {
      if (s.sura == sura) return s;
    }
    return null;
  }

  MemorizationEntry? _findEntry(
    List<MemorizationEntry> entries,
    int sura,
    int ayah,
  ) {
    for (final e in entries) {
      if (e.sura == sura && e.ayah == ayah) return e;
    }
    return null;
  }

  void refresh() {
    state = _loadState(initial: false);
  }

  void selectAyah(int sura, int ayah) {
    final suraInfo = _findSura(state.suras, sura);
    final maxAyah = suraInfo?.ayahCount ?? math.max(ayah, 1);
    final safeAyah = ayah.clamp(1, maxAyah);
    final sameSura = sura == state.activeSura;
    final inRange = sameSura &&
        safeAyah >= state.rangeStartAyah &&
        safeAyah <= state.rangeEndAyah;

    state = _loadState(
      initial: false,
      suraOverride: sura,
      ayahOverride: safeAyah,
      rangeStartOverride: inRange ? state.rangeStartAyah : safeAyah,
      rangeEndOverride: inRange ? state.rangeEndAyah : safeAyah,
      revealedTokensOverride: const <int>{},
      revealedWordsOverride: const <int>{},
    );
  }

  void setRange({
    required int sura,
    required int startAyah,
    required int endAyah,
    int? targetRepetitions,
    bool alsoAddToQueue = true,
  }) {
    final start = math.min(startAyah, endAyah);
    final end = math.max(startAyah, endAyah);
    final target = (targetRepetitions ?? state.targetRepetitions).clamp(1, 100);
    if (alsoAddToQueue) {
      ref.read(memorizationRepositoryProvider)?.addAyahRange(
            sura: sura,
            startAyah: start,
            endAyah: end,
            targetRepetitions: target,
            now: _now(),
          );
    }
    state = _loadState(
      initial: false,
      suraOverride: sura,
      ayahOverride: start,
      rangeStartOverride: start,
      rangeEndOverride: end,
      targetRepetitionsOverride: target,
      revealedTokensOverride: const <int>{},
      revealedWordsOverride: const <int>{},
    );
  }

  void addRangeToQueue({
    required int sura,
    required int startAyah,
    required int endAyah,
    required int targetRepetitions,
  }) {
    ref.read(memorizationRepositoryProvider)?.addAyahRange(
          sura: sura,
          startAyah: startAyah,
          endAyah: endAyah,
          targetRepetitions: targetRepetitions,
          now: _now(),
        );
    state = _loadState(initial: false);
  }

  void removeFromQueue(int sura, int ayah) {
    ref.read(memorizationRepositoryProvider)?.removeEntry(sura, ayah);
    state = _loadState(initial: false);
  }

  void setMaskLevel(MemorizeMaskLevel level) {
    state = state.copyWith(
      maskLevel: level,
      revealedTokenIndices: const <int>{},
    );
  }

  void toggleRevealToken(int index) {
    final next = Set<int>.from(state.revealedTokenIndices);
    if (next.contains(index)) {
      next.remove(index);
    } else {
      next.add(index);
    }
    state = state.copyWith(revealedTokenIndices: next);
  }

  void revealNextHint(String formattedArabicText) {
    final nextIdx = MemorizationMasker.nextHiddenIndex(
      text: formattedArabicText,
      level: state.maskLevel,
      revealedIndices: state.revealedTokenIndices,
    );
    if (nextIdx == null) return;
    final next = Set<int>.from(state.revealedTokenIndices)..add(nextIdx);
    state = state.copyWith(revealedTokenIndices: next);
  }

  void revealAllTokens(String formattedArabicText) {
    final count = MemorizationMasker.tokenize(formattedArabicText).length;
    state = state.copyWith(
      revealedTokenIndices: Set<int>.from(
        List<int>.generate(count, (int i) => i),
      ),
    );
  }

  void hideAllTokens() {
    state = state.copyWith(revealedTokenIndices: const <int>{});
  }

  void toggleTranslationHint() {
    state = state.copyWith(showTranslationHint: !state.showTranslationHint);
  }

  void setMode(MemorizeMode mode) {
    if (mode == MemorizeMode.wordByWord && !state.hasWordsPack) return;
    state = state.copyWith(
      mode: mode,
      revealedWordPositions: const <int>{},
    );
  }

  void toggleWordQuizDirection() {
    final next = state.wordQuizDirection == WordQuizDirection.arabicToMeaning
        ? WordQuizDirection.meaningToArabic
        : WordQuizDirection.arabicToMeaning;
    state = state.copyWith(
      wordQuizDirection: next,
      revealedWordPositions: const <int>{},
    );
  }

  void toggleRevealWord(int position) {
    final next = Set<int>.from(state.revealedWordPositions);
    if (next.contains(position)) {
      next.remove(position);
    } else {
      next.add(position);
    }
    state = state.copyWith(revealedWordPositions: next);
  }

  void incrementRepetition() {
    ref.read(memorizationRepositoryProvider)?.incrementRepetition(
          state.activeSura,
          state.activeAyah,
          targetRepetitions: state.targetRepetitions,
          now: _now(),
        );
    state = _loadState(initial: false);
  }

  void resetRepetition() {
    ref.read(memorizationRepositoryProvider)?.resetRepetitions(
          state.activeSura,
          state.activeAyah,
          now: _now(),
        );
    state = _loadState(initial: false);
  }

  void submitReview(ReviewRating rating) {
    ref.read(memorizationRepositoryProvider)?.recordReview(
          state.activeSura,
          state.activeAyah,
          rating,
          targetRepetitions: state.targetRepetitions,
          now: _now(),
        );
    state = _loadState(
      initial: false,
      revealedTokensOverride: const <int>{},
      revealedWordsOverride: const <int>{},
    );
  }

  void markCurrentMemorized() {
    ref.read(memorizationRepositoryProvider)?.markMemorized(
          state.activeSura,
          state.activeAyah,
          targetRepetitions: state.targetRepetitions,
          now: _now(),
        );
    state = _loadState(initial: false);
  }

  void nextInRange() {
    if (!state.canGoNext) return;
    state = _loadState(
      initial: false,
      ayahOverride: state.activeAyah + 1,
      revealedTokensOverride: const <int>{},
      revealedWordsOverride: const <int>{},
    );
  }

  void previousInRange() {
    if (!state.canGoPrevious) return;
    state = _loadState(
      initial: false,
      ayahOverride: state.activeAyah - 1,
      revealedTokensOverride: const <int>{},
      revealedWordsOverride: const <int>{},
    );
  }

  void setDailyTarget(int targetAyahs) {
    ref
        .read(memorizationRepositoryProvider)
        ?.setDailyTarget(targetAyahs, now: _now());
    state = _loadState(initial: false);
  }
}

final NotifierProvider<MemorizeController, MemorizeState> memorizeProvider =
    NotifierProvider<MemorizeController, MemorizeState>(
  MemorizeController.new,
);
