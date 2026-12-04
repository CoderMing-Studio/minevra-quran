import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart';

/// Memorization lifecycle status stored in `memorization.status`.
enum MemorizationStatus {
  queued('queued'),
  learning('learning'),
  memorized('memorized');

  const MemorizationStatus(this.wireValue);

  final String wireValue;

  static MemorizationStatus fromWire(String? raw) {
    switch (raw) {
      case 'learning':
        return MemorizationStatus.learning;
      case 'memorized':
        return MemorizationStatus.memorized;
      case 'queued':
      case 'new':
      default:
        return MemorizationStatus.queued;
    }
  }
}

/// Self-assessment ratings used by the Leitner spaced-repetition scheduler.
enum ReviewRating {
  again,
  hard,
  good,
  easy,
}

/// Result of scheduling the next Leitner review interval.
@immutable
class LeitnerScheduleResult {
  const LeitnerScheduleResult({
    required this.box,
    required this.intervalDays,
    required this.repetitions,
    required this.easeFactor,
    required this.status,
    required this.nextReviewAt,
    required this.lastReviewedAt,
  });

  final int box;
  final int intervalDays;
  final int repetitions;
  final double easeFactor;
  final MemorizationStatus status;
  final int nextReviewAt;
  final int lastReviewedAt;
}

/// Deterministic 5-box Leitner spaced-repetition scheduler.
///
/// Box intervals:
/// - Box 1: 1 day
/// - Box 2: 3 days
/// - Box 3: 7 days
/// - Box 4: 14 days
/// - Box 5: 30 days
class LeitnerScheduler {
  const LeitnerScheduler._();

  static const int minBox = 1;
  static const int maxBox = 5;
  static const List<int> boxIntervalsDays = <int>[1, 3, 7, 14, 30];

  static int intervalForBox(int box) {
    final clamped = box.clamp(minBox, maxBox);
    return boxIntervalsDays[clamped - 1];
  }

  static LeitnerScheduleResult schedule({
    required int currentBox,
    required int currentRepetitions,
    required double currentEaseFactor,
    required ReviewRating rating,
    required DateTime now,
  }) {
    final safeBox = currentBox.clamp(minBox, maxBox);
    final int nextBox;
    final int nextReps;
    final double nextEase;
    final MemorizationStatus nextStatus;

    switch (rating) {
      case ReviewRating.again:
        nextBox = minBox;
        nextReps = 0;
        nextEase = math.max(1.3, currentEaseFactor - 0.2);
        nextStatus = MemorizationStatus.learning;
      case ReviewRating.hard:
        nextBox = safeBox;
        nextReps = currentRepetitions + 1;
        nextEase = math.max(1.3, currentEaseFactor - 0.05);
        nextStatus = nextBox >= 3
            ? MemorizationStatus.memorized
            : MemorizationStatus.learning;
      case ReviewRating.good:
        nextBox = math.min(maxBox, safeBox + 1);
        nextReps = currentRepetitions + 1;
        nextEase = currentEaseFactor;
        nextStatus = nextBox >= 3
            ? MemorizationStatus.memorized
            : MemorizationStatus.learning;
      case ReviewRating.easy:
        nextBox = math.min(maxBox, safeBox + 2);
        nextReps = currentRepetitions + 1;
        nextEase = math.min(3.0, currentEaseFactor + 0.1);
        nextStatus = MemorizationStatus.memorized;
    }

    final intervalDays = intervalForBox(nextBox);
    final reviewedMs = now.millisecondsSinceEpoch;
    final nextReviewMs =
        now.add(Duration(days: intervalDays)).millisecondsSinceEpoch;

    return LeitnerScheduleResult(
      box: nextBox,
      intervalDays: intervalDays,
      repetitions: nextReps,
      easeFactor: double.parse(nextEase.toStringAsFixed(2)),
      status: nextStatus,
      nextReviewAt: nextReviewMs,
      lastReviewedAt: reviewedMs,
    );
  }
}

/// Row representation of `memorization` in `user.db`.
@immutable
class MemorizationEntry {
  const MemorizationEntry({
    required this.sura,
    required this.ayah,
    required this.status,
    required this.box,
    required this.easeFactor,
    required this.intervalDays,
    required this.repetitions,
    required this.targetRepetitions,
    required this.completedRepetitions,
    required this.updatedAt,
    this.nextReviewAt,
    this.lastReviewedAt,
  });

