import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/reader_platform_services.dart';
import '../../data/packs/pack_models.dart';
import '../../data/packs/pack_reader.dart';
import '../../data/user_db/reading_repository.dart';
import '../library/library_state.dart';
import '../settings/app_settings_state.dart';
import 'arabic_display_formatter.dart';
import 'ayah_action_handlers.dart';

enum ReaderMode {
  stream,
  mushaf,
}

enum SuraSortOrder {
  mushaf,
  revelation,
}

@immutable
class CrossRefAyahPreview {
  const CrossRefAyahPreview({
    required this.ayah,
    this.translationText,
  });

  final AyahRecord ayah;
  final String? translationText;
}

@immutable
class TranslationComparisonEntry {
  const TranslationComparisonEntry({
    required this.pack,
    this.verse,
  });

  final InstalledPack pack;
  final TranslationVerse? verse;
}

@immutable
class ReaderDisplaySettings {
  const ReaderDisplaySettings({
    this.fontFamily = ArabicFontFamily.amiriQuran,
    this.script = ArabicScriptOption.uthmani,
    this.showHarakat = true,
    this.showPauseMarks = true,
    this.arabicFontSize = 28,
    this.translationFontSize = 16.5,
    this.showWordByWord = true,
    this.showTransliteration = false,
    this.showTajweed = true,
  });

  final ArabicFontFamily fontFamily;
  final ArabicScriptOption script;
  final bool showHarakat;
  final bool showPauseMarks;
  final double arabicFontSize;
  final double translationFontSize;
  final bool showWordByWord;
  final bool showTransliteration;
  final bool showTajweed;

  ReaderDisplaySettings copyWith({
    ArabicFontFamily? fontFamily,
    ArabicScriptOption? script,
    bool? showHarakat,
    bool? showPauseMarks,
    double? arabicFontSize,
    double? translationFontSize,
    bool? showWordByWord,
    bool? showTransliteration,
    bool? showTajweed,
  }) {
    return ReaderDisplaySettings(
      fontFamily: fontFamily ?? this.fontFamily,
      script: script ?? this.script,
      showHarakat: showHarakat ?? this.showHarakat,
      showPauseMarks: showPauseMarks ?? this.showPauseMarks,
      arabicFontSize: arabicFontSize ?? this.arabicFontSize,
      translationFontSize: translationFontSize ?? this.translationFontSize,
      showWordByWord: showWordByWord ?? this.showWordByWord,
      showTransliteration: showTransliteration ?? this.showTransliteration,
      showTajweed: showTajweed ?? this.showTajweed,
    );
  }
}

@immutable
class ReaderState {
  const ReaderState({
    this.hasQuranPack = false,
    this.activeQuranPack,
    this.installedTranslations = const <InstalledPack>[],
    this.selectedTranslationIds = const <String>[],
    this.defaultTranslationId,
    this.installedTafsirs = const <InstalledPack>[],
    this.selectedTafsirIds = const <String>[],
    this.activeWordsPack,
    this.activeTajweedPack,
    this.currentSuraWords = const <int, List<WordRecord>>{},
    this.currentSuraTajweed = const <int, List<TajweedSpan>>{},
    this.currentSuraHadiths = const <int, List<HadithRecord>>{},
    this.referenceTerms = const <ReferenceTermTarget>[],
    this.installedHadiths = const <InstalledPack>[],
    this.installedReferences = const <InstalledPack>[],
    this.availableScripts = const <ArabicScriptOption>[
      ArabicScriptOption.uthmani,
    ],
    this.suras = const <SuraInfo>[],
    this.availablePages = const <int>[],
    this.totalAyahCount = 0,
    this.bismillahText,
    this.mode = ReaderMode.stream,
    this.currentSura = 1,
    this.currentAyah = 1,
    this.currentPage = 1,
    this.currentJuz = 1,
    this.currentSuraAyahs = const <AyahRecord>[],
    this.currentSuraTranslations = const <String, Map<int, TranslationVerse>>{},
    this.currentSuraTafsirs = const <String, List<TafsirBlock>>{},
    this.selectedAyah,
    this.bookmarkKeys = const <String>{},
    this.tracks = const <ReadingTrack>[],
    this.activeTrack,
    this.dailyGoal = const DailyGoalProgress(
      dayKey: '',
      ayahsReadToday: 0,
      dailyTargetAyahs: ReadingRepository.defaultDailyTargetAyahs,
    ),
    this.display = const ReaderDisplaySettings(),
    this.isZenMode = false,
    this.scrollRequestId = 0,
    this.errorMessage,
  });

  final bool hasQuranPack;
  final InstalledPack? activeQuranPack;
  final List<InstalledPack> installedTranslations;
  final List<String> selectedTranslationIds;
  final String? defaultTranslationId;
  final List<InstalledPack> installedTafsirs;
  final List<String> selectedTafsirIds;
  final InstalledPack? activeWordsPack;
  final InstalledPack? activeTajweedPack;
  final Map<int, List<WordRecord>> currentSuraWords;
  final Map<int, List<TajweedSpan>> currentSuraTajweed;
  final Map<int, List<HadithRecord>> currentSuraHadiths;
  final List<ReferenceTermTarget> referenceTerms;
  final List<InstalledPack> installedHadiths;
  final List<InstalledPack> installedReferences;

  bool get hasWordsPack => activeWordsPack != null;
  bool get hasTajweedPack => activeTajweedPack != null;
  bool get hasHadithPacks => installedHadiths.isNotEmpty;
  bool get hasReferencePacks => installedReferences.isNotEmpty;

  List<HadithRecord> hadithsForAyah(int ayah) =>
      currentSuraHadiths[ayah] ?? const <HadithRecord>[];
  final List<ArabicScriptOption> availableScripts;
  final List<SuraInfo> suras;
  final List<int> availablePages;
  final int totalAyahCount;
  final String? bismillahText;
  final ReaderMode mode;
  final int currentSura;
  final int currentAyah;
  final int currentPage;
  final int currentJuz;
  final List<AyahRecord> currentSuraAyahs;
  final Map<String, Map<int, TranslationVerse>> currentSuraTranslations;
  final Map<String, List<TafsirBlock>> currentSuraTafsirs;
  final AyahRef? selectedAyah;
  final Set<String> bookmarkKeys;
  final List<ReadingTrack> tracks;
  final ReadingTrack? activeTrack;
  final DailyGoalProgress dailyGoal;
  final ReaderDisplaySettings display;
  final bool isZenMode;
  final int scrollRequestId;
  final String? errorMessage;

