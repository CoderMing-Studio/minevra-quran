import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/user_db/study_repository.dart';

/// Custom-painted lightweight 7-day reading bar chart (no heavy chart package).
class ReadingStatsBarChart extends StatelessWidget {
  const ReadingStatsBarChart({
    super.key,
    required this.points,
    required this.dailyTarget,
  });

  final List<DailyStatPoint> points;
  final int dailyTarget;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (points.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 112,
          child: CustomPaint(
            painter: _BarChartPainter(
              points: points,
              dailyTarget: dailyTarget,
              barColor: colors.accent,
              trackColor: colors.surfaceAlt,
              guideColor: colors.border,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            for (final pt in points)
              Expanded(
                child: Text(
                  pt.shortLabel,
                  textAlign: TextAlign.center,
                  style: typography.uiLabel.copyWith(fontSize: 10.5),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _BarChartPainter extends CustomPainter {
  const _BarChartPainter({
    required this.points,
    required this.dailyTarget,
    required this.barColor,
    required this.trackColor,
    required this.guideColor,
  });

  final List<DailyStatPoint> points;
  final int dailyTarget;
  final Color barColor;
  final Color trackColor;
  final Color guideColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    var maxVal = dailyTarget > 0 ? dailyTarget : 10;
    for (final pt in points) {
      if (pt.ayahsRead > maxVal) maxVal = pt.ayahsRead;
    }

    final guidePaint = Paint()
      ..color = guideColor
      ..strokeWidth = 1;

    // Daily goal guide line
    final targetRatio = (dailyTarget / maxVal).clamp(0.0, 1.0);
    final targetY = size.height * (1.0 - targetRatio);
    canvas.drawLine(
      Offset(0, targetY),
      Offset(size.width, targetY),
      guidePaint,
    );

    final trackPaint = Paint()..color = trackColor;
    final barPaint = Paint()..color = barColor;
    final slotWidth = size.width / points.length;
    final barWidth = math.min(20.0, slotWidth * 0.48);

    for (var i = 0; i < points.length; i++) {
      final left = (i * slotWidth) + (slotWidth - barWidth) / 2;
      final trackRect = RRect.fromLTRBR(
        left,
        0,
        left + barWidth,
        size.height,
        const Radius.circular(6),
      );
      canvas.drawRRect(trackRect, trackPaint);

      final count = points[i].ayahsRead;
      if (count > 0) {
        final ratio = (count / maxVal).clamp(0.06, 1.0);
        final barHeight = size.height * ratio;
        final barRect = RRect.fromLTRBR(
          left,
          size.height - barHeight,
          left + barWidth,
          size.height,
          const Radius.circular(6),
        );
        canvas.drawRRect(barRect, barPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.dailyTarget != dailyTarget ||
        oldDelegate.barColor != barColor;
  }
}
