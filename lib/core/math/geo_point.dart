import '../../domain/models/airport.dart';

/// Immutable WGS84 geographic coordinate pair in decimal degrees.
class GeoPoint {
  const GeoPoint({
    required this.latitude,
    required this.longitude,
  });

  factory GeoPoint.fromAirport(Airport airport) {
    return GeoPoint(
      latitude: airport.latitude,
      longitude: airport.longitude,
    );
  }

  /// Latitude in decimal degrees (`-90.0` to `90.0`).
  final double latitude;

  /// Longitude in decimal degrees (`-180.0` to `180.0`).
  final double longitude;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GeoPoint &&
        other.latitude == latitude &&
        other.longitude == longitude;
  }

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() =>
      'GeoPoint(lat: ${latitude.toStringAsFixed(4)}, lon: ${longitude.toStringAsFixed(4)})';
}
