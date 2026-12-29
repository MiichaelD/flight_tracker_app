/// Physical Earth radii and default aviation assumptions used by the
/// offline Haversine & dead-reckoning interpolation engine.
abstract final class AviationConstants {
  /// Mean Earth radius in statute miles (WGS84 mean radius).
  static const double earthRadiusMiles = 3958.7613;

  /// Mean Earth radius in kilometers.
  static const double earthRadiusKilometers = 6371.0088;

  /// Mean Earth radius in international nautical miles.
  static const double earthRadiusNauticalMiles = 3440.065;

  /// Default commercial jet cruising groundspeed (statute mph).
  static const double defaultCruiseSpeedMph = 540.0;

  /// Default commercial jet cruising altitude (feet).
  static const double defaultCruiseAltitudeFt = 36000.0;

  /// Liftoff / initial climb groundspeed approximation (statute mph).
  static const double takeoffSpeedMph = 180.0;

  /// Final approach groundspeed approximation (statute mph).
  static const double approachSpeedMph = 170.0;

  /// Fraction of flight duration spent climbing to cruise altitude.
  static const double climbPhaseEndFraction = 0.12;

  /// Fraction of flight duration where descent begins.
  static const double descentPhaseStartFraction = 0.85;
}
