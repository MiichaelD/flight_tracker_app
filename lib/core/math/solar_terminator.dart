import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Pure-Dart astronomical calculator for the real-time Earth Day/Night solar
/// terminator polygon (M15) — zero external dependencies or API keys.
abstract final class SolarTerminator {
  static const double _degToRad = math.pi / 180.0;
  static const double _radToDeg = 180.0 / math.pi;

  /// Computes the subsolar point `(latitude, longitude)` in degrees for [utc].
  ///
  /// Uses low-precision NOAA / USNO solar ephemeris equations accurate to
  /// within ~0.01° over the 1950–2050 epoch.
  static ({double latitude, double longitude}) subsolarPoint(DateTime utc) {
    final t = utc.toUtc();
    // Julian Date from Unix epoch (1970-01-01T00:00:00Z = JD 2440587.5)
    final julianDate =
        t.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
    // Days since J2000.0 (2000-01-01T12:00:00Z = JD 2451545.0)
    final n = julianDate - 2451545.0;

    // Mean solar longitude (degrees)
    final meanLong = _normalize360(280.460 + 0.9856474 * n);
    // Mean solar anomaly (degrees)
    final meanAnomRad = _normalize360(357.528 + 0.9856003 * n) * _degToRad;

    // Ecliptic longitude (degrees)
    final eclipticLongRad = _normalize360(
          meanLong +
              1.915 * math.sin(meanAnomRad) +
              0.020 * math.sin(2.0 * meanAnomRad),
        ) *
        _degToRad;

    // Obliquity of the ecliptic (radians)
    final obliquityRad = (23.439 - 0.0000004 * n) * _degToRad;

    // Solar declination (radians -> degrees)
    final sinDec = math.sin(obliquityRad) * math.sin(eclipticLongRad);
    final decRad = math.asin(sinDec.clamp(-1.0, 1.0));
    final decDeg = decRad * _radToDeg;

    // Right ascension (degrees)
    final raRad = math.atan2(
      math.cos(obliquityRad) * math.sin(eclipticLongRad),
      math.cos(eclipticLongRad),
    );
    final raDeg = _normalize360(raRad * _radToDeg);

    // Greenwich Mean Sidereal Time (degrees)
    final gmstDeg = _normalize360(280.46061837 + 360.98564736629 * n);

    // Subsolar longitude = RA - GMST wrapped to [-180, 180]
    final subSolarLon = _wrap180(raDeg - gmstDeg);

    return (latitude: decDeg, longitude: subSolarLon);
  }

  /// Generates a closed Web-Mercator-safe polygon covering Earth's night side
  /// for [utc] at longitude resolution [stepDegrees].
  static List<LatLng> nightPolygon(
    DateTime utc, {
    double stepDegrees = 3.0,
  }) {
    final sub = subsolarPoint(utc);
    final decDeg = sub.latitude;
    final subLon = sub.longitude;

    // Avoid division by zero right on the exact equinox instant.
    final effectiveDecDeg = decDeg.abs() < 0.05
        ? (decDeg >= 0 ? 0.05 : -0.05)
        : decDeg;
    final tanDec = math.tan(effectiveDecDeg * _degToRad);

    final points = <LatLng>[];
    final clampedStep = stepDegrees.clamp(1.0, 15.0);

    for (var lon = -180.0; lon <= 180.0; lon += clampedStep) {
      final haRad = (lon - subLon) * _degToRad;
      final latRad = math.atan(-math.cos(haRad) / tanDec);
      final latDeg = (latRad * _radToDeg).clamp(-85.0, 85.0);
      points.add(LatLng(latDeg, lon));
    }

    // Ensure final longitude lands cleanly on +180.0
    if (points.isEmpty || points.last.longitude < 180.0) {
      final haRad = (180.0 - subLon) * _degToRad;
      final latRad = math.atan(-math.cos(haRad) / tanDec);
      final latDeg = (latRad * _radToDeg).clamp(-85.0, 85.0);
      points.add(LatLng(latDeg, 180.0));
    }

    // Close the polygon along the polar edge that is currently in darkness.
    // Northern summer (dec > 0) => South Pole (-85°) is in darkness.
    // Northern winter (dec < 0) => North Pole (+85°) is in darkness.
    final darkPoleLat = effectiveDecDeg >= 0 ? -85.0 : 85.0;
    points.add(LatLng(darkPoleLat, 180.0));
    points.add(LatLng(darkPoleLat, -180.0));

    return points;
  }

  /// Returns `true` if the sun is above the horizon at `(latitude, longitude)`
  /// for [utc] (solar elevation > 0°).
  static bool isDaylightAt(double latitude, double longitude, DateTime utc) {
    final sub = subsolarPoint(utc);
    final lat1 = latitude * _degToRad;
    final lat2 = sub.latitude * _degToRad;
    final dLon = (longitude - sub.longitude) * _degToRad;
    final sinElev = math.sin(lat1) * math.sin(lat2) +
        math.cos(lat1) * math.cos(lat2) * math.cos(dLon);
    return sinElev > 0.0;
  }

  static double _normalize360(double angle) {
    final mod = angle % 360.0;
    return mod < 0 ? mod + 360.0 : mod;
  }

  static double _wrap180(double angle) {
    var wrapped = (angle + 180.0) % 360.0;
    if (wrapped < 0) wrapped += 360.0;
    return wrapped - 180.0;
  }
}