  final int sura;
  final int ayah;
  final MemorizationStatus status;
  final int box;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final int targetRepetitions;
  final int completedRepetitions;
  final int? nextReviewAt;
  final int? lastReviewedAt;
  final int updatedAt;

  String get refKey => '$sura:$ayah';

  bool isDue(DateTime now) {
    if (nextReviewAt == null) return true;
    return nextReviewAt! <= now.millisecondsSinceEpoch;
  }

  double get repetitionProgress {
    if (targetRepetitions <= 0) return 1.0;
    return (completedRepetitions / targetRepetitions).clamp(0.0, 1.0);
  }
}

/// Daily memorization target and overall Leitner progress summary.
@immutable
class MemorizationSummary {
  const MemorizationSummary({
    required this.dailyTargetAyahs,
    required this.reviewedToday,
    required this.memorizedToday,
    required this.repetitionsToday,
    required this.dueCount,
    required this.memorizedTotal,
    required this.queuedTotal,
    required this.boxCounts,
  });

  final int dailyTargetAyahs;
  final int reviewedToday;
  final int memorizedToday;
  final int repetitionsToday;
  final int dueCount;
  final int memorizedTotal;
  final int queuedTotal;
  final Map<int, int> boxCounts;

  static const MemorizationSummary empty = MemorizationSummary(
    dailyTargetAyahs: 3,
    reviewedToday: 0,
    memorizedToday: 0,
    repetitionsToday: 0,
    dueCount: 0,
    memorizedTotal: 0,
    queuedTotal: 0,
    boxCounts: <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
  );

  int get totalTracked => memorizedTotal + queuedTotal;

  double get dailyProgress {
    if (dailyTargetAyahs <= 0) return 0.0;
    return (reviewedToday / dailyTargetAyahs).clamp(0.0, 1.0);
  }
}

/// Persists silent memorization queue, repetition counts, Leitner schedule,
/// and daily memorization progress in `user.db`.
class MemorizationRepository {
  const MemorizationRepository(this._db);

  final Database _db;

  static const String dailyTargetSettingKey = 'memorize.daily_target';
  static const int defaultDailyTarget = 3;
  static const int defaultTargetRepetitions = 5;

  static String dayKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  MemorizationEntry? getEntry(int sura, int ayah) {
    final rows = _db.select(
      '''
      SELECT sura, ayah, status, box, ease_factor, interval_days, repetitions,
             target_repetitions, completed_repetitions,
             next_review_at, last_reviewed_at, updated_at
      FROM memorization
      WHERE sura = ? AND ayah = ?
      LIMIT 1
      ''',
      <Object?>[sura, ayah],
    );
    if (rows.isEmpty) return null;
    return _mapRow(rows.first);
  }

  List<MemorizationEntry> listAll() {
    final rows = _db.select(
      '''
      SELECT sura, ayah, status, box, ease_factor, interval_days, repetitions,
             target_repetitions, completed_repetitions,
             next_review_at, last_reviewed_at, updated_at
      FROM memorization
      ORDER BY sura ASC, ayah ASC
      ''',
    );
    return rows.map(_mapRow).toList(growable: false);
  }

  List<MemorizationEntry> listQueue() {
    final rows = _db.select(
      '''
      SELECT sura, ayah, status, box, ease_factor, interval_days, repetitions,
             target_repetitions, completed_repetitions,
             next_review_at, last_reviewed_at, updated_at
      FROM memorization
      WHERE status != 'memorized'
      ORDER BY COALESCE(next_review_at, 0) ASC, sura ASC, ayah ASC
      ''',
    );
    return rows.map(_mapRow).toList(growable: false);
  }

  List<MemorizationEntry> listMemorized() {
    final rows = _db.select(
      '''
      SELECT sura, ayah, status, box, ease_factor, interval_days, repetitions,
             target_repetitions, completed_repetitions,
             next_review_at, last_reviewed_at, updated_at
      FROM memorization
      WHERE status = 'memorized'
      ORDER BY sura ASC, ayah ASC
      ''',
    );
    return rows.map(_mapRow).toList(growable: false);
  }

