class Restaurant {
  final String id;
  final String name;
  final String? photoUrl;
  final double avgRating;
  Restaurant(
      {required this.id,
      required this.name,
      this.photoUrl,
      required this.avgRating});

  /// Backwards-compatible alias used in UI code that expects `imageUrl`.
  /// Keep `photoUrl` as the canonical field name, but expose `imageUrl`
  /// so older code that reads `restaurant.imageUrl` keeps working.
  String? get imageUrl => photoUrl;

  factory Restaurant.fromMap(String id, Map<String, dynamic> map) {
    return Restaurant(
      id: id,
      name: map['name'] ?? 'Unknown',
      photoUrl: map['photoUrl'],
      avgRating: (map['avgRating'] ?? 0).toDouble(),
    );
  }
}
