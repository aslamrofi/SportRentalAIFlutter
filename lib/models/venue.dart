/// Represents a nearby sports venue returned by Google Places.
class Venue {
  const Venue({
    required this.name,
    required this.url,
    required this.distanceKm,
  });

  final String name;
  final String url;
  final double distanceKm;

  String get formattedLabel => '$name (${distanceKm.toStringAsFixed(1)} km away)';
}
