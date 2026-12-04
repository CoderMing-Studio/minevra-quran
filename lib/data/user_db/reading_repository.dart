import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart';

@immutable
class ReadingTrack {
  const ReadingTrack({
    required this.id,
    required this.title,
    required this.mode,
    required this.startSura,
    required this.startAyah,
    required this.currentSura,
    required this.currentAyah,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.targetDays,
    this.completedCount = 0,
  });

  final String id;
  final String title;
  final String mode;
  final int? targetDays;
  final int startSura;
  final int startAyah;
  final int currentSura;
  final int currentAyah;
  final bool isActive;
  final int createdAt;
  final int updatedAt;
  final int completedCount;

  double progressRatio(int totalAyahs) {
    if (totalAyahs <= 0) return 0;
    final ratio = completedCount / totalAyahs;
    return ratio.clamp(0.0, 1.0);
  }
}

@immutable
class BookmarkItem {
  const BookmarkItem({
    required this.id,
    required this.title,
    required this.sura,
    required this.ayah,
    required this.createdAt,
    required this.updatedAt,
    this.note,
  });

  final String id;
  final String title;
  final int sura;
  final int ayah;
  final String? note;
  final int createdAt;
  final int updatedAt;
}

@immutable
class RecentNoteSummary {
  const RecentNoteSummary({
    required this.id,
    required this.sura,
    required this.startAyah,
    required this.endAyah,
    required this.bodyMd,
    required this.updatedAt,
    this.title,
  });

  final String id;
  final int sura;
  final int startAyah;
  final int endAyah;
  final String? title;
  final String bodyMd;
  final int updatedAt;
}

@immutable
class DailyGoalProgress {
  const DailyGoalProgress({
    required this.dayKey,
    required this.ayahsReadToday,
    required this.dailyTargetAyahs,
  });

  final String dayKey;
  final int ayahsReadToday;
  final int dailyTargetAyahs;

  double get ratio {
    if (dailyTargetAyahs <= 0) return 0;
    return (ayahsReadToday / dailyTargetAyahs).clamp(0.0, 1.0);
  }
}

/// Manages reading tracks (concurrent hatim streams), reading progress,
/// bookmarks, history, daily reading goals, and recent note previews in `user.db`.
class ReadingRepository {
  const ReadingRepository(this._db);

  final Database _db;

  static const String _keyDailyTarget = 'reading.daily_target_ayahs';
  static const int defaultDailyTargetAyahs = 20;

  static String formatDayKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // --- Tracks (concurrent hatim / reading streams) ---

  List<ReadingTrack> listTracks() {
    final rows = _db.select(
      '''
      SELECT t.id, t.title, t.mode, t.target_days, t.start_sura, t.start_ayah,
             t.current_sura, t.current_ayah, t.is_active, t.created_at, t.updated_at,
             (SELECT COUNT(*) FROM reading_progress rp WHERE rp.track_id = t.id) AS completed_count
      FROM tracks t
      ORDER BY t.is_active DESC, t.updated_at DESC
      ''',
    );
    return rows.map(_mapTrack).toList(growable: false);
  }

  ReadingTrack? getActiveTrack() {
    final tracks = listTracks();
    if (tracks.isEmpty) return null;
    for (final track in tracks) {
      if (track.isActive) return track;
    }
    return tracks.first;
  }

  ReadingTrack ensureDefaultTrack({
    required String defaultTitle,
    int initialSura = 1,
    int initialAyah = 1,
  }) {
    final existing = getActiveTrack();
    if (existing != null) return existing;
    return createTrack(
      title: defaultTitle,
      mode: 'stream',
      startSura: initialSura,
      startAyah: initialAyah,
      activate: true,
    );
  }

