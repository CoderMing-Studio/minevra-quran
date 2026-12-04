import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/platform/reader_platform_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';

/// Clean quote & share sheet: copies clean text or renders a selectable-theme
/// visual quote card via RepaintBoundary -> PNG -> share_plus.
class QuoteCardSheet extends StatefulWidget {
  const QuoteCardSheet({
    super.key,
    required this.arabicText,
    required this.translationTexts,
    required this.referenceText,
    required this.cleanShareText,
    required this.fontFamily,
    required this.shareService,
  });

  final String arabicText;
  final List<String> translationTexts;
  final String referenceText;
  final String cleanShareText;
  final String fontFamily;
  final AyahShareService shareService;

  @override
  State<QuoteCardSheet> createState() => _QuoteCardSheetState();
}

class _QuoteCardSheetState extends State<QuoteCardSheet> {
  final GlobalKey _repaintKey = GlobalKey();
  AppThemeMode _cardTheme = AppThemeMode.paper;
  bool _isExporting = false;

  AppColors _colorsForTheme(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.paper || AppThemeMode.system => AppColors.paper,
      AppThemeMode.dark => AppColors.dark,
      AppThemeMode.amoled => AppColors.amoled,
      AppThemeMode.sepia => AppColors.sepia,
    };
  }

  Future<void> _shareAsPng() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final dir = await getTemporaryDirectory();
      final filePath = p.join(
        dir.path,
        'minevra_quote_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      final file = File(filePath);
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await widget.shareService.shareFile(
        file.path,
        text: widget.referenceText,
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cardColors = _colorsForTheme(_cardTheme);
    final cardTypography = AppTypography.fromColors(cardColors);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilterCountChip(
                  label: l10n.themePaper,
                  selected: _cardTheme == AppThemeMode.paper,
                  onTap: () => setState(() => _cardTheme = AppThemeMode.paper),
                ),
                FilterCountChip(
                  label: l10n.themeSepia,
                  selected: _cardTheme == AppThemeMode.sepia,
                  onTap: () => setState(() => _cardTheme = AppThemeMode.sepia),
                ),
                FilterCountChip(
                  label: l10n.themeDark,
                  selected: _cardTheme == AppThemeMode.dark,
                  onTap: () => setState(() => _cardTheme = AppThemeMode.dark),
                ),
                FilterCountChip(
                  label: l10n.themeAmoled,
                  selected: _cardTheme == AppThemeMode.amoled,
                  onTap: () => setState(() => _cardTheme = AppThemeMode.amoled),
                ),
              ],
            ),
            const SizedBox(height: 14),
            RepaintBoundary(
              key: _repaintKey,
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: cardColors.bg,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border.all(color: cardColors.border, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      widget.arabicText,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: cardTypography.arabicQuran.copyWith(
                        fontFamily: widget.fontFamily,
                        fontSize: 24,
                        height: 1.9,
                      ),
                    ),
                    for (final tr in widget.translationTexts) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        tr,
                        style: cardTypography.translation.copyWith(
                          fontSize: 15.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Divider(color: cardColors.border, height: 1),
                    const SizedBox(height: 10),
                    Text(
                      widget.referenceText,
                      style: cardTypography.uiLabel.copyWith(
                        color: cardColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: PrimaryPillButton(
                    label: l10n.studyShareImage,
                    icon: Icons.image_outlined,
                    expanded: true,
                    onPressed: _isExporting ? null : _shareAsPng,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: widget.cleanShareText),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.readerCopied)),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(l10n.actionCopy),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        widget.shareService.shareText(widget.cleanShareText),
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: Text(l10n.studyShareText),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