  List<MemorizationEntry> listDue({DateTime? now}) {
    final timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final rows = _db.select(
      '''
      SELECT sura, ayah, status, box, ease_factor, interval_days, repetitions,
             target_repetitions, completed_repetitions,
             next_review_at, last_reviewed_at, updated_at
      FROM memorization
      WHERE next_review_at IS NULL OR next_review_at <= ?
      ORDER BY COALESCE(next_review_at, 0) ASC, sura ASC, ayah ASC
      ''',
      <Object?>[timestamp],
    );
    return rows.map(_mapRow).toList(growable: false);
  }

  /// Adds an inclusive ayah range `[startAyah, endAyah]` to the memorization list.
  /// Existing rows keep their Leitner schedule while updating their repetition target.
  int addAyahRange({
    required int sura,
    required int startAyah,
    required int endAyah,
    int targetRepetitions = defaultTargetRepetitions,
    DateTime? now,
  }) {
    final start = math.min(startAyah, endAyah);
    final end = math.max(startAyah, endAyah);
    final safeTarget = targetRepetitions.clamp(1, 100);
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;

    var affected = 0;
    _db.execute('BEGIN IMMEDIATE;');
    try {
      for (var ayah = start; ayah <= end; ayah++) {
        _db.execute(
          '''
          INSERT INTO memorization(
            sura, ayah, status, box, ease_factor, interval_days, repetitions,
            target_repetitions, completed_repetitions,
            next_review_at, last_reviewed_at, updated_at
          )
          VALUES (?, ?, 'queued', 1, 2.5, 0, 0, ?, 0, ?, NULL, ?)
          ON CONFLICT(sura, ayah) DO UPDATE SET
            target_repetitions = excluded.target_repetitions,
            updated_at = excluded.updated_at
          ''',
          <Object?>[sura, ayah, safeTarget, nowMs, nowMs],
        );
        affected++;
      }
      _db.execute('COMMIT;');
    } catch (_) {
      _db.execute('ROLLBACK;');
      rethrow;
    }
    return affected;
  }

  void removeEntry(int sura, int ayah) {
    _db.execute(
      'DELETE FROM memorization WHERE sura = ? AND ayah = ?',
      <Object?>[sura, ayah],
    );
  }

  MemorizationEntry incrementRepetition(
    int sura,
    int ayah, {
    int? targetRepetitions,
    DateTime? now,
  }) {
    final currentNow = now ?? DateTime.now();
    final nowMs = currentNow.millisecondsSinceEpoch;
    final existing = getEntry(sura, ayah);
    final target = (targetRepetitions ??
            existing?.targetRepetitions ??
            defaultTargetRepetitions)
        .clamp(1, 100);
    final nextCompleted = (existing?.completedRepetitions ?? 0) + 1;
    final status = existing?.status == MemorizationStatus.memorized
        ? MemorizationStatus.memorized
        : MemorizationStatus.learning;

    _db.execute(
      '''
      INSERT INTO memorization(
        sura, ayah, status, box, ease_factor, interval_days, repetitions,
        target_repetitions, completed_repetitions,
        next_review_at, last_reviewed_at, updated_at
      )
      VALUES (?, ?, ?, 1, 2.5, 0, 0, ?, ?, ?, NULL, ?)
      ON CONFLICT(sura, ayah) DO UPDATE SET
        status = CASE
          WHEN memorization.status = 'memorized' THEN 'memorized'
          ELSE 'learning'
        END,
        target_repetitions = excluded.target_repetitions,
        completed_repetitions = excluded.completed_repetitions,
        updated_at = excluded.updated_at
      ''',
      <Object?>[
        sura,
        ayah,
        status.wireValue,
        target,
        nextCompleted,
        nowMs,
        nowMs,
      ],
    );

    _bumpDaily(currentNow, repetitionsDelta: 1);
    return getEntry(sura, ayah)!;
  }

  MemorizationEntry resetRepetitions(
    int sura,
    int ayah, {
    DateTime? now,
  }) {
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final existing = getEntry(sura, ayah);
    if (existing == null) {
      addAyahRange(sura: sura, startAyah: ayah, endAyah: ayah, now: now);
      return getEntry(sura, ayah)!;
    }
    _db.execute(
      '''
      UPDATE memorization
      SET completed_repetitions = 0, updated_at = ?
      WHERE sura = ? AND ayah = ?
      ''',
      <Object?>[nowMs, sura, ayah],
    );
    return getEntry(sura, ayah)!;
  }

