import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

@immutable
class FloatingPillAction {
  const FloatingPillAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
}

/// Floating pill action bar anchored near the bottom (e.g. Note, Tag, Share).
class FloatingActionPill extends StatelessWidget {
  const FloatingActionPill({
    super.key,
    required this.actions,
  });

  final List<FloatingPillAction> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final radius = BorderRadius.circular(AppTheme.pillRadius);

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: radius,
          border: Border.all(color: colors.border, width: 1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int i = 0; i < actions.length; i++) ...<Widget>[
              if (i > 0)
                Container(
                  width: 1,
                  height: 20,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: colors.border,
                ),
              Material(
                color: Colors.transparent,
                borderRadius: radius,
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    actions[i].onPressed();
                  },
                  borderRadius: radius,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(actions[i].icon, size: 18, color: colors.text),
                        const SizedBox(width: 6),
                        Text(
                          actions[i].label,
                          style: typography.uiLabel.copyWith(
                            color: colors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
