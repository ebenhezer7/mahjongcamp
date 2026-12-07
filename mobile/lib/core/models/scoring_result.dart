import 'hand_validation_status.dart';
import 'meld_group.dart';
import 'fan_breakdown_item.dart';

class ScoringResult {
  final HandValidationStatus status;
  final bool isWinningHand;
  final int totalFan;
  final List<MeldGroup> melds;
  final List<String> bonusTiles;
  final List<FanBreakdownItem> fanBreakdown;
  final String summaryExplanation;

  const ScoringResult({
    required this.status,
    required this.isWinningHand,
    required this.totalFan,
    required this.melds,
    required this.bonusTiles,
    required this.fanBreakdown,
    required this.summaryExplanation,
  });

  factory ScoringResult.fromJson(Map<String, dynamic> json) {
    return ScoringResult(
      status: HandValidationStatus.fromString(json['status'] as String),
      isWinningHand: json['is_winning_hand'] as bool,
      totalFan: json['total_fan'] as int,
      melds: (json['melds'] as List<dynamic>?)
              ?.map((e) => MeldGroup.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      bonusTiles: (json['bonus_tiles'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      fanBreakdown: (json['fan_breakdown'] as List<dynamic>?)
              ?.map((e) => FanBreakdownItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      summaryExplanation: json['summary_explanation'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status.toJson(),
      'is_winning_hand': isWinningHand,
      'total_fan': totalFan,
      'melds': melds.map((e) => e.toJson()).toList(),
      'bonus_tiles': bonusTiles,
      'fan_breakdown': fanBreakdown.map((e) => e.toJson()).toList(),
      'summary_explanation': summaryExplanation,
    };
  }
}
