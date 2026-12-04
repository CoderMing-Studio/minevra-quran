/// Minimal SemVer comparison utilities for pack update checks.
abstract final class SemVer {
  /// Compares two SemVer strings (`major.minor.patch[-pre]`).
  /// Returns `< 0` if [a] < [b], `0` if equal, `> 0` if [a] > [b].
  static int compare(String a, String b) {
    final parsedA = _parse(a);
    final parsedB = _parse(b);

    for (var i = 0; i < 3; i++) {
      final diff = parsedA.core[i].compareTo(parsedB.core[i]);
      if (diff != 0) return diff;
    }

    if (parsedA.pre == null && parsedB.pre == null) return 0;
    if (parsedA.pre == null) return 1;
    if (parsedB.pre == null) return -1;
    return parsedA.pre!.compareTo(parsedB.pre!);
  }

  /// Returns `true` when [candidate] is strictly newer than [installed].
  static bool isNewer({
    required String installed,
    required String candidate,
  }) {
    return compare(candidate, installed) > 0;
  }

  static ({List<int> core, String? pre}) _parse(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^v'), '');
    final dashIndex = cleaned.indexOf('-');
    final corePart = dashIndex >= 0 ? cleaned.substring(0, dashIndex) : cleaned;
    final prePart = dashIndex >= 0 ? cleaned.substring(dashIndex + 1) : null;

    final segments = corePart.split('.');
    final nums = <int>[
      segments.isNotEmpty ? int.tryParse(segments[0]) ?? 0 : 0,
      segments.length > 1 ? int.tryParse(segments[1]) ?? 0 : 0,
      segments.length > 2 ? int.tryParse(segments[2]) ?? 0 : 0,
    ];
    return (core: nums, pre: prePart);
  }
}

/// Formats byte counts into compact human-readable strings (e.g. `1.4 MB`).
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
  final mb = kb / 1024;
  if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
  final gb = mb / 1024;
  return '${gb.toStringAsFixed(2)} GB';
}
