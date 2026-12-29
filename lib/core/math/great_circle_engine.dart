import 'dart:math' as math;

import '../../domain/models/flight.dart';
import '../../domain/models/telemetry.dart';
import '../constants/aviation_constants.dart';
import 'geo_point.dart';

/// Pure-Dart Haversine great-circle geodesic calculator and offline
/// dead-reckoning telemetry interpolation engine.
class GreatCircleEngine {
  const GreatCircleEngine();

  static const double _degToRad = math.pi / 180.0;
  static const double _radToDeg = 180.0 / math.pi;
  static const double _epsilon = 1e-12;

  /// Computes the central angular distance in radians between [from] and [to]
  /// using the Haversine formula.
  double distanceRadians(GeoPoint from, GeoPoint to) {
    final lat1 = from.latitude * _degToRad;
    final lat2 = to.latitude * _degToRad;
    final dLat = (to.latitude - from.latitude) * _degToRad;
    final dLon = (to.longitude - from.longitude) * _degToRad;

    final sinHalfLat = math.sin(dLat / 2.0);
    final sinHalfLon = math.sin(dLon / 2.0);

    final a = (sinHalfLat * sinHalfLat) +
        math.cos(lat1) * math.cos(lat2) * (sinHalfLon * sinHalfLon);
    final clampedA = a.clamp(0.0, 1.0);
    return 2.0 * math.atan2(math.sqrt(clampedA), math.sqrt(1.0 - clampedA));
  }

  /// Great-circle distance in statute miles.
  double distanceMiles(GeoPoint from, GeoPoint to) {
    return distanceRadians(from, to) * AviationConstants.earthRadiusMiles;
  }

  /// Great-circle distance in kilometers.
  double distanceKilometers(GeoPoint from, GeoPoint to) {
    return distanceRadians(from, to) * AviationConstants.earthRadiusKilometers;
  }

  /// Great-circle distance in international nautical miles.
  double distanceNauticalMiles(GeoPoint from, GeoPoint to) {
    return distanceRadians(from, to) *
        AviationConstants.earthRadiusNauticalMiles;
  }

  /// Forward initial azimuth / true bearing from [from] toward [to],
  /// normalized to `[0.0, 360.0)` degrees clockwise from true north.
  double initialBearingDegrees(GeoPoint from, GeoPoint to) {
    final lat1 = from.latitude * _degToRad;
    final lat2 = to.latitude * _degToRad;
    final dLon = (to.longitude - from.longitude) * _degToRad;

    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);

    if (x.abs() < _epsilon && y.abs() < _epsilon) {
      return 0.0;
    }