  /// Applies a Leitner spaced-repetition review rating and persists the new schedule.
  MemorizationEntry recordReview(
    int sura,
    int ayah,
    ReviewRating rating, {
    int? targetRepetitions,
    DateTime? now,
  }) {
    final currentNow = now ?? DateTime.now();
    final nowMs = currentNow.millisecondsSinceEpoch;
    final existing = getEntry(sura, ayah);
    final wasMemorized = existing?.status == MemorizationStatus.memorized;

    final schedule = LeitnerScheduler.schedule(
      currentBox: existing?.box ?? LeitnerScheduler.minBox,
      currentRepetitions: existing?.repetitions ?? 0,
      currentEaseFactor: existing?.easeFactor ?? 2.5,
      rating: rating,
      now: currentNow,
    );

    final target = (targetRepetitions ??
            existing?.targetRepetitions ??
            defaultTargetRepetitions)
        .clamp(1, 100);
    final completed = existing?.completedRepetitions ?? 0;

    _db.execute(
      '''
      INSERT INTO memorization(
        sura, ayah, status, box, ease_factor, interval_days, repetitions,
        target_repetitions, completed_repetitions,
        next_review_at, last_reviewed_at, updated_at
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(sura, ayah) DO UPDATE SET
        status = excluded.status,
        box = excluded.box,
        ease_factor = excluded.ease_factor,
        interval_days = excluded.interval_days,
        repetitions = excluded.repetitions,
        target_repetitions = excluded.target_repetitions,
        next_review_at = excluded.next_review_at,
        last_reviewed_at = excluded.last_reviewed_at,
        updated_at = excluded.updated_at
      ''',
      <Object?>[
        sura,
        ayah,
        schedule.status.wireValue,
        schedule.box,
        schedule.easeFactor,
        schedule.intervalDays,
        schedule.repetitions,
        target,
        completed,
        schedule.nextReviewAt,
        schedule.lastReviewedAt,
        nowMs,
      ],
    );

    final newlyMemorized =
        !wasMemorized && schedule.status == MemorizationStatus.memorized;
    _bumpDaily(
      currentNow,
      reviewedDelta: 1,
      memorizedDelta: newlyMemorized ? 1 : 0,
    );
    return getEntry(sura, ayah)!;
  }

  /// Directly marks an ayah as memorized and schedules it in at least Box 3.
  MemorizationEntry markMemorized(
    int sura,
    int ayah, {
    int? targetRepetitions,
    DateTime? now,
  }) {
    final currentNow = now ?? DateTime.now();
    final nowMs = currentNow.millisecondsSinceEpoch;
    final existing = getEntry(sura, ayah);
    final wasMemorized = existing?.status == MemorizationStatus.memorized;
    final nextBox = math.max(existing?.box ?? 1, 3);
    final intervalDays = LeitnerScheduler.intervalForBox(nextBox);
    final nextReviewMs =
        currentNow.add(Duration(days: intervalDays)).millisecondsSinceEpoch;
    final target = (targetRepetitions ??
            existing?.targetRepetitions ??
            defaultTargetRepetitions)
        .clamp(1, 100);
    final completed = math.max(existing?.completedRepetitions ?? 0, target);

    _db.execute(
      '''
      INSERT INTO memorization(
        sura, ayah, status, box, ease_factor, interval_days, repetitions,
        target_repetitions, completed_repetitions,
        next_review_at, last_reviewed_at, updated_at
      )
      VALUES (?, ?, 'memorized', ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(sura, ayah) DO UPDATE SET
        status = 'memorized',
        box = excluded.box,
        interval_days = excluded.interval_days,
        repetitions = excluded.repetitions,
        target_repetitions = excluded.target_repetitions,
        completed_repetitions = excluded.completed_repetitions,
        next_review_at = excluded.next_review_at,
        last_reviewed_at = excluded.last_reviewed_at,
        updated_at = excluded.updated_at
      ''',
      <Object?>[
        sura,
        ayah,
        nextBox,
        existing?.easeFactor ?? 2.5,
        intervalDays,
        (existing?.repetitions ?? 0) + 1,
        target,
        completed,
        nextReviewMs,
        nowMs,
        nowMs,
      ],
    );

    _bumpDaily(
      currentNow,
      reviewedDelta: 1,
      memorizedDelta: wasMemorized ? 0 : 1,
    );
    return getEntry(sura, ayah)!;
  }

