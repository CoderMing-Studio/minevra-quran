import 'package:flutter/material.dart';

import '../../core/motion/app_motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// Pill-shaped filter chip with an optional item counter (e.g. `Tümü 6236`).
class FilterCountChip extends StatelessWidget {
  const FilterCountChip({
    super.key,
    required this.label,
    this.count,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final radius = BorderRadius.circular(AppTheme.pillRadius);

    final bgColor = selected ? colors.primaryActionBg : colors.surface;
    final fgColor = selected ? colors.primaryActionFg : colors.text;
    final countColor = selected
        ? colors.primaryActionFg.withValues(alpha: 0.78)
        : colors.textMuted;
    final borderColor = selected ? colors.primaryActionBg : colors.border;

    return AnimatedContainer(
      duration: AppMotion.effective(context, AppMotion.fast),
      curve: AppMotion.easeOut,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  style: typography.uiLabel.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (count != null) ...<Widget>[
                  const SizedBox(width: 6),
                  Text(
                    '$count',
                    style: typography.uiLabel.copyWith(color: countColor),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
