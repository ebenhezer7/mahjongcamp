import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/models/scoring_result.dart';
import '../../../core/models/tile_detection.dart';
import '../../../core/theme/app_theme.dart';

class ArBoundingBoxPainter extends CustomPainter {
  final List<TileDetection> detections;
  final bool isWinningHand;
  final ScoringResult? scoring;
  final Size? imageSize;
  final BoxFit fit;

  ArBoundingBoxPainter({
    required this.detections,
    this.isWinningHand = false,
    this.scoring,
    this.imageSize,
    this.fit = BoxFit.cover,
  });

  List<Color> _computeTileColors() {
    if (scoring == null) {
      final fallback = isWinningHand ? AppColors.emerald : AppColors.cyan;
      return List<Color>.filled(detections.length, fallback);
    }

    final emeraldCounts = <String, int>{};
    final amberCounts = <String, int>{};

    for (final meld in scoring!.melds) {
      final type = meld.type.toLowerCase();
      final isValidMeld = scoring!.isWinningHand ||
          type == 'chow' ||
          type == 'pung' ||
          type == 'kong' ||
          type == 'bonus';

      if (isValidMeld) {
        for (final tile in meld.tiles) {
          final code = tile.trim().toLowerCase();
          emeraldCounts[code] = (emeraldCounts[code] ?? 0) + 1;
        }
      } else if (type == 'pair') {
        for (final tile in meld.tiles) {
          final code = tile.trim().toLowerCase();
          amberCounts[code] = (amberCounts[code] ?? 0) + 1;
        }
      }
    }

    // Hitung sisa ubin di luar meld/pair yang sudah tercatat untuk deteksi peluang Chow (Amber)
    final remainingCounts = <String, int>{};
    for (final det in detections) {
      final code = det.code.trim().toLowerCase();
      remainingCounts[code] = (remainingCounts[code] ?? 0) + 1;
    }

    void subtractFromRemaining(Map<String, int> source) {
      source.forEach((code, count) {
        final cur = remainingCounts[code] ?? 0;
        final next = cur - count;
        if (next <= 0) {
          remainingCounts.remove(code);
        } else {
          remainingCounts[code] = next;
        }
      });
    }

    subtractFromRemaining(emeraldCounts);
    subtractFromRemaining(amberCounts);

    // Deteksi pasangan angka berurutan / berjarak 1 (peluang Chow) pada sisa ubin
    for (final suit in ['p', 's', 'm']) {
      final ranks = <int>[];
      remainingCounts.forEach((code, count) {
        if (code.length == 2 && code[1] == suit) {
          final rank = int.tryParse(code[0]);
          if (rank != null) {
            for (int k = 0; k < count; k++) {
              ranks.add(rank);
            }
          }
        }
      });
      ranks.sort();
      final used = <int>{};
      for (int i = 0; i < ranks.length; i++) {
        if (used.contains(i)) continue;
        final r = ranks[i];
        int? matchIdx;
        for (int j = i + 1; j < ranks.length; j++) {
          if (!used.contains(j) && ranks[j] == r + 1) {
            matchIdx = j;
            break;
          }
        }
        if (matchIdx == null) {
          for (int j = i + 1; j < ranks.length; j++) {
            if (!used.contains(j) && ranks[j] == r + 2) {
              matchIdx = j;
              break;
            }
          }
        }
        if (matchIdx != null) {
          used.add(i);
          used.add(matchIdx);
          final c1 = '${ranks[i]}$suit';
          final c2 = '${ranks[matchIdx]}$suit';
          amberCounts[c1] = (amberCounts[c1] ?? 0) + 1;
          amberCounts[c2] = (amberCounts[c2] ?? 0) + 1;
        }
      }
    }

    final colors = <Color>[];
    for (final det in detections) {
      final code = det.code.trim().toLowerCase();
      if ((emeraldCounts[code] ?? 0) > 0) {
        emeraldCounts[code] = emeraldCounts[code]! - 1;
        colors.add(AppColors.emerald);
      } else if ((amberCounts[code] ?? 0) > 0) {
        amberCounts[code] = amberCounts[code]! - 1;
        colors.add(AppColors.amber);
      } else {
        colors.add(AppColors.cyan);
      }
    }
    return colors;
  }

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

    final tileColors = _computeTileColors();

    final bgLabelPaint = Paint()
      ..color = AppColors.background.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < detections.length; i++) {
      final detection = detections[i];
      final accentColor = tileColors[i];

      final boxPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75;

      final cornerPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      final borderLabelPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;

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
        oldDelegate.scoring != scoring ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.fit != fit;
  }
}
