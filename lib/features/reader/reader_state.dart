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
class ReaderDisplaySettings {
  const ReaderDisplaySettings({
    this.fontFamily = ArabicFontFamily.amiriQuran,
    this.script = ArabicScriptOption.uthmani,
    this.showHarakat = true,
    this.showPauseMarks = true,
    this.arabicFontSize = 28,
    this.translationFontSize = 16.5,
  });

  final ArabicFontFamily fontFamily;
  final ArabicScriptOption script;
  final bool showHarakat;
  final bool showPauseMarks;
  final double arabicFontSize;
  final double translationFontSize;

  ReaderDisplaySettings copyWith({
    ArabicFontFamily? fontFamily,
    ArabicScriptOption? script,
    bool? showHarakat,
    bool? showPauseMarks,
    double? arabicFontSize,
    double? translationFontSize,
  }) {
    return ReaderDisplaySettings(
      fontFamily: fontFamily ?? this.fontFamily,
      script: script ?? this.script,
      showHarakat: showHarakat ?? this.showHarakat,
      showPauseMarks: showPauseMarks ?? this.showPauseMarks,
      arabicFontSize: arabicFontSize ?? this.arabicFontSize,
      translationFontSize: translationFontSize ?? this.translationFontSize,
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

  ReaderState copyWith({
    bool? hasQuranPack,
    InstalledPack? activeQuranPack,
    bool clearActiveQuranPack = false,
    List<InstalledPack>? installedTranslations,
    List<String>? selectedTranslationIds,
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
  static const String _keyLastSura = 'reader.last_sura';
  static const String _keyLastAyah = 'reader.last_ayah';

  @override
  ReaderState build() {
    // Rebuild automatically whenever installed packs change in Library.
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
    if (quranPacks.isEmpty) {
      return ReaderState(
        hasQuranPack: false,
        installedTranslations: translationPacks,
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

    final selectedTranslationIds = _resolveSelectedTranslations(
      installed: translationPacks,
      rawSaved: settingsRepo?.getRaw(_keySelectedTranslations),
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

    // Clamp to an existing ayah inside the installed pack.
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

    final bismillahText = _resolveBismillahText(meta, quranReader);

    return ReaderState(
      hasQuranPack: true,
      activeQuranPack: activeQuranPack,
      installedTranslations: translationPacks,
      selectedTranslationIds: selectedTranslationIds,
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

  List<String> _resolveSelectedTranslations({
    required List<InstalledPack> installed,
    required String? rawSaved,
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
    if (installed.isEmpty) return const <String>[];
    return <String>[installed.first.packId];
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

  /// Queries all ayahs on [page] directly from the active `quran` pack.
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

  /// Switches between Verse Stream and Mushaf modes while preserving `(sura, ayah)`
  /// and `page` position.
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

  /// Jumps directly to `(sura, ayah)` and persists reading position.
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

    final translations = sura == state.currentSura &&
            state.currentSuraTranslations.isNotEmpty
        ? state.currentSuraTranslations
        : _loadTranslationsForSura(
            sura: target.sura,
            selectedIds: state.selectedTranslationIds,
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
      clearSelectedAyah: true,
      tracks: readingRepo?.listTracks() ?? state.tracks,
      activeTrack: readingRepo?.getActiveTrack() ?? state.activeTrack,
      dailyGoal: readingRepo?.getDailyGoalProgress() ?? state.dailyGoal,
      scrollRequestId: state.scrollRequestId + 1,
    );
  }

  /// Jumps to [page] in Mushaf or Verse Stream mode, syncing active sura/ayah.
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

  /// Selects an ayah (shows floating action pill) and auto-saves reading position.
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

  /// Updates the last-read position while scrolling without triggering scroll-to.
  void trackVisibleAyah(AyahRecord ayah) {
    if (state.currentSura == ayah.sura && state.currentAyah == ayah.ayah) {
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
      tracks: readingRepo?.listTracks() ?? state.tracks,
      activeTrack: readingRepo?.getActiveTrack() ?? state.activeTrack,
      dailyGoal: readingRepo?.getDailyGoalProgress() ?? state.dailyGoal,
    );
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

  /// Formats an ayah (Arabic + active translations) for clipboard or sharing.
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

    final buffer = StringBuffer()
      ..writeln(formattedArabic);

    final registry = ref.read(packRegistryProvider);
    if (registry != null) {
      for (final packId in state.selectedTranslationIds) {
        try {
          final trReader = registry.openReader(packId);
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
