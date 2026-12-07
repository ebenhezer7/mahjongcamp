import 'package:flutter/material.dart';
import '../../../core/models/tile_detection.dart';
import '../../../core/theme/app_theme.dart';

class ArBoundingBoxPainter extends CustomPainter {
  final List<TileDetection> detections;
  final bool isWinningHand;

  ArBoundingBoxPainter({
    required this.detections,
    this.isWinningHand = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (detections.isEmpty) return;

    final Color accentColor = isWinningHand ? AppColors.emerald : AppColors.cyan;

    final boxPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final bgLabelPaint = Paint()
      ..color = AppColors.background.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    final borderLabelPaint = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final detection in detections) {
      final bbox = detection.bbox;
      final rect = Rect.fromLTWH(
        bbox.x * size.width,
        bbox.y * size.height,
        bbox.width * size.width,
        bbox.height * size.height,
      );

      // Draw bounding box rectangle
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        boxPaint,
      );

      // Label text preparation
      final confidencePercent = (detection.confidence * 100).round();
      final labelText = '${detection.shortLabel} $confidencePercent%';

      final textSpan = TextSpan(
        text: labelText,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      );

      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();

      // Label position (above box, or inside if too close to top edge)
      double labelY = rect.top - textPainter.height - 6;
      if (labelY < 0) {
        labelY = rect.top + 4;
      }

      final labelRect = Rect.fromLTWH(
        rect.left,
        labelY,
        textPainter.width + 10,
        textPainter.height + 4,
      );

      // Draw label background and border
      canvas.drawRRect(
        RRect.fromRectAndRadius(labelRect, const Radius.circular(4)),
        bgLabelPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(labelRect, const Radius.circular(4)),
        borderLabelPaint,
      );

      // Draw label text
      textPainter.paint(
        canvas,
        Offset(rect.left + 5, labelY + 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant ArBoundingBoxPainter oldDelegate) {
    return oldDelegate.detections != detections || oldDelegate.isWinningHand != isWinningHand;
  }
}