  SuraInfo? get currentSuraInfo {
    for (final s in suras) {
      if (s.sura == currentSura) return s;
    }
    return null;
  }

  int get currentPageIndex {
    final idx = availablePages.indexOf(currentPage);
    return idx >= 0 ? idx : 0;
  }

  bool isBookmarked(int sura, int ayah) => bookmarkKeys.contains('$sura:$ayah');

  /// Returns selected translation packs ordered according to [installedTranslations].
  List<InstalledPack> get orderedSelectedTranslations {
    final selectedSet = selectedTranslationIds.toSet();
    return installedTranslations
        .where((InstalledPack p) => selectedSet.contains(p.packId))
        .toList(growable: false);
  }

  /// Returns selected tafsir packs ordered according to [installedTafsirs].
  List<InstalledPack> get orderedSelectedTafsirs {
    final selectedSet = selectedTafsirIds.toSet();
    return installedTafsirs
        .where((InstalledPack p) => selectedSet.contains(p.packId))
        .toList(growable: false);
  }

  /// Returns tafsir blocks from [packId] that cover [ayah] via range overlap
  /// (`startAyah <= ayah && endAyah >= ayah`).
  List<TafsirBlock> tafsirBlocksForAyah(String packId, int ayah) {
    final blocks = currentSuraTafsirs[packId];
    if (blocks == null || blocks.isEmpty) return const <TafsirBlock>[];
    return blocks
        .where((TafsirBlock b) => b.startAyah <= ayah && b.endAyah >= ayah)
        .toList(growable: false);
  }

