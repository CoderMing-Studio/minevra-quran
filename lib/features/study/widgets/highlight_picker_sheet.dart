import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../highlight_palette.dart';
import '../study_state.dart';

/// Allows setting an ayah highlight color or saving a range-based passage
/// highlight from translation/tafsir text.
class HighlightPickerSheet extends ConsumerStatefulWidget {
  const HighlightPickerSheet({
    super.key,
    required this.sura,
    required this.ayah,
    this.translationPackId,
    this.translationText,
  });

  final int sura;
  final int ayah;
  final String? translationPackId;
  final String? translationText;

  @override
  ConsumerState<HighlightPickerSheet> createState() =>
      _HighlightPickerSheetState();
}

class _HighlightPickerSheetState extends ConsumerState<HighlightPickerSheet> {
  final TextEditingController _excerptController = TextEditingController();
  String _selectedColor = HighlightPalette.colorKeys.first;

  @override
  void initState() {
    super.initState();
    final existing = ref
        .read(studyProvider)
        .highlightColorForAyah(widget.sura, widget.ayah);
    if (existing != null) {
      _selectedColor = existing;
    }
  }

  @override
  void dispose() {
    _excerptController.dispose();
    super.dispose();
  }

  void _savePassageHighlight() {
    final fullText = widget.translationText;
    final packId = widget.translationPackId;
    final excerpt = _excerptController.text.trim();
    if (fullText == null || packId == null || excerpt.isEmpty) return;

    final start = fullText.indexOf(excerpt);
    final resolvedStart = start >= 0 ? start : 0;
    final resolvedEnd = start >= 0
        ? start + excerpt.length
        : excerpt.length.clamp(0, fullText.length);

    ref.read(studyProvider.notifier).addPassageHighlight(
          sura: widget.sura,
          ayah: widget.ayah,
          packId: packId,
          targetType: 'translation',
          startOffset: resolvedStart,
          endOffset: resolvedEnd,
          excerpt: excerpt,
          color: _selectedColor,
        );
    _excerptController.clear();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final typography = context.typography;
    final currentColor = ref
        .watch(studyProvider)
        .highlightColorForAyah(widget.sura, widget.ayah);
    final ctrl = ref.read(studyProvider.notifier);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l10n.studyHighlightAyah,
          style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            for (final key in HighlightPalette.colorKeys)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: InkWell(
                  onTap: () {
                    setState(() => _selectedColor = key);
                    ctrl.setAyahHighlight(widget.sura, widget.ayah, key);
                  },
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: HighlightPalette.swatchFor(key),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: currentColor == key
                            ? colors.text
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
              ),
            const Spacer(),
            if (currentColor != null)
              TextButton(
                onPressed: () =>
                    ctrl.setAyahHighlight(widget.sura, widget.ayah, null),
                child: Text(
                  l10n.studyHighlightClear,
                  style: typography.uiLabel.copyWith(color: colors.accent),
                ),
              ),
          ],
        ),
        if (widget.translationText != null &&
            widget.translationPackId != null) ...<Widget>[
          const Divider(height: 24),
          Text(
            l10n.studyHighlightPassage,
            style: typography.uiBody.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _excerptController,
            decoration: InputDecoration(
              isDense: true,
              hintText: l10n.studyHighlightPassageHint,
              hintStyle: typography.uiLabel,
              filled: true,
              fillColor: colors.surfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                borderSide: BorderSide(color: colors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.pillRadius),
                borderSide: BorderSide(color: colors.border),
              ),
            ),
          ),
          const SizedBox(height: 10),
          PrimaryPillButton(
            label: l10n.studySave,
            expanded: true,
            onPressed: _savePassageHighlight,
          ),
        ],
      ],
    );
  }
}