  ReadingTrack createTrack({
    required String title,
    String mode = 'stream',
    int? targetDays,
    int startSura = 1,
    int startAyah = 1,
    bool activate = true,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'track_${now}_${title.hashCode.abs()}';

    if (activate) {
      _db.execute('UPDATE tracks SET is_active = 0');
    }

    _db.execute(
      '''
      INSERT INTO tracks(
        id, title, mode, target_days, start_sura, start_ayah,
        current_sura, current_ayah, is_active, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      <Object?>[
        id,
        title.trim(),
        mode,
        targetDays,
        startSura,
        startAyah,
        startSura,
        startAyah,
        activate ? 1 : 0,
        now,
        now,
      ],
    );

    return ReadingTrack(
      id: id,
      title: title.trim(),
      mode: mode,
      targetDays: targetDays,
      startSura: startSura,
      startAyah: startAyah,
      currentSura: startSura,
      currentAyah: startAyah,
      isActive: activate,
      createdAt: now,
      updatedAt: now,
      completedCount: 0,
    );
  }

  void setActiveTrack(String trackId) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _db.execute('UPDATE tracks SET is_active = 0');
    _db.execute(
      'UPDATE tracks SET is_active = 1, updated_at = ? WHERE id = ?',
      <Object?>[now, trackId],
    );
  }

  void updateTrackPosition({
    required String trackId,
    required int sura,
    required int ayah,
    String? mode,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (mode != null) {
      _db.execute(
        '''
        UPDATE tracks
        SET current_sura = ?, current_ayah = ?, mode = ?, updated_at = ?
        WHERE id = ?
        ''',
        <Object?>[sura, ayah, mode, now, trackId],
      );
    } else {
      _db.execute(
        '''
        UPDATE tracks
        SET current_sura = ?, current_ayah = ?, updated_at = ?
        WHERE id = ?
        ''',
        <Object?>[sura, ayah, now, trackId],
      );
    }
  }

  void deleteTrack(String trackId) {
    _db.execute('DELETE FROM tracks WHERE id = ?', <Object?>[trackId]);
    final remaining = listTracks();
    if (remaining.isNotEmpty && !remaining.any((ReadingTrack t) => t.isActive)) {
      setActiveTrack(remaining.first.id);
    }
  }

  /// Marks `(sura, ayah)` as read for [trackId] and increments today's stats
  /// only if this ayah was not already recorded in [trackId].
  void markAyahRead({
    required String trackId,
    required int sura,
    required int ayah,
    int? page,
    int? juz,
    DateTime? nowOverride,
  }) {
    final nowDate = nowOverride ?? DateTime.now();
    final nowMs = nowDate.millisecondsSinceEpoch;

    final existing = _db.select(
      'SELECT 1 FROM reading_progress WHERE track_id = ? AND sura = ? AND ayah = ? LIMIT 1',
      <Object?>[trackId, sura, ayah],
    );

    if (existing.isEmpty) {
      _db.execute(
        '''
        INSERT INTO reading_progress(track_id, sura, ayah, page, juz, completed_at)
        VALUES (?, ?, ?, ?, ?, ?)
        ''',
        <Object?>[trackId, sura, ayah, page, juz, nowMs],
      );
      _incrementDailyAyahsRead(formatDayKey(nowDate), 1, nowMs);
    }

    updateTrackPosition(trackId: trackId, sura: sura, ayah: ayah);
    recordHistory(sura: sura, ayah: ayah, page: page, timestampMs: nowMs);
  }

  void recordHistory({
    required int sura,
    required int ayah,
    int? page,
    int? timestampMs,
  }) {
    final nowMs = timestampMs ?? DateTime.now().millisecondsSinceEpoch;
    _db.execute(
      'INSERT INTO history(sura, ayah, page, visited_at) VALUES (?, ?, ?, ?)',
      <Object?>[sura, ayah, page, nowMs],
    );
  }

  // --- Daily reading goal & stats ---

  int getDailyTargetAyahs() {
    final rows = _db.select(
      'SELECT value FROM settings WHERE key = ? LIMIT 1',
      <Object?>[_keyDailyTarget],
    );
    if (rows.isEmpty) return defaultDailyTargetAyahs;
    return int.tryParse(rows.first['value'] as String) ??
        defaultDailyTargetAyahs;
  }

  void setDailyTargetAyahs(int target) {
    final clamped = target.clamp(1, 1000);
    final now = DateTime.now().millisecondsSinceEpoch;
    _db.execute(
      '''
      INSERT INTO settings(key, value, updated_at)
      VALUES (?, ?, ?)
      ON CONFLICT(key) DO UPDATE SET
        value = excluded.value,
        updated_at = excluded.updated_at
      ''',
      <Object?>[_keyDailyTarget, '$clamped', now],
    );
  }

  DailyGoalProgress getDailyGoalProgress({DateTime? date}) {
    final dayKey = formatDayKey(date ?? DateTime.now());
    final rows = _db.select(
      'SELECT ayahs_read FROM stats_daily WHERE day = ? LIMIT 1',
      <Object?>[dayKey],
    );
    final read = rows.isEmpty ? 0 : rows.first['ayahs_read'] as int;
    return DailyGoalProgress(
      dayKey: dayKey,
      ayahsReadToday: read,
      dailyTargetAyahs: getDailyTargetAyahs(),
    );
  }

  void _incrementDailyAyahsRead(String dayKey, int delta, int nowMs) {
    _db.execute(
      '''
      INSERT INTO stats_daily(day, ayahs_read, seconds_spent, notes_created, updated_at)
      VALUES (?, ?, 0, 0, ?)
      ON CONFLICT(day) DO UPDATE SET
        ayahs_read = stats_daily.ayahs_read + excluded.ayahs_read,
        updated_at = excluded.updated_at
      ''',
      <Object?>[dayKey, delta, nowMs],
    );
  }

  // --- Bookmarks ---

  bool isBookmarked(int sura, int ayah) {
    final rows = _db.select(
      'SELECT 1 FROM bookmarks WHERE sura = ? AND ayah = ? LIMIT 1',
      <Object?>[sura, ayah],
    );
    return rows.isNotEmpty;
  }

  Set<String> listBookmarkKeys() {
    final rows = _db.select('SELECT sura, ayah FROM bookmarks');
    return rows
        .map((Row r) => '${r['sura'] as int}:${r['ayah'] as int}')
        .toSet();
  }

  /// Toggles bookmark for `(sura, ayah)` and returns the new bookmarked state.
  bool toggleBookmark({
    required int sura,
    required int ayah,
    required String title,
  }) {
    final existing = _db.select(
      'SELECT id FROM bookmarks WHERE sura = ? AND ayah = ? LIMIT 1',
      <Object?>[sura, ayah],
    );
    if (existing.isNotEmpty) {
      _db.execute(
        'DELETE FROM bookmarks WHERE sura = ? AND ayah = ?',
        <Object?>[sura, ayah],
      );
      return false;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'bm_${sura}_${ayah}_$now';
    _db.execute(
      '''
      INSERT INTO bookmarks(id, title, sura, ayah, note, created_at, updated_at)
      VALUES (?, ?, ?, ?, NULL, ?, ?)
      ''',
      <Object?>[id, title, sura, ayah, now, now],
    );
    return true;
  }

  List<BookmarkItem> listBookmarks({int limit = 50}) {
    final rows = _db.select(
      '''
      SELECT id, title, sura, ayah, note, created_at, updated_at
      FROM bookmarks
      ORDER BY updated_at DESC
      LIMIT ?
      ''',
      <Object?>[limit],
    );
    return rows
        .map(
          (Row r) => BookmarkItem(
            id: r['id'] as String,
            title: r['title'] as String,
            sura: r['sura'] as int,
            ayah: r['ayah'] as int,
            note: r['note'] as String?,
            createdAt: r['created_at'] as int,
            updatedAt: r['updated_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  // --- Recent notes preview for Today screen ---

  List<RecentNoteSummary> listRecentNotes({int limit = 3}) {
    final rows = _db.select(
      '''
      SELECT id, sura, start_ayah, end_ayah, title, body_md, updated_at
      FROM notes
      ORDER BY updated_at DESC
      LIMIT ?
      ''',
      <Object?>[limit],
    );
    return rows
        .map(
          (Row r) => RecentNoteSummary(
            id: r['id'] as String,
            sura: r['sura'] as int,
            startAyah: r['start_ayah'] as int,
            endAyah: r['end_ayah'] as int,
            title: r['title'] as String?,
            bodyMd: r['body_md'] as String,
            updatedAt: r['updated_at'] as int,
          ),
        )
        .toList(growable: false);
  }

  ReadingTrack _mapTrack(Row r) {
    return ReadingTrack(
      id: r['id'] as String,
      title: r['title'] as String,
      mode: r['mode'] as String,
      targetDays: r['target_days'] as int?,
      startSura: r['start_sura'] as int,
      startAyah: r['start_ayah'] as int,
      currentSura: r['current_sura'] as int,
      currentAyah: r['current_ayah'] as int,
      isActive: (r['is_active'] as int) == 1,
      createdAt: r['created_at'] as int,
      updatedAt: r['updated_at'] as int,
      completedCount: r['completed_count'] as int,
    );
  }
}