  ReaderState copyWith({
    bool? hasQuranPack,
    InstalledPack? activeQuranPack,
    bool clearActiveQuranPack = false,
    List<InstalledPack>? installedTranslations,
    List<String>? selectedTranslationIds,
    String? defaultTranslationId,
    bool clearDefaultTranslation = false,
    List<InstalledPack>? installedTafsirs,
    List<String>? selectedTafsirIds,
    InstalledPack? activeWordsPack,
    InstalledPack? activeTajweedPack,
    Map<int, List<WordRecord>>? currentSuraWords,
    Map<int, List<TajweedSpan>>? currentSuraTajweed,
    Map<int, List<HadithRecord>>? currentSuraHadiths,
    List<ReferenceTermTarget>? referenceTerms,
    List<InstalledPack>? installedHadiths,
    List<InstalledPack>? installedReferences,
    List<ArabicScriptOption>? availableScripts,
    List<SuraInfo>? suras,
    List<int>? availablePages,
    int? totalAyahCount,
    String? bismillahText,
    bool clearBismillah = false,
    ReaderMode? mode,
    int? currentSura,
    int? currentAyah,
    int? currentPage,
    int? currentJuz,
    List<AyahRecord>? currentSuraAyahs,
    Map<String, Map<int, TranslationVerse>>? currentSuraTranslations,
    Map<String, List<TafsirBlock>>? currentSuraTafsirs,
    AyahRef? selectedAyah,
    bool clearSelectedAyah = false,
    Set<String>? bookmarkKeys,
    List<ReadingTrack>? tracks,
    ReadingTrack? activeTrack,
    bool clearActiveTrack = false,
    DailyGoalProgress? dailyGoal,
    ReaderDisplaySettings? display,
    bool? isZenMode,
    int? scrollRequestId,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ReaderState(
      hasQuranPack: hasQuranPack ?? this.hasQuranPack,
      activeQuranPack: clearActiveQuranPack
          ? null
          : (activeQuranPack ?? this.activeQuranPack),
      installedTranslations:
          installedTranslations ?? this.installedTranslations,
      selectedTranslationIds:
          selectedTranslationIds ?? this.selectedTranslationIds,
      defaultTranslationId: clearDefaultTranslation
          ? null
          : (defaultTranslationId ?? this.defaultTranslationId),
      installedTafsirs: installedTafsirs ?? this.installedTafsirs,
      selectedTafsirIds: selectedTafsirIds ?? this.selectedTafsirIds,
      activeWordsPack: activeWordsPack ?? this.activeWordsPack,
      activeTajweedPack: activeTajweedPack ?? this.activeTajweedPack,
      currentSuraWords: currentSuraWords ?? this.currentSuraWords,
      currentSuraTajweed: currentSuraTajweed ?? this.currentSuraTajweed,
      currentSuraHadiths: currentSuraHadiths ?? this.currentSuraHadiths,
      referenceTerms: referenceTerms ?? this.referenceTerms,
      installedHadiths: installedHadiths ?? this.installedHadiths,
      installedReferences: installedReferences ?? this.installedReferences,
      availableScripts: availableScripts ?? this.availableScripts,
      suras: suras ?? this.suras,
      availablePages: availablePages ?? this.availablePages,
      totalAyahCount: totalAyahCount ?? this.totalAyahCount,
      bismillahText:
          clearBismillah ? null : (bismillahText ?? this.bismillahText),
      mode: mode ?? this.mode,
      currentSura: currentSura ?? this.currentSura,
      currentAyah: currentAyah ?? this.currentAyah,
      currentPage: currentPage ?? this.currentPage,
      currentJuz: currentJuz ?? this.currentJuz,
      currentSuraAyahs: currentSuraAyahs ?? this.currentSuraAyahs,
      currentSuraTranslations:
          currentSuraTranslations ?? this.currentSuraTranslations,
      currentSuraTafsirs: currentSuraTafsirs ?? this.currentSuraTafsirs,
      selectedAyah:
          clearSelectedAyah ? null : (selectedAyah ?? this.selectedAyah),
      bookmarkKeys: bookmarkKeys ?? this.bookmarkKeys,
      tracks: tracks ?? this.tracks,
      activeTrack:
          clearActiveTrack ? null : (activeTrack ?? this.activeTrack),
      dailyGoal: dailyGoal ?? this.dailyGoal,
      display: display ?? this.display,
      isZenMode: isZenMode ?? this.isZenMode,
      scrollRequestId: scrollRequestId ?? this.scrollRequestId,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final Provider<ReadingRepository?> readingRepositoryProvider =
    Provider<ReadingRepository?>((Ref ref) {
  final userDb = ref.watch(userDatabaseProvider);
  if (userDb == null) return null;
  return ReadingRepository(userDb.db);
});

class ReaderController extends Notifier<ReaderState> {
  static const String _keyMode = 'reader.mode';
  static const String _keyFont = 'reader.arabic_font';
  static const String _keyScript = 'reader.arabic_script';
  static const String _keyHarakat = 'reader.show_harakat';
  static const String _keyPauseMarks = 'reader.show_pause_marks';
  static const String _keyArabicSize = 'reader.arabic_font_size';
  static const String _keyTransSize = 'reader.translation_font_size';
  static const String _keySelectedTranslations = 'reader.selected_translations';
  static const String _keyDefaultTranslation = 'reader.default_translation_id';
  static const String _keySelectedTafsirs = 'reader.selected_tafsirs';
  static const String _keyLastSura = 'reader.last_sura';
  static const String _keyLastAyah = 'reader.last_ayah';
  static const String _keyShowWordByWord = 'reader.show_word_by_word';
  static const String _keyShowTransliteration = 'reader.show_transliteration';
  static const String _keyShowTajweed = 'reader.show_tajweed';

  @override
  ReaderState build() {
    ref.watch(libraryProvider.select((LibraryState s) => s.installedPacks));
    final registry = ref.watch(packRegistryProvider);
    final readingRepo = ref.watch(readingRepositoryProvider);
    final settingsRepo = ref.watch(userSettingsRepositoryProvider);

    final savedMode = settingsRepo?.getRaw(_keyMode) == 'mushaf'
        ? ReaderMode.mushaf
        : ReaderMode.stream;

    final display = ReaderDisplaySettings(
      fontFamily: ArabicFontFamily.fromWire(settingsRepo?.getRaw(_keyFont)),
      script: ArabicScriptOption.fromWire(settingsRepo?.getRaw(_keyScript)),
      showHarakat: settingsRepo?.getRaw(_keyHarakat) != 'false',
      showPauseMarks: settingsRepo?.getRaw(_keyPauseMarks) != 'false',
      arabicFontSize: double.tryParse(
            settingsRepo?.getRaw(_keyArabicSize) ?? '',
          ) ??
          28.0,
      translationFontSize: double.tryParse(
            settingsRepo?.getRaw(_keyTransSize) ?? '',
          ) ??
          16.5,
      showWordByWord: settingsRepo?.getRaw(_keyShowWordByWord) != 'false',
      showTransliteration:
          settingsRepo?.getRaw(_keyShowTransliteration) == 'true',
      showTajweed: settingsRepo?.getRaw(_keyShowTajweed) != 'false',
    );

    final bookmarkKeys =
        readingRepo?.listBookmarkKeys() ?? const <String>{};
    final dailyGoal = readingRepo?.getDailyGoalProgress() ??
        const DailyGoalProgress(
          dayKey: '',
          ayahsReadToday: 0,
          dailyTargetAyahs: ReadingRepository.defaultDailyTargetAyahs,
        );

    if (registry == null) {
      return ReaderState(
        mode: savedMode,
        display: display,
        bookmarkKeys: bookmarkKeys,
        dailyGoal: dailyGoal,
      );
    }

    final quranPacks = registry.listByType(PackType.quran);
    final translationPacks = registry.listByType(PackType.translation);
    final tafsirPacks = registry.listByType(PackType.tafsir);
    final wordsPacks = registry.listByType(PackType.words);
    final tajweedPacks = registry.listByType(PackType.tajweed);
    final hadithPacks = registry.listByType(PackType.hadith);
    final referencePacks = registry.listByType(PackType.reference);
    final activeWordsPack = wordsPacks.isNotEmpty ? wordsPacks.first : null;
    final activeTajweedPack =
        tajweedPacks.isNotEmpty ? tajweedPacks.first : null;

    if (quranPacks.isEmpty) {
      return ReaderState(
        hasQuranPack: false,
        installedTranslations: translationPacks,
        installedTafsirs: tafsirPacks,
        mode: savedMode,
        display: display,
        bookmarkKeys: bookmarkKeys,
        dailyGoal: dailyGoal,
      );
    }

    final activeQuranPack = quranPacks.first;
    late final PackReader quranReader;
    try {
      quranReader = registry.openReader(activeQuranPack.packId);
    } on UnsupportedPackSchemaException catch (e) {
      return ReaderState(
        hasQuranPack: false,
        installedTranslations: translationPacks,
        installedTafsirs: tafsirPacks,
        mode: savedMode,
        display: display,
        bookmarkKeys: bookmarkKeys,
        dailyGoal: dailyGoal,
        errorMessage: e.toString(),
      );
    }

    final meta = quranReader.readMeta();
    final suras = quranReader.getSuras();
    final availablePages = quranReader.getAvailablePages();
    final availableScripts = quranReader.getAvailableScripts();
    final totalAyahCount = quranReader.getTotalAyahCount();

    final effectiveScript = availableScripts.contains(display.script)
        ? display.script
        : ArabicScriptOption.uthmani;
    final effectiveDisplay = display.copyWith(script: effectiveScript);

    final defaultTranslationId = _resolveDefaultTranslation(
      installed: translationPacks,
      rawSaved: settingsRepo?.getRaw(_keyDefaultTranslation),
    );
    final selectedTranslationIds = _resolveSelectedPacks(
      installed: translationPacks,
      rawSaved: settingsRepo?.getRaw(_keySelectedTranslations),
      fallbackFirstId: defaultTranslationId,
    );
    final selectedTafsirIds = _resolveSelectedPacks(
      installed: tafsirPacks,
      rawSaved: settingsRepo?.getRaw(_keySelectedTafsirs),
      fallbackFirstId: null,
    );

    final defaultSura = suras.isNotEmpty ? suras.first.sura : 1;
    var targetSura = int.tryParse(settingsRepo?.getRaw(_keyLastSura) ?? '') ??
        defaultSura;
    var targetAyah =
        int.tryParse(settingsRepo?.getRaw(_keyLastAyah) ?? '') ?? 1;

    ReadingTrack? activeTrack;
    var tracks = const <ReadingTrack>[];
    if (readingRepo != null) {
      activeTrack = readingRepo.ensureDefaultTrack(
        defaultTitle: 'Hatim 1',
        initialSura: targetSura,
        initialAyah: targetAyah,
      );
      tracks = readingRepo.listTracks();
      targetSura = activeTrack.currentSura;
      targetAyah = activeTrack.currentAyah;
    }

    var resolvedAyah = quranReader.getAyah(targetSura, targetAyah);
    if (resolvedAyah == null && suras.isNotEmpty) {
      final fallbackAyahs = quranReader.getAyahsBySura(suras.first.sura);
      if (fallbackAyahs.isNotEmpty) {
        resolvedAyah = fallbackAyahs.first;
      }
    }

    final currentSura = resolvedAyah?.sura ?? defaultSura;
    final currentAyah = resolvedAyah?.ayah ?? 1;
    final currentPage = resolvedAyah?.page ??
        (availablePages.isNotEmpty ? availablePages.first : 1);
    final currentJuz = resolvedAyah?.juz ?? 1;

    final currentSuraAyahs = quranReader.getAyahsBySura(currentSura);
    final currentSuraTranslations = _loadTranslationsForSura(
      sura: currentSura,
      selectedIds: selectedTranslationIds,
    );
    final currentSuraTafsirs = _loadTafsirsForSura(
      sura: currentSura,
      selectedIds: selectedTafsirIds,
    );
    final currentSuraWords = _loadWordsForSura(
      sura: currentSura,
      wordsPackId: activeWordsPack?.packId,
    );
    final currentSuraTajweed = _loadTajweedForSura(
      sura: currentSura,
      tajweedPackId: activeTajweedPack?.packId,
    );
    final currentSuraHadiths = _loadHadithsForSura(
      sura: currentSura,
      hadithPacks: hadithPacks,
    );
    final referenceTerms = _loadReferenceTerms(referencePacks);

    final bismillahText = _resolveBismillahText(meta, quranReader);

    return ReaderState(
      hasQuranPack: true,
      activeQuranPack: activeQuranPack,
      installedTranslations: translationPacks,
      selectedTranslationIds: selectedTranslationIds,
      defaultTranslationId: defaultTranslationId,
      installedTafsirs: tafsirPacks,
      selectedTafsirIds: selectedTafsirIds,
      activeWordsPack: activeWordsPack,
      activeTajweedPack: activeTajweedPack,
      availableScripts: availableScripts,
      suras: suras,
      availablePages: availablePages,
      totalAyahCount: totalAyahCount,
      bismillahText: bismillahText,
      mode: savedMode,
      currentSura: currentSura,
      currentAyah: currentAyah,
      currentPage: currentPage,
      currentJuz: currentJuz,
      currentSuraAyahs: currentSuraAyahs,
      currentSuraTranslations: currentSuraTranslations,
      currentSuraTafsirs: currentSuraTafsirs,
      currentSuraWords: currentSuraWords,
      currentSuraTajweed: currentSuraTajweed,
      currentSuraHadiths: currentSuraHadiths,
      referenceTerms: referenceTerms,
      installedHadiths: hadithPacks,
      installedReferences: referencePacks,
      bookmarkKeys: bookmarkKeys,
      tracks: tracks,
      activeTrack: activeTrack,
      dailyGoal: dailyGoal,
      display: effectiveDisplay,
    );
  }

  String? _resolveBismillahText(PackMeta meta, PackReader reader) {
    final fromMeta = meta.bismillahText?.trim();
    if (fromMeta != null && fromMeta.isNotEmpty) {
      return fromMeta;
    }
    final firstAyah = reader.getAyah(1, 1);
    return firstAyah?.textUthmani;
  }

  String? _resolveDefaultTranslation({
    required List<InstalledPack> installed,
    required String? rawSaved,
  }) {
    if (installed.isEmpty) return null;
    if (rawSaved != null &&
        installed.any((InstalledPack p) => p.packId == rawSaved)) {
      return rawSaved;
    }
    return installed.first.packId;
  }

  List<String> _resolveSelectedPacks({
    required List<InstalledPack> installed,
    required String? rawSaved,
    required String? fallbackFirstId,
  }) {
    final validIds = installed.map((InstalledPack p) => p.packId).toSet();
    if (rawSaved != null) {
      if (rawSaved.isEmpty) return const <String>[];
      final parsed = rawSaved
          .split(',')
          .where((String id) => validIds.contains(id))
          .toList(growable: false);
      if (parsed.isNotEmpty) return parsed;
    }
    if (fallbackFirstId != null && validIds.contains(fallbackFirstId)) {
      return <String>[fallbackFirstId];
    }
    return const <String>[];
  }

  PackReader? _openActiveQuranReader() {
    final pack = state.activeQuranPack;
    final registry = ref.read(packRegistryProvider);
    if (pack == null || registry == null) return null;
    return registry.openReader(pack.packId);
  }

  Map<String, Map<int, TranslationVerse>> _loadTranslationsForSura({
    required int sura,
    required List<String> selectedIds,
  }) {
    final registry = ref.read(packRegistryProvider);
    if (registry == null || selectedIds.isEmpty) {
      return const <String, Map<int, TranslationVerse>>{};
    }

    final result = <String, Map<int, TranslationVerse>>{};
    for (final packId in selectedIds) {
      try {
        final reader = registry.openReader(packId);
        final verses = reader.getTranslationBySura(sura);
        result[packId] = <int, TranslationVerse>{
          for (final v in verses) v.ayah: v,
        };
      } on Object {
        // Ignore broken or unsupported translation pack so Arabic reading works.
      }
    }
    return result;
  }

  Map<String, List<TafsirBlock>> _loadTafsirsForSura({
    required int sura,
    required List<String> selectedIds,
  }) {
    final registry = ref.read(packRegistryProvider);
    if (registry == null || selectedIds.isEmpty) {
      return const <String, List<TafsirBlock>>{};
    }

    final result = <String, List<TafsirBlock>>{};
    for (final packId in selectedIds) {
      try {
        final reader = registry.openReader(packId);
        result[packId] = reader.getTafsirBySura(sura);
      } on Object {
        // Ignore broken or unsupported tafsir pack.
      }
    }
    return result;
  }

  Map<int, List<WordRecord>> _loadWordsForSura({
    required int sura,
    required String? wordsPackId,
  }) {
    final registry = ref.read(packRegistryProvider);
    if (registry == null || wordsPackId == null) {
      return const <int, List<WordRecord>>{};
    }
    try {
      final words = registry.openReader(wordsPackId).getWordsBySura(sura);
      final map = <int, List<WordRecord>>{};
      for (final w in words) {
        map.putIfAbsent(w.ayah, () => <WordRecord>[]).add(w);
      }
      return map;
    } on Object {
      return const <int, List<WordRecord>>{};
    }
  }

  Map<int, List<HadithRecord>> _loadHadithsForSura({
    required int sura,
    required List<InstalledPack> hadithPacks,
  }) {
    if (hadithPacks.isEmpty) return const <int, List<HadithRecord>>{};
    final registry = ref.read(packRegistryProvider);
    if (registry == null) return const <int, List<HadithRecord>>{};
    final merged = <int, List<HadithRecord>>{};
    for (final pack in hadithPacks) {
      try {
        final reader = registry.openReader(pack.packId);
        final byAyah = reader.getHadithsBySura(
          sura,
          packTitle: pack.title,
          source: pack.source,
        );
        for (final entry in byAyah.entries) {
          merged
              .putIfAbsent(entry.key, () => <HadithRecord>[])
              .addAll(entry.value);
        }
      } on Object {
        // Ignore unreadable hadith pack cleanly.
      }
    }
    return merged;
  }

  List<ReferenceTermTarget> _loadReferenceTerms(
    List<InstalledPack> referencePacks,
  ) {
    if (referencePacks.isEmpty) return const <ReferenceTermTarget>[];
    final registry = ref.read(packRegistryProvider);
    if (registry == null) return const <ReferenceTermTarget>[];
    final terms = <ReferenceTermTarget>[];
    for (final pack in referencePacks) {
      try {
        final reader = registry.openReader(pack.packId);
        terms.addAll(reader.getReferenceTermTargets());
      } on Object {
        // Ignore unreadable reference pack cleanly.
      }
    }
    return terms;
  }

  Map<int, List<TajweedSpan>> _loadTajweedForSura({
    required int sura,
    required String? tajweedPackId,
  }) {
    final registry = ref.read(packRegistryProvider);
    if (registry == null || tajweedPackId == null) {
      return const <int, List<TajweedSpan>>{};
    }
    try {
      final spans = registry.openReader(tajweedPackId).getTajweedBySura(sura);
      final map = <int, List<TajweedSpan>>{};
      for (final s in spans) {
        map.putIfAbsent(s.ayah, () => <TajweedSpan>[]).add(s);
      }
      return map;
    } on Object {
      return const <int, List<TajweedSpan>>{};
    }
  }

  /// Queries all occurrences of [root] across the active `words` pack.
  List<WordRecord> loadRootOccurrences(String root) {
    final registry = ref.read(packRegistryProvider);
    final wordsPackId = state.activeWordsPack?.packId;
    if (registry == null || wordsPackId == null || root.trim().isEmpty) {
      return const <WordRecord>[];
    }
    try {
      return registry.openReader(wordsPackId).getWordsByRoot(root.trim());
    } on Object {
      return const <WordRecord>[];
    }
  }

  List<AyahRecord> loadAyahsForPage(int page) {
    final reader = _openActiveQuranReader();
    if (reader == null) return const <AyahRecord>[];
    return reader.getAyahsByPage(page);
  }

  List<PageSummary> loadPageSummaries() {
    final reader = _openActiveQuranReader();
    if (reader == null) return const <PageSummary>[];
    return reader.getPageSummaries();
  }

  List<JuzStart> loadJuzStarts() {
    final reader = _openActiveQuranReader();
    if (reader == null) return const <JuzStart>[];
    return reader.getJuzStarts();
  }

  List<HizbStart> loadHizbStarts() {
    final reader = _openActiveQuranReader();
    if (reader == null) return const <HizbStart>[];
    return reader.getHizbStarts();
  }

  /// Resolves a `{{fn:ID}}` footnote from [packId] (or falls back to ayah footnotes).
  FootnoteRecord? resolveFootnote({
    required String packId,
    required int sura,
    required int ayah,
    required String footnoteId,
  }) {
    final registry = ref.read(packRegistryProvider);
    if (registry == null) return null;
    try {
      final reader = registry.openReader(packId);
      final direct = reader.getFootnoteById(footnoteId);
      if (direct != null) return direct;
      final byAyah = reader.getFootnotesByAyah(sura, ayah);
      for (final fn in byAyah) {
        if (fn.id == footnoteId) return fn;
      }
      return byAyah.isNotEmpty ? byAyah.first : null;
    } on Object {
      return null;
    }
  }

  /// Loads ayahs and default translation for a `[[sura:start-end]]` preview.
  List<CrossRefAyahPreview> loadCrossRefPreview({
    required int sura,
    required int startAyah,
    required int endAyah,
  }) {
    final quranReader = _openActiveQuranReader();
    if (quranReader == null) return const <CrossRefAyahPreview>[];

    final ayahs = quranReader.getAyahRange(sura, startAyah, endAyah);
    final registry = ref.read(packRegistryProvider);
    PackReader? trReader;
    final trPackId = state.defaultTranslationId ??
        (state.selectedTranslationIds.isNotEmpty
            ? state.selectedTranslationIds.first
            : null);
    if (registry != null && trPackId != null) {
      try {
        trReader = registry.openReader(trPackId);
      } on Object {
        trReader = null;
      }
    }

    return ayahs
        .map(
          (AyahRecord a) => CrossRefAyahPreview(
            ayah: a,
            translationText: trReader?.getTranslationVerse(a.sura, a.ayah)?.text,
          ),
        )
        .toList(growable: false);
  }

  /// Loads ALL installed translations for a single `(sura, ayah)` in user order.
  List<TranslationComparisonEntry> loadAllTranslationsForAyah(
    int sura,
    int ayah,
  ) {
    final registry = ref.read(packRegistryProvider);
    if (registry == null) return const <TranslationComparisonEntry>[];

    final entries = <TranslationComparisonEntry>[];
    for (final pack in state.installedTranslations) {
      TranslationVerse? verse;
      try {
        verse = registry.openReader(pack.packId).getTranslationVerse(sura, ayah);
      } on Object {
        verse = null;
      }
      entries.add(TranslationComparisonEntry(pack: pack, verse: verse));
    }
    return entries;
  }

  void setMode(ReaderMode newMode) {
    if (state.mode == newMode) return;
    final settingsRepo = ref.read(userSettingsRepositoryProvider);
    settingsRepo?.setRaw(_keyMode, newMode.name);

    final readingRepo = ref.read(readingRepositoryProvider);
    final activeTrack = state.activeTrack;
    if (readingRepo != null && activeTrack != null) {
      readingRepo.updateTrackPosition(
        trackId: activeTrack.id,
        sura: state.currentSura,
        ayah: state.currentAyah,
        mode: newMode.name,
      );
    }

    state = state.copyWith(
      mode: newMode,
      clearSelectedAyah: true,
      scrollRequestId: state.scrollRequestId + 1,
    );
  }

  void goToAyah(
    int sura,
    int ayah, {
    bool recordProgress = false,
  }) {
    final reader = _openActiveQuranReader();
    if (reader == null) return;

    var target = reader.getAyah(sura, ayah);
    final suraAyahs = reader.getAyahsBySura(sura);
    if (target == null && suraAyahs.isNotEmpty) {
      target = suraAyahs.first;
    }
    if (target == null) return;

    final suraChanged = target.sura != state.currentSura;
    final translations = !suraChanged && state.currentSuraTranslations.isNotEmpty
        ? state.currentSuraTranslations
        : _loadTranslationsForSura(
            sura: target.sura,
            selectedIds: state.selectedTranslationIds,
          );
    final tafsirs = !suraChanged && state.currentSuraTafsirs.isNotEmpty
        ? state.currentSuraTafsirs
        : _loadTafsirsForSura(
            sura: target.sura,
            selectedIds: state.selectedTafsirIds,
          );
    final words = !suraChanged && state.currentSuraWords.isNotEmpty
        ? state.currentSuraWords
        : _loadWordsForSura(
            sura: target.sura,
            wordsPackId: state.activeWordsPack?.packId,
          );
    final tajweed = !suraChanged && state.currentSuraTajweed.isNotEmpty
        ? state.currentSuraTajweed
        : _loadTajweedForSura(
            sura: target.sura,
            tajweedPackId: state.activeTajweedPack?.packId,
          );
    final hadiths = !suraChanged && state.currentSuraHadiths.isNotEmpty
        ? state.currentSuraHadiths
        : _loadHadithsForSura(
            sura: target.sura,
            hadithPacks: state.installedHadiths,
          );

    _persistPosition(
      sura: target.sura,
      ayah: target.ayah,
      page: target.page,
      juz: target.juz,
      recordProgress: recordProgress,
    );

    final readingRepo = ref.read(readingRepositoryProvider);
    state = state.copyWith(
      currentSura: target.sura,
      currentAyah: target.ayah,
      currentPage: target.page,
      currentJuz: target.juz,
      currentSuraAyahs: suraAyahs,
      currentSuraTranslations: translations,
      currentSuraTafsirs: tafsirs,
      currentSuraWords: words,
      currentSuraTajweed: tajweed,
      currentSuraHadiths: hadiths,
      clearSelectedAyah: true,
      tracks: readingRepo?.listTracks() ?? state.tracks,
      activeTrack: readingRepo?.getActiveTrack() ?? state.activeTrack,
      dailyGoal: readingRepo?.getDailyGoalProgress() ?? state.dailyGoal,
      scrollRequestId: state.scrollRequestId + 1,
    );
  }

  void goToPage(int page, {bool recordProgress = true}) {
    final reader = _openActiveQuranReader();
    if (reader == null) return;

    final pageAyahs = reader.getAyahsByPage(page);
    if (pageAyahs.isEmpty) return;

    final first = pageAyahs.first;
    final suraChanged = first.sura != state.currentSura;
    final suraAyahs = suraChanged
        ? reader.getAyahsBySura(first.sura)
        : state.currentSuraAyahs;
    final translations = suraChanged
        ? _loadTranslationsForSura(
            sura: first.sura,
            selectedIds: state.selectedTranslationIds,
          )
        : state.currentSuraTranslations;
    final tafsirs = suraChanged
        ? _loadTafsirsForSura(
            sura: first.sura,
            selectedIds: state.selectedTafsirIds,
          )
        : state.currentSuraTafsirs;
    final words = suraChanged
        ? _loadWordsForSura(
            sura: first.sura,
            wordsPackId: state.activeWordsPack?.packId,
          )
        : state.currentSuraWords;
    final tajweed = suraChanged
        ? _loadTajweedForSura(
            sura: first.sura,
            tajweedPackId: state.activeTajweedPack?.packId,
          )
        : state.currentSuraTajweed;
    final hadiths = suraChanged
        ? _loadHadithsForSura(
            sura: first.sura,
            hadithPacks: state.installedHadiths,
          )
        : state.currentSuraHadiths;

    _persistPosition(
      sura: first.sura,
      ayah: first.ayah,
      page: page,
      juz: first.juz,
      recordProgress: recordProgress,
    );

    final readingRepo = ref.read(readingRepositoryProvider);
    state = state.copyWith(
      currentSura: first.sura,
      currentAyah: first.ayah,
      currentPage: page,
      currentJuz: first.juz,
      currentSuraAyahs: suraAyahs,
      currentSuraTranslations: translations,
      currentSuraTafsirs: tafsirs,
      currentSuraWords: words,
      currentSuraTajweed: tajweed,
      currentSuraHadiths: hadiths,
      clearSelectedAyah: true,
      tracks: readingRepo?.listTracks() ?? state.tracks,
      activeTrack: readingRepo?.getActiveTrack() ?? state.activeTrack,
      dailyGoal: readingRepo?.getDailyGoalProgress() ?? state.dailyGoal,
      scrollRequestId: state.scrollRequestId + 1,
    );
  }

  void goToNextSura() {
    if (state.suras.isEmpty) return;
    final idx = state.suras.indexWhere(
      (SuraInfo s) => s.sura == state.currentSura,
    );
    if (idx < 0 || idx + 1 >= state.suras.length) return;
    goToAyah(state.suras[idx + 1].sura, 1);
  }

  void goToPreviousSura() {
    if (state.suras.isEmpty) return;
    final idx = state.suras.indexWhere(
      (SuraInfo s) => s.sura == state.currentSura,
    );
    if (idx <= 0) return;
    goToAyah(state.suras[idx - 1].sura, 1);
  }

  void selectAyah(AyahRecord ayah) {
    final target = AyahRef(
      sura: ayah.sura,
      ayah: ayah.ayah,
      page: ayah.page,
      juz: ayah.juz,
    );

    if (state.selectedAyah == target) {
      state = state.copyWith(clearSelectedAyah: true);
      return;
    }

    _persistPosition(
      sura: ayah.sura,
      ayah: ayah.ayah,
      page: ayah.page,
      juz: ayah.juz,
      recordProgress: true,
    );

    final readingRepo = ref.read(readingRepositoryProvider);
    state = state.copyWith(
      currentSura: ayah.sura,
      currentAyah: ayah.ayah,
      currentPage: ayah.page,
      currentJuz: ayah.juz,
      selectedAyah: target,
      tracks: readingRepo?.listTracks() ?? state.tracks,
      activeTrack: readingRepo?.getActiveTrack() ?? state.activeTrack,
      dailyGoal: readingRepo?.getDailyGoalProgress() ?? state.dailyGoal,
    );
  }

  void clearSelection() {
    if (state.selectedAyah == null) return;
    state = state.copyWith(clearSelectedAyah: true);
  }

  void _persistPosition({
    required int sura,
    required int ayah,
    required int page,
    required int juz,
    required bool recordProgress,
  }) {
    final settingsRepo = ref.read(userSettingsRepositoryProvider);
    settingsRepo?.setRaw(_keyLastSura, '$sura');
    settingsRepo?.setRaw(_keyLastAyah, '$ayah');

    final readingRepo = ref.read(readingRepositoryProvider);
    final activeTrack = state.activeTrack;
    if (readingRepo == null || activeTrack == null) return;

    if (recordProgress) {
      readingRepo.markAyahRead(
        trackId: activeTrack.id,
        sura: sura,
        ayah: ayah,
        page: page,
        juz: juz,
      );
    } else {
      readingRepo.updateTrackPosition(
        trackId: activeTrack.id,
        sura: sura,
        ayah: ayah,
      );
    }
  }

  // --- Display preferences ---

  void setArabicFont(ArabicFontFamily family) {
    ref.read(userSettingsRepositoryProvider)?.setRaw(_keyFont, family.name);
    state = state.copyWith(display: state.display.copyWith(fontFamily: family));
  }

  void setArabicScript(ArabicScriptOption script) {
    if (!state.availableScripts.contains(script)) return;
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keyScript, script.wireValue);
    state = state.copyWith(display: state.display.copyWith(script: script));
  }

  void setShowHarakat(bool show) {
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keyHarakat, show ? 'true' : 'false');
    state = state.copyWith(display: state.display.copyWith(showHarakat: show));
  }

  void setShowPauseMarks(bool show) {
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keyPauseMarks, show ? 'true' : 'false');
    state =
        state.copyWith(display: state.display.copyWith(showPauseMarks: show));
  }

  void setArabicFontSize(double size) {
    final clamped = size.clamp(18.0, 44.0);
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keyArabicSize, clamped.toStringAsFixed(1));
    state = state.copyWith(
      display: state.display.copyWith(arabicFontSize: clamped),
    );
  }

