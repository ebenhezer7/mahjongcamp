class MeldGroup {
  final String type;
  final List<String> tiles;

  const MeldGroup({
    required this.type,
    required this.tiles,
  });

  factory MeldGroup.fromJson(Map<String, dynamic> json) {
    return MeldGroup(
      type: json['type'] as String,
      tiles: (json['tiles'] as List<dynamic>).map((e) => e as String).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'tiles': tiles,
    };
  }
}
