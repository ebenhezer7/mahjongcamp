import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/models/tile_detection.dart';
import '../../../core/theme/app_theme.dart';

class ArBoundingBoxPainter extends CustomPainter {
  final List<TileDetection> detections;
  final bool isWinningHand;
  final Size? imageSize;
  final BoxFit fit;

  ArBoundingBoxPainter({
    required this.detections,
    this.isWinningHand = false,
    this.imageSize,
    this.fit = BoxFit.cover,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (detections.isEmpty) return;

    Rect contentRect = Rect.fromLTWH(0, 0, size.width, size.height);
    if (imageSize != null && imageSize!.width > 0 && imageSize!.height > 0) {
      final FittedSizes fitted = applyBoxFit(fit, imageSize!, size);
      final Size destinationSize = fitted.destination;
      final double dx = (size.width - destinationSize.width) / 2.0;
      final double dy = (size.height - destinationSize.height) / 2.0;
      contentRect = Rect.fromLTWH(dx, dy, destinationSize.width, destinationSize.height);
    }

    final Color accentColor = isWinningHand ? AppColors.emerald : AppColors.cyan;

    final boxPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final cornerPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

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
        contentRect.left + bbox.x * contentRect.width,
        contentRect.top + bbox.y * contentRect.height,
        bbox.width * contentRect.width,
        bbox.height * contentRect.height,
      );

      // Draw main bounding box RRect
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        boxPaint,
      );

      // Draw HUD Corner Brackets for Clean-Tech AR feel
      final double bracketLen = min(12.0, min(rect.width, rect.height) * 0.3);

      // Top-Left Corner
      canvas.drawLine(rect.topLeft, rect.topLeft + Offset(bracketLen, 0), cornerPaint);
      canvas.drawLine(rect.topLeft, rect.topLeft + Offset(0, bracketLen), cornerPaint);

      // Top-Right Corner
      canvas.drawLine(rect.topRight, rect.topRight + Offset(-bracketLen, 0), cornerPaint);
      canvas.drawLine(rect.topRight, rect.topRight + Offset(0, bracketLen), cornerPaint);

      // Bottom-Left Corner
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + Offset(bracketLen, 0), cornerPaint);
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + Offset(0, -bracketLen), cornerPaint);

      // Bottom-Right Corner
      canvas.drawLine(rect.bottomRight, rect.bottomRight + Offset(-bracketLen, 0), cornerPaint);
      canvas.drawLine(rect.bottomRight, rect.bottomRight + Offset(0, -bracketLen), cornerPaint);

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
    return oldDelegate.detections != detections ||
        oldDelegate.isWinningHand != isWinningHand ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.fit != fit;
  }
}