    final bearing = math.atan2(y, x) * _radToDeg;
    return (bearing + 360.0) % 360.0;
  }

  /// Interpolates an intermediate point along the great-circle arc between
  /// [from] and [to] at normalized progress [fraction] in `[0.0, 1.0]` using
  /// spherical linear interpolation (SLERP).
  GeoPoint interpolatePosition(GeoPoint from, GeoPoint to, double fraction) {
    final f = fraction.clamp(0.0, 1.0);
    if (f <= 0.0) return from;
    if (f >= 1.0) return to;

    final delta = distanceRadians(from, to);
    if (delta < _epsilon) return from;

    final sinDelta = math.sin(delta);
    // Guard against exact antipodal points where sin(pi) == 0.
    if (sinDelta.abs() < _epsilon) {
      final lat = from.latitude + (to.latitude - from.latitude) * f;
      final lon = from.longitude + (to.longitude - from.longitude) * f;
      return GeoPoint(latitude: lat, longitude: lon);
    }

    final lat1 = from.latitude * _degToRad;
    final lon1 = from.longitude * _degToRad;
    final lat2 = to.latitude * _degToRad;
    final lon2 = to.longitude * _degToRad;

    final weightA = math.sin((1.0 - f) * delta) / sinDelta;
    final weightB = math.sin(f * delta) / sinDelta;

    final x = weightA * math.cos(lat1) * math.cos(lon1) +
        weightB * math.cos(lat2) * math.cos(lon2);
    final y = weightA * math.cos(lat1) * math.sin(lon1) +
        weightB * math.cos(lat2) * math.sin(lon2);
    final z = weightA * math.sin(lat1) + weightB * math.sin(lat2);

    final lat = math.atan2(z, math.sqrt(x * x + y * y)) * _radToDeg;
    final lon = math.atan2(y, x) * _radToDeg;

    return GeoPoint(latitude: lat, longitude: lon);
  }

  /// Generates `segments + 1` evenly spaced waypoints along the great-circle
  /// arc from [from] to [to] for map polyline rendering.
  List<GeoPoint> generateArcWaypoints(
    GeoPoint from,
    GeoPoint to, {
    int segments = 64,
  }) {
    if (segments <= 0) {
      return <GeoPoint>[from, to];
    }
    return List<GeoPoint>.generate(
      segments + 1,
      (int i) => interpolatePosition(from, to, i / segments),
      growable: false,
    );
  }

  /// Computes offline dead-reckoning [Telemetry] for [flight] at [atUtc]
  /// without requiring cellular connectivity or in-flight Wi-Fi.
  Telemetry estimateDeadReckoningTelemetry({
    required Flight flight,
    required DateTime atUtc,
  }) {
    final nowUtc = atUtc.toUtc();
    final origin = GeoPoint.fromAirport(flight.origin);
    final destination = GeoPoint.fromAirport(flight.destination);

    final totalDistance =
        (flight.distanceMiles != null && flight.distanceMiles! > 0)
            ? flight.distanceMiles!
            : distanceMiles(origin, destination);

    final cruiseSpeed =
        flight.aircraft?.cruiseSpeedMph ?? AviationConstants.defaultCruiseSpeedMph;
    final cruiseAlt = flight.aircraft?.cruiseAltitudeFt ??
        AviationConstants.defaultCruiseAltitudeFt;

    final depUtc = flight.schedule.effectiveDeparture.toUtc();
    final arrUtc = flight.schedule.effectiveArrival.toUtc();

    final rawDurationSeconds = arrUtc.difference(depUtc).inSeconds;
    final totalDurationSeconds = rawDurationSeconds > 0
        ? rawDurationSeconds
        : ((totalDistance / cruiseSpeed) * 3600.0).round().clamp(60, 86400);

    final elapsedSeconds = nowUtc.difference(depUtc).inSeconds;
    final progress = (elapsedSeconds / totalDurationSeconds).clamp(0.0, 1.0);

    final position = interpolatePosition(origin, destination, progress);

    // Instantaneous heading along the tangent of the great-circle arc.
    final double heading;
    if (progress >= 1.0) {
      final prev = interpolatePosition(origin, destination, 0.995);
      heading = initialBearingDegrees(prev, destination);
    } else {
      final next =
          interpolatePosition(origin, destination, math.min(1.0, progress + 0.005));
      heading = initialBearingDegrees(position, next);
    }

    final distanceFlown = totalDistance * progress;
    final distanceRemaining = math.max(0.0, totalDistance - distanceFlown);
    final remainingSeconds =
        math.max(0, totalDurationSeconds - elapsedSeconds.clamp(0, totalDurationSeconds));
    final etaMinutes = (remainingSeconds / 60.0).ceil();

    // Estimate realistic climb / cruise / descent vertical and speed profile.
    final double effectiveCruiseSpeed = totalDurationSeconds > 0
        ? (totalDistance / (totalDurationSeconds / 3600.0))
            .clamp(250.0, 650.0)
        : cruiseSpeed;

    final double altitudeFt;
    final double groundSpeedMph;
    final double verticalRateFpm;

    if (progress <= 0.0 || progress >= 1.0) {
      altitudeFt = 0.0;
      groundSpeedMph = 0.0;
      verticalRateFpm = 0.0;
    } else if (progress < AviationConstants.climbPhaseEndFraction) {
      final t = progress / AviationConstants.climbPhaseEndFraction;
      // Smooth sine-eased climb curve from 0 to cruiseAlt.
      final eased = math.sin(t * math.pi / 2.0);
      altitudeFt = cruiseAlt * eased;
      groundSpeedMph = AviationConstants.takeoffSpeedMph +
          (effectiveCruiseSpeed - AviationConstants.takeoffSpeedMph) * eased;
      final climbMinutes = math.max(
        1.0,
        (totalDurationSeconds * AviationConstants.climbPhaseEndFraction) / 60.0,
      );
      verticalRateFpm = cruiseAlt / climbMinutes;
    } else if (progress > AviationConstants.descentPhaseStartFraction) {
      final descentSpan = 1.0 - AviationConstants.descentPhaseStartFraction;
      final t = (progress - AviationConstants.descentPhaseStartFraction) /
          descentSpan;
      final eased = math.cos(t * math.pi / 2.0);
      altitudeFt = cruiseAlt * eased;
      groundSpeedMph = AviationConstants.approachSpeedMph +
          (effectiveCruiseSpeed - AviationConstants.approachSpeedMph) * eased;
      final descentMinutes = math.max(
        1.0,
        (totalDurationSeconds * descentSpan) / 60.0,
      );
      verticalRateFpm = -(cruiseAlt / descentMinutes);
    } else {
      altitudeFt = cruiseAlt;
      groundSpeedMph = effectiveCruiseSpeed;
      verticalRateFpm = 0.0;
    }

    return Telemetry(
      latitude: position.latitude,
      longitude: position.longitude,
      progressFraction: progress,
      altitudeFt: altitudeFt,
      groundSpeedMph: groundSpeedMph,
      headingDegrees: heading,
      verticalRateFpm: verticalRateFpm,
      distanceFlownMiles: distanceFlown,
      distanceRemainingMiles: distanceRemaining,
      estimatedTimeRemainingMinutes: etaMinutes,
      isDeadReckoning: true,
      recordedAt: nowUtc,
    );
  }
}
