import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Immutable reference to a specific ayah passed to action handlers.
@immutable
class AyahRef {
  const AyahRef({
    required this.sura,
    required this.ayah,
    this.page,
    this.juz,
  });

  final int sura;
  final int ayah;
  final int? page;
  final int? juz;

  String get key => '$sura:$ayah';

  @override
  bool operator ==(Object other) {
    return other is AyahRef && other.sura == sura && other.ayah == ayah;
  }

  @override
  int get hashCode => Object.hash(sura, ayah);
}

/// Callable interface invoked when the user taps "Note" on an ayah.
/// Step 9 overrides [ayahNoteActionHandlerProvider] with the full editor.
abstract class AyahNoteActionHandler {
  Future<void> openNoteForAyah(BuildContext context, AyahRef ref);
}

/// Callable interface invoked when the user taps "Tag" on an ayah.
/// Step 9 overrides [ayahTagActionHandlerProvider] with the full tag picker.
abstract class AyahTagActionHandler {
  Future<void> openTagsForAyah(BuildContext context, AyahRef ref);
}

class DefaultAyahNoteActionHandler implements AyahNoteActionHandler {
  const DefaultAyahNoteActionHandler();

  @override
  Future<void> openNoteForAyah(BuildContext context, AyahRef ref) async {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${ref.key} — Step 9')),
    );
  }
}

class DefaultAyahTagActionHandler implements AyahTagActionHandler {
  const DefaultAyahTagActionHandler();

  @override
  Future<void> openTagsForAyah(BuildContext context, AyahRef ref) async {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${ref.key} — Step 9')),
    );
  }
}

final Provider<AyahNoteActionHandler> ayahNoteActionHandlerProvider =
    Provider<AyahNoteActionHandler>(
  (Ref ref) => const DefaultAyahNoteActionHandler(),
);

final Provider<AyahTagActionHandler> ayahTagActionHandlerProvider =
    Provider<AyahTagActionHandler>(
  (Ref ref) => const DefaultAyahTagActionHandler(),
);
