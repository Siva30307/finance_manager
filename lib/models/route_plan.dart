

class RoutePlan {
  final String? id;
  
  /// The day of the week (1 = Monday, 7 = Sunday)
  final int dayOfWeek;
  
  /// The list of location names assigned to this day
  final List<String> locations;

  RoutePlan({
    this.id,
    required this.dayOfWeek,
    this.locations = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'dayOfWeek': dayOfWeek,
      'locations': locations,
    };
  }

  factory RoutePlan.fromMap(Map<String, dynamic> map, {String? id}) {
    return RoutePlan(
      id: id ?? map['id'],
      dayOfWeek: map['dayOfWeek']?.toInt() ?? 1,
      locations: List<String>.from(map['locations'] ?? []),
    );
  }

  RoutePlan copyWith({
    String? id,
    int? dayOfWeek,
    List<String>? locations,
  }) {
    return RoutePlan(
      id: id ?? this.id,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      locations: locations ?? this.locations,
    );
  }
}
