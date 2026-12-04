import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../core/utils/normalize.dart';
import '../../data/packs/pack_models.dart';
import 'search_models.dart';

@immutable
class SearchPackTarget {
  const SearchPackTarget({
    required this.packId,
    required this.title,
    required this.type,
    required this.lang,
    required this.filePath,
  });

  final String packId;
  final String title;
  final PackType type;
  final String lang;
  final String filePath;
}

@immutable
class _IsolateSearchRequest {
  const _IsolateSearchRequest({
    required this.query,
    required this.targets,
    required this.allowedSuras,
    required this.offset,
    required this.pageSize,
  });

  final String query;
  final List<SearchPackTarget> targets;
  final Set<int>? allowedSuras;
  final int offset;
  final int pageSize;
}

/// Multi-source FTS5 search engine that runs inside `Isolate.run` so the UI
/// thread never blocks even on large Quran, translation, and tafsir packs.
abstract final class SearchEngine {
  static const int defaultPageSize = 30;

  /// Builds a safe FTS5 MATCH expression from a normalized query string.
  static String buildFtsMatchQuery(String normalized) {
    final tokens = normalized
        .split(RegExp(r'\s+'))
        .map((String t) => t.replaceAll('"', '').trim())
        .where((String t) => t.isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) return '';
    return tokens.map((String t) => '"$t"*').join(' ');
  }

  /// Resolves direct navigation shortcuts like `"2:255"`, `"2 255"`, `"2"`,
  /// or matching sura names (TR/EN/AR/translit).
  static List<DirectJumpSuggestion> resolveDirectJumps({
    required String rawQuery,
    required List<SuraInfo> suras,
    required String languageCode,
  }) {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty || suras.isEmpty) {
      return const <DirectJumpSuggestion>[];
    }

    final suggestions = <DirectJumpSuggestion>[];
    final suraMap = <int, SuraInfo>{for (final s in suras) s.sura: s};

    // Pattern: `2:255` or `2 255`
    final refMatch = RegExp(r'^(\d{1,3})\s*[:\s]\s*(\d{1,3})$').firstMatch(
      trimmed,
    );
    if (refMatch != null) {
      final s = int.parse(refMatch.group(1)!);
      final a = int.parse(refMatch.group(2)!);
      final info = suraMap[s];
      if (info != null && a >= 1 && a <= info.ayahCount) {
        suggestions.add(
          DirectJumpSuggestion(
            sura: s,
            ayah: a,
            label: '${info.localizedName(languageCode)} $s:$a',
          ),
        );
      }
      return suggestions;
    }

    // Pattern: single sura number `2`
    final suraNum = int.tryParse(trimmed);
    if (suraNum != null && suraMap.containsKey(suraNum)) {
      final info = suraMap[suraNum]!;
      suggestions.add(
        DirectJumpSuggestion(
          sura: info.sura,
          ayah: 1,
          label: '${info.sura}. ${info.localizedName(languageCode)}',
        ),
      );
      return suggestions;
    }

    // Pattern: sura name match (normalized Turkish/Arabic/English)
    final normTr = TextNormalizer.normalizeTurkish(trimmed, loose: true);
    final normAr = TextNormalizer.normalizeArabic(trimmed);
    for (final s in suras) {
      final matchesTr = normTr.isNotEmpty &&
          (TextNormalizer.normalizeTurkish(s.nameTr, loose: true)
                  .contains(normTr) ||
              TextNormalizer.normalizeTurkish(s.nameEn, loose: true)
                  .contains(normTr) ||
              TextNormalizer.normalizeTurkish(s.nameTranslit, loose: true)
                  .contains(normTr));
      final matchesAr = normAr.isNotEmpty &&
          TextNormalizer.normalizeArabic(s.nameAr).contains(normAr);
      if (matchesTr || matchesAr) {
        suggestions.add(
          DirectJumpSuggestion(
            sura: s.sura,
            ayah: 1,
            label: '${s.sura}. ${s.localizedName(languageCode)}',
          ),
        );
        if (suggestions.length >= 3) break;
      }
    }