  int getDailyTarget() {
    final rows = _db.select(
      'SELECT value FROM settings WHERE key = ? LIMIT 1',
      <Object?>[dailyTargetSettingKey],
    );
    if (rows.isEmpty) return defaultDailyTarget;
    final parsed = int.tryParse(rows.first['value'] as String);
    if (parsed == null || parsed < 1) return defaultDailyTarget;
    return parsed.clamp(1, 50);
  }

  void setDailyTarget(int targetAyahs, {DateTime? now}) {
    final clamped = targetAyahs.clamp(1, 50);
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    _db.execute(
      '''
      INSERT INTO settings(key, value, updated_at)
      VALUES (?, ?, ?)
      ON CONFLICT(key) DO UPDATE SET
        value = excluded.value,
        updated_at = excluded.updated_at
      ''',
      <Object?>[dailyTargetSettingKey, '$clamped', nowMs],
    );
  }

  MemorizationSummary getSummary({DateTime? now}) {
    final currentNow = now ?? DateTime.now();
    final day = dayKey(currentNow);
    final nowMs = currentNow.millisecondsSinceEpoch;

    final dailyRows = _db.select(
      '''
      SELECT ayahs_reviewed, ayahs_memorized, repetitions_done
      FROM memorization_daily
      WHERE day = ?
      LIMIT 1
      ''',
      <Object?>[day],
    );

    final reviewedToday =
        dailyRows.isEmpty ? 0 : dailyRows.first['ayahs_reviewed'] as int;
    final memorizedToday =
        dailyRows.isEmpty ? 0 : dailyRows.first['ayahs_memorized'] as int;
    final repetitionsToday =
        dailyRows.isEmpty ? 0 : dailyRows.first['repetitions_done'] as int;

    final allRows = _db.select(
      'SELECT status, box, next_review_at FROM memorization',
    );

    var dueCount = 0;
    var memorizedTotal = 0;
    var queuedTotal = 0;
    final boxCounts = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};

    for (final row in allRows) {
      final status = MemorizationStatus.fromWire(row['status'] as String?);
      final box = ((row['box'] as int?) ?? 1).clamp(1, 5);
      final nextReviewAt = row['next_review_at'] as int?;
      boxCounts[box] = (boxCounts[box] ?? 0) + 1;
      if (status == MemorizationStatus.memorized) {
        memorizedTotal++;
      } else {
        queuedTotal++;
      }
      if (nextReviewAt == null || nextReviewAt <= nowMs) {
        dueCount++;
      }
    }

    return MemorizationSummary(
      dailyTargetAyahs: getDailyTarget(),
      reviewedToday: reviewedToday,
      memorizedToday: memorizedToday,
      repetitionsToday: repetitionsToday,
      dueCount: dueCount,
      memorizedTotal: memorizedTotal,
      queuedTotal: queuedTotal,
      boxCounts: boxCounts,
    );
  }

  void _bumpDaily(
    DateTime now, {
    int reviewedDelta = 0,
    int memorizedDelta = 0,
    int repetitionsDelta = 0,
  }) {
    final day = dayKey(now);
    final nowMs = now.millisecondsSinceEpoch;
    _db.execute(
      '''
      INSERT INTO memorization_daily(
        day, ayahs_reviewed, ayahs_memorized, repetitions_done, updated_at
      )
      VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(day) DO UPDATE SET
        ayahs_reviewed = ayahs_reviewed + excluded.ayahs_reviewed,
        ayahs_memorized = ayahs_memorized + excluded.ayahs_memorized,
        repetitions_done = repetitions_done + excluded.repetitions_done,
        updated_at = excluded.updated_at
      ''',
      <Object?>[day, reviewedDelta, memorizedDelta, repetitionsDelta, nowMs],
    );
  }

  MemorizationEntry _mapRow(Row r) {
    return MemorizationEntry(
      sura: r['sura'] as int,
      ayah: r['ayah'] as int,
      status: MemorizationStatus.fromWire(r['status'] as String?),
      box: ((r['box'] as int?) ?? 1).clamp(1, 5),
      easeFactor: (r['ease_factor'] as num).toDouble(),
      intervalDays: r['interval_days'] as int,
      repetitions: r['repetitions'] as int,
      targetRepetitions: (r['target_repetitions'] as int?) ?? 5,
      completedRepetitions: (r['completed_repetitions'] as int?) ?? 0,
      nextReviewAt: r['next_review_at'] as int?,
      lastReviewedAt: r['last_reviewed_at'] as int?,
      updatedAt: r['updated_at'] as int,
    );
  }
}
