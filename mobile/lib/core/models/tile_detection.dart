import 'bounding_box.dart';

class TileDetection {
  final String code;
  final String nameId;
  final String shortLabel;
  final double confidence;
  final BoundingBox bbox;

  const TileDetection({
    required this.code,
    required this.nameId,
    required this.shortLabel,
    required this.confidence,
    required this.bbox,
  });

  factory TileDetection.fromJson(Map<String, dynamic> json) {
    return TileDetection(
      code: json['code'] as String,
      nameId: json['name_id'] as String,
      shortLabel: json['short_label'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      bbox: BoundingBox.fromJson(json['bbox'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'name_id': nameId,
      'short_label': shortLabel,
      'confidence': confidence,
      'bbox': bbox.toJson(),
    };
  }
}