    return suggestions;
  }

  /// Executes FTS5 search across [targets] in a background isolate.
  static Future<SearchPageResult> searchInIsolate({
    required String query,
    required List<SearchPackTarget> targets,
    Set<int>? allowedSuras,
    int offset = 0,
    int pageSize = defaultPageSize,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || targets.isEmpty) {
      return const SearchPageResult(
        items: <SearchResultItem>[],
        hasMore: false,
        elapsedMs: 0,
      );
    }

    final req = _IsolateSearchRequest(
      query: trimmed,
      targets: targets,
      allowedSuras: allowedSuras,
      offset: offset,
      pageSize: pageSize,
    );

    return Isolate.run<SearchPageResult>(() => _executeSearch(req));
  }

  static SearchPageResult _executeSearch(_IsolateSearchRequest req) {
    final sw = Stopwatch()..start();
    final collected = <SearchResultItem>[];
    final targetNeed = req.offset + req.pageSize + 1;
    final perPackLimit = targetNeed.clamp(30, 500);

    for (final target in req.targets) {
      final normalized = TextNormalizer.normalizeForLang(
        req.query,
        lang: target.lang,
        loose: target.lang.toLowerCase() == 'tr',
      );
      final matchExpr = buildFtsMatchQuery(normalized);
      if (matchExpr.isEmpty) continue;

      Database? db;
      try {
        db = sqlite3.open(target.filePath, mode: OpenMode.readOnly);
        switch (target.type) {
          case PackType.quran:
            final rows = db.select(
              '''
              SELECT a.sura, a.ayah, a.text_uthmani
              FROM ayahs_fts f
              JOIN ayahs a ON a.rowid = f.rowid
              WHERE ayahs_fts MATCH ?
              ORDER BY a.sura ASC, a.ayah ASC
              LIMIT ?
              ''',
              <Object?>[matchExpr, perPackLimit],
            );
            for (final r in rows) {
              final sura = r['sura'] as int;
              if (req.allowedSuras != null &&
                  !req.allowedSuras!.contains(sura)) {
                continue;
              }
              final ayah = r['ayah'] as int;
              collected.add(
                SearchResultItem(
                  packId: target.packId,
                  packTitle: target.title,
                  packType: target.type,
                  lang: target.lang,
                  sura: sura,
                  ayah: ayah,
                  endAyah: ayah,
                  text: r['text_uthmani'] as String,
                ),
              );
            }
          case PackType.translation:
            final rows = db.select(
              '''
              SELECT v.sura, v.ayah, v.text
              FROM verses_fts f
              JOIN verses v ON v.rowid = f.rowid
              WHERE verses_fts MATCH ?
              ORDER BY v.sura ASC, v.ayah ASC
              LIMIT ?
              ''',
              <Object?>[matchExpr, perPackLimit],
            );
            for (final r in rows) {
              final sura = r['sura'] as int;
              if (req.allowedSuras != null &&
                  !req.allowedSuras!.contains(sura)) {
                continue;
              }
              final ayah = r['ayah'] as int;
              collected.add(
                SearchResultItem(
                  packId: target.packId,
                  packTitle: target.title,
                  packType: target.type,
                  lang: target.lang,
                  sura: sura,
                  ayah: ayah,
                  endAyah: ayah,
                  text: r['text'] as String,
                ),
              );
            }
          case PackType.tafsir:
            final rows = db.select(
              '''
              SELECT b.sura, b.start_ayah, b.end_ayah, b.text
              FROM blocks_fts f
              JOIN blocks b ON b.rowid = f.rowid
              WHERE blocks_fts MATCH ?
              ORDER BY b.sura ASC, b.start_ayah ASC
              LIMIT ?
              ''',
              <Object?>[matchExpr, perPackLimit],
            );
            for (final r in rows) {
              final sura = r['sura'] as int;
              if (req.allowedSuras != null &&
                  !req.allowedSuras!.contains(sura)) {
                continue;
              }
              collected.add(
                SearchResultItem(
                  packId: target.packId,
                  packTitle: target.title,
                  packType: target.type,
                  lang: target.lang,
                  sura: sura,
                  ayah: r['start_ayah'] as int,
                  endAyah: r['end_ayah'] as int,
                  text: r['text'] as String,
                ),
              );
            }
          case PackType.words:
            // Match exact/normalized root first, then FTS5 on text_norm & gloss_norm.
            final arNorm = TextNormalizer.normalizeArabic(req.query);
            final seenWordKeys = <String>{};
            if (arNorm.isNotEmpty) {
              final rootRows = db.select(
                '''
                SELECT sura, ayah, position, text_ar, root, gloss
                FROM words
                WHERE root = ? OR root = ?
                ORDER BY sura ASC, ayah ASC, position ASC
                LIMIT ?
                ''',
                <Object?>[req.query.trim(), arNorm, perPackLimit],
              );
              for (final r in rootRows) {
                final sura = r['sura'] as int;
                if (req.allowedSuras != null &&
                    !req.allowedSuras!.contains(sura)) {
                  continue;
                }
                final ayah = r['ayah'] as int;
                final pos = r['position'] as int;
                final key = '$sura:$ayah:$pos';
                if (!seenWordKeys.add(key)) continue;
                final rootVal = r['root'] as String? ?? '';
                final textAr = r['text_ar'] as String;
                final gloss = r['gloss'] as String;
                collected.add(
                  SearchResultItem(
                    packId: target.packId,
                    packTitle: '${target.title} · $rootVal',
                    packType: target.type,
                    lang: target.lang,
                    sura: sura,
                    ayah: ayah,
                    endAyah: ayah,
                    text: '$textAr — $gloss',
                  ),
                );
              }
            }
            final ftsRows = db.select(
              '''
              SELECT w.sura, w.ayah, w.position, w.text_ar, w.root, w.gloss
              FROM words_fts f
              JOIN words w ON w.rowid = f.rowid
              WHERE words_fts MATCH ?
              ORDER BY w.sura ASC, w.ayah ASC, w.position ASC
              LIMIT ?
              ''',
              <Object?>[matchExpr, perPackLimit],
            );
            for (final r in ftsRows) {
              final sura = r['sura'] as int;
              if (req.allowedSuras != null &&
                  !req.allowedSuras!.contains(sura)) {
                continue;
              }
              final ayah = r['ayah'] as int;
              final pos = r['position'] as int;
              final key = '$sura:$ayah:$pos';
              if (!seenWordKeys.add(key)) continue;
              final rootVal = r['root'] as String? ?? '';
              final textAr = r['text_ar'] as String;
              final gloss = r['gloss'] as String;
              final titleSuffix = rootVal.isNotEmpty ? ' · $rootVal' : '';
              collected.add(
                SearchResultItem(
                  packId: target.packId,
                  packTitle: '${target.title}$titleSuffix',
                  packType: target.type,
                  lang: target.lang,
                  sura: sura,
                  ayah: ayah,
                  endAyah: ayah,
                  text: '$textAr — $gloss',
                ),
              );
            }
          case PackType.hadith:
            // Respect sura filter if active by skipping non-ayah-scoped hadiths only when suraFilter is set.
            final hasCollections = db
                .select(
                  "SELECT name FROM sqlite_master WHERE type='table' AND name='collections'",
                )
                .isNotEmpty;
            final colJoin = hasCollections
                ? 'LEFT JOIN collections c ON c.id = h.collection_id'
                : '';
            final colSel = hasCollections
                ? 'c.title AS collection_title'
                : 'NULL AS collection_title';
            final rows = db.select(
              '''
              SELECT h.id, h.hadith_no, h.grade, h.text, $colSel
              FROM hadiths_fts f
              JOIN hadiths h ON h.rowid = f.rowid
              $colJoin
              WHERE hadiths_fts MATCH ?
              ORDER BY h.collection_id ASC, h.hadith_no ASC
              LIMIT ?
              ''',
              <Object?>[matchExpr, perPackLimit],
            );
            for (final r in rows) {
              if (req.allowedSuras != null) continue;
              final hId = r['id'] as String;
              final colTitle = (r['collection_title'] as String?)?.trim();
              final hNo = (r['hadith_no'] as String?)?.trim();
              final grade = (r['grade'] as String?)?.trim();
              final badge = (hNo != null && hNo.isNotEmpty) ? '#$hNo' : hId;
              final subtitleParts = <String>[
                if (colTitle != null && colTitle.isNotEmpty)
                  colTitle
                else
                  target.title,
                if (grade != null && grade.isNotEmpty) grade,
              ];
              collected.add(
                SearchResultItem(
                  packId: target.packId,
                  packTitle: subtitleParts.join(' · '),
                  packType: target.type,
                  lang: target.lang,
                  sura: 0,
                  ayah: 0,
                  endAyah: 0,
                  text: r['text'] as String,
                  itemId: hId,
                  badgeLabel: badge,
                ),
              );
            }
          case PackType.reference:
            final rows = db.select(
              '''
              SELECT e.id, e.category, e.title, e.summary, e.body_md
              FROM entries_fts f
              JOIN entries e ON e.rowid = f.rowid
              WHERE entries_fts MATCH ?
              ORDER BY e.category ASC, e.title ASC
              LIMIT ?
              ''',
              <Object?>[matchExpr, perPackLimit],
            );
            for (final r in rows) {
              if (req.allowedSuras != null) continue;
              final entryId = r['id'] as String;
              final title = r['title'] as String;
              final summary = (r['summary'] as String?)?.trim();
              final body = r['body_md'] as String;
              collected.add(
                SearchResultItem(
                  packId: target.packId,
                  packTitle: '${target.title} · $title',
                  packType: target.type,
                  lang: target.lang,
                  sura: 0,
                  ayah: 0,
                  endAyah: 0,
                  text: (summary != null && summary.isNotEmpty)
                      ? summary
                      : body,
                  itemId: entryId,
                  badgeLabel: title,
                ),
              );
            }
          case PackType.tajweed:
          case PackType.topics:
          case PackType.unknown:
            break;
        }
      } on Object {
        // Skip pack on malformed FTS or unreadable file without crashing search.
      } finally {
        db?.dispose();
      }
    }

    sw.stop();
    if (req.offset >= collected.length) {
      return SearchPageResult(
        items: const <SearchResultItem>[],
        hasMore: false,
        elapsedMs: sw.elapsedMilliseconds,
      );
    }

    final end = (req.offset + req.pageSize).clamp(0, collected.length);
    final slice = collected.sublist(req.offset, end);
    return SearchPageResult(
      items: slice,
      hasMore: collected.length > end,
      elapsedMs: sw.elapsedMilliseconds,
    );
  }
}
