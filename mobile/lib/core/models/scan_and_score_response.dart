import 'tile_detection.dart';
import 'scoring_result.dart';

class ScanAndScoreResponse {
  final double inferenceMs;
  final List<TileDetection> detections;
  final ScoringResult scoring;

  const ScanAndScoreResponse({
    required this.inferenceMs,
    required this.detections,
    required this.scoring,
  });

  factory ScanAndScoreResponse.fromJson(Map<String, dynamic> json) {
    return ScanAndScoreResponse(
      inferenceMs: (json['inference_ms'] as num).toDouble(),
      detections: (json['detections'] as List<dynamic>)
          .map((e) => TileDetection.fromJson(e as Map<String, dynamic>))
          .toList(),
      scoring: ScoringResult.fromJson(json['scoring'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'inference_ms': inferenceMs,
      'detections': detections.map((e) => e.toJson()).toList(),
      'scoring': scoring.toJson(),
    };
  }
}
