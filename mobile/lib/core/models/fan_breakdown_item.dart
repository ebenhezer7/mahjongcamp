class FanBreakdownItem {
  final String name;
  final int fan;
  final String beginnerExplanation;

  const FanBreakdownItem({
    required this.name,
    required this.fan,
    required this.beginnerExplanation,
  });

  factory FanBreakdownItem.fromJson(Map<String, dynamic> json) {
    return FanBreakdownItem(
      name: json['name'] as String,
      fan: json['fan'] as int,
      beginnerExplanation: json['beginner_explanation'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'fan': fan,
      'beginner_explanation': beginnerExplanation,
    };
  }
}
