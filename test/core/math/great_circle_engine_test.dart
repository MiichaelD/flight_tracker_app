import 'package:flight_tracker/core/math/geo_point.dart';
import 'package:flight_tracker/core/math/great_circle_engine.dart';
import 'package:flight_tracker/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = GreatCircleEngine();

  const sfo = Airport(
    iataCode: 'SFO',
    icaoCode: 'KSFO',
    name: 'San Francisco International Airport',
    city: 'San Francisco',
    countryCode: 'US',
    latitude: 37.6213,
    longitude: -122.3790,
    timezoneId: 'America/Los_Angeles',
  );

  const lhr = Airport(
    iataCode: 'LHR',
    icaoCode: 'EGLL',
    name: 'London Heathrow Airport',
    city: 'London',
    countryCode: 'GB',
    latitude: 51.4700,
    longitude: -0.4543,
    timezoneId: 'Europe/London',
  );

  const nrt = Airport(
    iataCode: 'NRT',
    icaoCode: 'RJAA',
    name: 'Narita International Airport',
    city: 'Tokyo',
    countryCode: 'JP',
    latitude: 35.7720,
    longitude: 140.3929,
    timezoneId: 'Asia/Tokyo',
  );

  group('GreatCircleEngine geodesic math', () {
    test('computes accurate Haversine distance for SFO -> LHR', () {
      final miles = engine.distanceMiles(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(lhr),
      );
      final km = engine.distanceKilometers(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(lhr),
      );
      final nm = engine.distanceNauticalMiles(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(lhr),
      );

      // Known great-circle distance SFO -> LHR is ~5,367 statute miles / ~8,637 km.
      expect(miles, closeTo(5367, 15));
      expect(km, closeTo(8637, 25));
      expect(nm, closeTo(4664, 15));
    });

    test('computes trans-Pacific antimeridian route SFO -> NRT accurately', () {
      final miles = engine.distanceMiles(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(nrt),
      );
      // SFO -> NRT is ~5,124 statute miles across the Pacific.
      expect(miles, closeTo(5124, 20));

      // Midpoint of SFO (37.6°N) -> NRT (35.8°N) arcs far north (~48.4°N)
      // across the Pacific near the antimeridian (|lon| > 165°).
      final mid = engine.interpolatePosition(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(nrt),
        0.5,
      );
      expect(mid.latitude, closeTo(48.42, 0.25));
      expect(mid.longitude.abs(), greaterThan(165.0));
    });

    test('initialBearingDegrees computes northeast polar departure for SFO -> LHR', () {
      final bearing = engine.initialBearingDegrees(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(lhr),
      );
      // Great-circle departure from SFO to LHR heads NNE (~34°).
      expect(bearing, closeTo(34.0, 2.0));
    });

    test('interpolatePosition handles endpoints, midpoint, and identical points', () {
      final a = GeoPoint.fromAirport(sfo);
      final b = GeoPoint.fromAirport(lhr);

      expect(engine.interpolatePosition(a, b, 0.0), equals(a));
      expect(engine.interpolatePosition(a, b, 1.0), equals(b));
      expect(engine.interpolatePosition(a, a, 0.5), equals(a));

      // Midpoint of SFO -> LHR arcs well north over Hudson Bay / Northern Canada (>60°N).
      final midpoint = engine.interpolatePosition(a, b, 0.5);
      expect(midpoint.latitude, greaterThan(60.0));

      // Halfway distance should equal half of total distance.
      final total = engine.distanceMiles(a, b);
      final firstHalf = engine.distanceMiles(a, midpoint);
      final secondHalf = engine.distanceMiles(midpoint, b);
      expect(firstHalf, closeTo(total / 2.0, 2.0));
      expect(secondHalf, closeTo(total / 2.0, 2.0));
    });

    test('generateArcWaypoints produces smooth ordered polyline', () {
      final points = engine.generateArcWaypoints(
        GeoPoint.fromAirport(sfo),
        GeoPoint.fromAirport(lhr),
        segments: 32,
      );
      expect(points, hasLength(33));
      expect(points.first, equals(GeoPoint.fromAirport(sfo)));
      expect(points.last, equals(GeoPoint.fromAirport(lhr)));
    });
  });

  group('GreatCircleEngine offline dead-reckoning telemetry', () {
    final dep = DateTime.utc(2026, 12, 21, 19, 0);
    final arr = dep.add(const Duration(hours: 10));

    final flight = Flight(
      id: 'dr-ba286',
      airlineCode: 'BA',
      flightNumber: '286',
      origin: sfo,
      destination: lhr,
      aircraft: const Aircraft(
        model: 'Airbus A350-1000',
        cruiseSpeedMph: 560,
        cruiseAltitudeFt: 38000,
      ),
      schedule: FlightSchedule(
        scheduledDeparture: dep,
        scheduledArrival: arr,
      ),
      status: OperationalStatus.forPhase(
        FlightPhase.inFlightCruising,
        updatedAt: dep,
      ),
      createdAt: dep,
      updatedAt: dep,
      syncVersion: VectorTimestamp(modifiedAtUtc: dep, deviceId: 'test'),
    );

    test('clamps at origin before departure', () {
      final t = engine.estimateDeadReckoningTelemetry(
        flight: flight,
        atUtc: dep.subtract(const Duration(minutes: 30)),
      );
      expect(t.isDeadReckoning, isTrue);
      expect(t.progressFraction, 0.0);
      expect(t.altitudeFt, 0.0);
      expect(t.groundSpeedMph, 0.0);
      expect(t.latitude, closeTo(sfo.latitude, 0.0001));
      expect(t.longitude, closeTo(sfo.longitude, 0.0001));
    });

    test('models climb, cruise, and descent profiles smoothly across flight', () {
      // 5% into flight -> climbing
      final climb = engine.estimateDeadReckoningTelemetry(
        flight: flight,
        atUtc: dep.add(const Duration(minutes: 30)),
      );
      expect(climb.progressFraction, closeTo(0.05, 0.001));
      expect(climb.altitudeFt!, greaterThan(0));
      expect(climb.altitudeFt!, lessThan(38000));
      expect(climb.verticalRateFpm!, greaterThan(0));

      // 50% into flight -> cruising at FL380
      final cruise = engine.estimateDeadReckoningTelemetry(
        flight: flight,
        atUtc: dep.add(const Duration(hours: 5)),
      );
      expect(cruise.progressFraction, closeTo(0.5, 0.001));
      expect(cruise.altitudeFt, 38000);
      expect(cruise.flightLevelLabel, 'FL380');
      expect(cruise.verticalRateFpm, 0.0);
      expect(cruise.estimatedTimeRemainingMinutes, 300);
      expect(cruise.distanceFlownMiles!, closeTo(cruise.distanceRemainingMiles!, 5.0));

      // 92% into flight -> descending
      final descent = engine.estimateDeadReckoningTelemetry(
        flight: flight,
        atUtc: dep.add(const Duration(hours: 9, minutes: 12)),
      );
      expect(descent.progressFraction, closeTo(0.92, 0.001));
      expect(descent.altitudeFt!, greaterThan(0));
      expect(descent.altitudeFt!, lessThan(38000));
      expect(descent.verticalRateFpm!, lessThan(0));
    });

    test('clamps at destination after arrival', () {
      final landed = engine.estimateDeadReckoningTelemetry(
        flight: flight,
        atUtc: arr.add(const Duration(minutes: 15)),
      );
      expect(landed.progressFraction, 1.0);
      expect(landed.distanceRemainingMiles, 0.0);
      expect(landed.estimatedTimeRemainingMinutes, 0);
      expect(landed.altitudeFt, 0.0);
      expect(landed.latitude, closeTo(lhr.latitude, 0.0001));
      expect(landed.longitude, closeTo(lhr.longitude, 0.0001));
    });
  });
}
