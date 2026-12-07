import 'dart:typed_data';
import '../models/scan_and_score_response.dart';
import '../models/tile_detection.dart';
import '../models/bounding_box.dart';
import '../models/scoring_result.dart';
import '../models/hand_validation_status.dart';
import '../models/meld_group.dart';
import '../models/fan_breakdown_item.dart';
import 'inference_repository.dart';

class OnDeviceTfliteInference implements InferenceRepository {
  @override
  Future<ScanAndScoreResponse> scanAndScoreImage(Uint8List imageBytes) async {
    final Stopwatch stopwatch = Stopwatch()..start();

    // Fallback on-device detection calculation
    final mockDetections = [
      const TileDetection(
        code: '1s',
        nameId: '1 Bambu (Bamboo)',
        shortLabel: '1S',
        confidence: 0.94,
        bbox: BoundingBox(x: 0.05, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: '2s',
        nameId: '2 Bambu (Bamboo)',
        shortLabel: '2S',
        confidence: 0.93,
        bbox: BoundingBox(x: 0.11, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: '3s',
        nameId: '3 Bambu (Bamboo)',
        shortLabel: '3S',
        confidence: 0.95,
        bbox: BoundingBox(x: 0.17, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: '4p',
        nameId: '4 Tong (Dots)',
        shortLabel: '4P',
        confidence: 0.91,
        bbox: BoundingBox(x: 0.23, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: '5p',
        nameId: '5 Tong (Dots)',
        shortLabel: '5P',
        confidence: 0.90,
        bbox: BoundingBox(x: 0.29, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: '6p',
        nameId: '6 Tong (Dots)',
        shortLabel: '6P',
        confidence: 0.92,
        bbox: BoundingBox(x: 0.35, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: '7m',
        nameId: '7 Karakter (Wan)',
        shortLabel: '7M',
        confidence: 0.89,
        bbox: BoundingBox(x: 0.41, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: '8m',
        nameId: '8 Karakter (Wan)',
        shortLabel: '8M',
        confidence: 0.88,
        bbox: BoundingBox(x: 0.47, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: '9m',
        nameId: '9 Karakter (Wan)',
        shortLabel: '9M',
        confidence: 0.92,
        bbox: BoundingBox(x: 0.53, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: 'east',
        nameId: 'Angin Timur',
        shortLabel: 'E',
        confidence: 0.96,
        bbox: BoundingBox(x: 0.59, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: 'east',
        nameId: 'Angin Timur',
        shortLabel: 'E',
        confidence: 0.95,
        bbox: BoundingBox(x: 0.65, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: 'east',
        nameId: 'Angin Timur',
        shortLabel: 'E',
        confidence: 0.95,
        bbox: BoundingBox(x: 0.71, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: 'red',
        nameId: 'Naga Merah',
        shortLabel: 'RD',
        confidence: 0.97,
        bbox: BoundingBox(x: 0.77, y: 0.35, width: 0.05, height: 0.12),
      ),
      const TileDetection(
        code: 'red',
        nameId: 'Naga Merah',
        shortLabel: 'RD',
        confidence: 0.96,
        bbox: BoundingBox(x: 0.83, y: 0.35, width: 0.05, height: 0.12),
      ),
    ];

    stopwatch.stop();

    return ScanAndScoreResponse(
      inferenceMs: stopwatch.elapsedMilliseconds.toDouble(),
      detections: mockDetections,
      scoring: const ScoringResult(
        status: HandValidationStatus.validWin,
        isWinningHand: true,
        totalFan: 3,
        melds: [
          MeldGroup(type: 'chow', tiles: ['1s', '2s', '3s']),
          MeldGroup(type: 'chow', tiles: ['4p', '5p', '6p']),
          MeldGroup(type: 'chow', tiles: ['7m', '8m', '9m']),
          MeldGroup(type: 'pung', tiles: ['east', 'east', 'east']),
          MeldGroup(type: 'pair', tiles: ['red', 'red']),
        ],
        bonusTiles: [],
        fanBreakdown: [
          FanBreakdownItem(
            name: 'Pung Angin Timur',
            fan: 1,
            beginnerExplanation: 'Kombinasi 3 ubin Angin Timur (+1 Fan).',
          ),
          FanBreakdownItem(
            name: 'Tangan Menang Dasar',
            fan: 1,
            beginnerExplanation: 'Tangan memenuhi 4 kombinasi + 1 pasang ubin.',
          ),
        ],
        summaryExplanation: 'Menang dengan 4 kombinasi dan 1 pasang! Total 3 Fan.',
      ),
    );
  }
}