  void setTranslationFontSize(double size) {
    final clamped = size.clamp(13.0, 26.0);
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keyTransSize, clamped.toStringAsFixed(1));
    state = state.copyWith(
      display: state.display.copyWith(translationFontSize: clamped),
    );
  }

  void setShowWordByWord(bool show) {
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keyShowWordByWord, show ? 'true' : 'false');
    state = state.copyWith(
      display: state.display.copyWith(showWordByWord: show),
    );
  }

  void setShowTransliteration(bool show) {
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keyShowTransliteration, show ? 'true' : 'false');
    state = state.copyWith(
      display: state.display.copyWith(showTransliteration: show),
    );
  }

  void setShowTajweed(bool show) {
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keyShowTajweed, show ? 'true' : 'false');
    state = state.copyWith(
      display: state.display.copyWith(showTajweed: show),
    );
  }

  // --- Multi-translation & Multi-tafsir source management ---

  void toggleTranslationPack(String packId) {
    final updated = List<String>.from(state.selectedTranslationIds);
    if (updated.contains(packId)) {
      updated.remove(packId);
    } else {
      updated.add(packId);
    }
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keySelectedTranslations, updated.join(','));

    final translations = _loadTranslationsForSura(
      sura: state.currentSura,
      selectedIds: updated,
    );
    state = state.copyWith(
      selectedTranslationIds: updated,
      currentSuraTranslations: translations,
    );
  }

  void setDefaultTranslation(String packId) {
    if (!state.installedTranslations.any(
      (InstalledPack p) => p.packId == packId,
    )) {
      return;
    }
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keyDefaultTranslation, packId);
    state = state.copyWith(defaultTranslationId: packId);
  }

  void toggleTafsirPack(String packId) {
    final updated = List<String>.from(state.selectedTafsirIds);
    if (updated.contains(packId)) {
      updated.remove(packId);
    } else {
      updated.add(packId);
    }
    ref
        .read(userSettingsRepositoryProvider)
        ?.setRaw(_keySelectedTafsirs, updated.join(','));

    final tafsirs = _loadTafsirsForSura(
      sura: state.currentSura,
      selectedIds: updated,
    );
    state = state.copyWith(
      selectedTafsirIds: updated,
      currentSuraTafsirs: tafsirs,
    );
  }

  void reorderTranslations(int oldIndex, int newIndex) {
    final list = List<InstalledPack>.from(state.installedTranslations);
    if (oldIndex < 0 || oldIndex >= list.length) return;
    var target = newIndex;
    if (target > oldIndex) target -= 1;
    if (target < 0 || target >= list.length) return;

    final moved = list.removeAt(oldIndex);
    list.insert(target, moved);

    ref.read(packRegistryProvider)?.updateSortOrders(
          list.map((InstalledPack p) => p.packId).toList(growable: false),
        );
    state = state.copyWith(installedTranslations: list);
  }

  void reorderTafsirs(int oldIndex, int newIndex) {
    final list = List<InstalledPack>.from(state.installedTafsirs);
    if (oldIndex < 0 || oldIndex >= list.length) return;
    var target = newIndex;
    if (target > oldIndex) target -= 1;
    if (target < 0 || target >= list.length) return;

    final moved = list.removeAt(oldIndex);
    list.insert(target, moved);

    ref.read(packRegistryProvider)?.updateSortOrders(
          list.map((InstalledPack p) => p.packId).toList(growable: false),
        );
    state = state.copyWith(installedTafsirs: list);
  }

  // --- Zen mode & Keep Screen On ---

  void toggleZenMode([bool? enabled]) {
    final next = enabled ?? !state.isZenMode;
    state = state.copyWith(
      isZenMode: next,
      clearSelectedAyah: next,
    );
  }

  void syncKeepScreenOn({required bool isReaderVisible}) {
    final keepOn = ref.read(appSettingsProvider).keepScreenOn;
    unawaited(
      ref
          .read(keepScreenOnServiceProvider)
          .setEnabled(isReaderVisible && keepOn),
    );
  }

  // --- Bookmarks ---

  bool toggleBookmarkForAyah(AyahRef refAyah, {required String title}) {
    final readingRepo = ref.read(readingRepositoryProvider);
    if (readingRepo == null) return false;
    final added = readingRepo.toggleBookmark(
      sura: refAyah.sura,
      ayah: refAyah.ayah,
      title: title,
    );
    state = state.copyWith(bookmarkKeys: readingRepo.listBookmarkKeys());
    return added;
  }

  // --- Multi-track (concurrent hatim) & daily target ---

  void createReadingTrack({
    required String title,
    int? targetDays,
  }) {
    final readingRepo = ref.read(readingRepositoryProvider);
    if (readingRepo == null || title.trim().isEmpty) return;

    final created = readingRepo.createTrack(
      title: title.trim(),
      mode: state.mode.name,
      targetDays: targetDays,
      startSura: state.currentSura,
      startAyah: state.currentAyah,
      activate: true,
    );

    state = state.copyWith(
      tracks: readingRepo.listTracks(),
      activeTrack: created,
    );
  }

  void switchTrack(String trackId) {
    final readingRepo = ref.read(readingRepositoryProvider);
    if (readingRepo == null) return;
    readingRepo.setActiveTrack(trackId);
    final active = readingRepo.getActiveTrack();
    state = state.copyWith(
      tracks: readingRepo.listTracks(),
      activeTrack: active,
    );
    if (active != null && state.hasQuranPack) {
      goToAyah(active.currentSura, active.currentAyah);
    }
  }

  void deleteTrack(String trackId) {
    final readingRepo = ref.read(readingRepositoryProvider);
    if (readingRepo == null) return;
    readingRepo.deleteTrack(trackId);
    final active = readingRepo.getActiveTrack();
    state = state.copyWith(
      tracks: readingRepo.listTracks(),
      activeTrack: active,
      clearActiveTrack: active == null,
    );
    if (active != null && state.hasQuranPack) {
      goToAyah(active.currentSura, active.currentAyah);
    }
  }

  void setDailyTargetAyahs(int target) {
    final readingRepo = ref.read(readingRepositoryProvider);
    if (readingRepo == null) return;
    readingRepo.setDailyTargetAyahs(target);
    state = state.copyWith(dailyGoal: readingRepo.getDailyGoalProgress());
  }

  String buildShareText(AyahRef ayahRef, {required String languageCode}) {
    final reader = _openActiveQuranReader();
    final ayah = reader?.getAyah(ayahRef.sura, ayahRef.ayah);
    if (ayah == null) return ayahRef.key;

    final suraInfo = reader?.getSura(ayahRef.sura);
    final suraTitle = suraInfo?.localizedName(languageCode) ?? '${ayah.sura}';
    final formattedArabic = ArabicDisplayFormatter.formatAyahText(
      ayah: ayah,
      script: state.display.script,
      showHarakat: state.display.showHarakat,
      showPauseMarks: state.display.showPauseMarks,
    );

    final buffer = StringBuffer()..writeln(formattedArabic);

    final registry = ref.read(packRegistryProvider);
    if (registry != null) {
      for (final pack in state.orderedSelectedTranslations) {
        try {
          final trReader = registry.openReader(pack.packId);
          final verse = trReader.getTranslationVerse(ayah.sura, ayah.ayah);
          if (verse != null) {
            buffer
              ..writeln()
              ..writeln(verse.text);
          }
        } on Object {
          // Skip unavailable translation pack.
        }
      }
    }

    buffer
      ..writeln()
      ..write('— $suraTitle ${ayah.sura}:${ayah.ayah}');

    return buffer.toString();
  }
}

final NotifierProvider<ReaderController, ReaderState> readerProvider =
    NotifierProvider<ReaderController, ReaderState>(ReaderController.new);
