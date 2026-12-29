import 'dart:convert';

import 'package:flight_tracker/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sfo = const Airport(
    iataCode: 'SFO',
    icaoCode: 'KSFO',
    name: 'San Francisco International Airport',
    city: 'San Francisco',
    countryCode: 'US',
    latitude: 37.6213,
    longitude: -122.3790,
    timezoneId: 'America/Los_Angeles',
    utcOffsetMinutes: -480,
  );

  final lhr = const Airport(
    iataCode: 'LHR',
    icaoCode: 'EGLL',
    name: 'London Heathrow Airport',
    city: 'London',
    countryCode: 'GB',
    latitude: 51.4700,
    longitude: -0.4543,
    timezoneId: 'Europe/London',
    utcOffsetMinutes: 0,
  );

  final now = DateTime.utc(2026, 12, 20, 19, 30);

  Flight buildSampleFlight() {
    return Flight(
      id: 'flight-ba286-20261220',
      airlineCode: 'BA',
      flightNumber: '286',
      airlineName: 'British Airways',
      origin: sfo,
      destination: lhr,
      aircraft: const Aircraft(
        model: 'Airbus A350-1000',
        tailNumber: 'G-XWBA',
        icaoTypeCode: 'A35K',
        airlineCode: 'BA',
        airlineName: 'British Airways',
        cruiseSpeedMph: 560,
        cruiseAltitudeFt: 38000,
      ),
      schedule: FlightSchedule(
        scheduledDeparture: now,
        scheduledArrival: now.add(const Duration(hours: 10, minutes: 20)),
        estimatedDeparture: now.add(const Duration(minutes: 15)),
        estimatedArrival: now.add(const Duration(hours: 10, minutes: 35)),
      ),
      logistics: AirportLogistics(
        departureTerminal: 'Intl T A',
        departureGate: 'A12',
        arrivalTerminal: 'Terminal 5',
        arrivalGate: '5B',
        boardingZone: 'Zone 2',
        boardingStartsAt: now.subtract(const Duration(minutes: 50)),
        boardingEndsAt: now.subtract(const Duration(minutes: 15)),
        baggageCarousel: 'Belt 8',
        tsaWaitMinutes: 18,
        airportDriveMinutes: 42,
        checkInUrl: 'https://www.britishairways.com/check-in',
      ),
      status: OperationalStatus.forPhase(
        FlightPhase.inFlightCruising,
        updatedAt: now.add(const Duration(hours: 6)),
        delayMinutes: 15,
      ),
      telemetry: Telemetry(
        latitude: 61.25,
        longitude: -45.10,
        progressFraction: 0.58,
        altitudeFt: 38000,
        groundSpeedMph: 555,
        headingDegrees: 42.5,
        verticalRateFpm: 0,
        distanceFlownMiles: 3112.9,
        distanceRemainingMiles: 2254.1,
        estimatedTimeRemainingMinutes: 260,
        isDeadReckoning: true,
        recordedAt: now.add(const Duration(hours: 6)),
      ),
      inboundAircraft: InboundAircraftInfo(
        inboundFlightDesignator: 'BA 285',
        originIata: 'LHR',
        tailNumber: 'G-XWBA',
        estimatedArrivalAt: now.subtract(const Duration(hours: 2)),
        minutesAway: 45,
      ),
      connection: const ConnectionInfo(
        connectingFlightId: 'flight-ba308-20261221',
        connectingFlightDesignator: 'BA 308',
        destinationIata: 'CDG',
        departureTerminal: 'T3',
        departureGate: '22B',
        walkTimeMinutes: 14,
        minutesToBoarding: 38,
        isTightConnection: true,
      ),
      passenger: const PassengerInfo(
        seatNumber: '12A',
        cabinClass: 'Club Suite',
        confirmationCode: 'XYZ987',
        boardingPassBarcode: 'M1DOE/JANE EXYZ987 SFOLHRBA 0286',
      ),
      distanceMiles: 5367.0,
      routeWeatherSummary: 'Clear',
      destinationWeatherSummary: '14°C Light Clouds',
      createdAt: now.subtract(const Duration(days: 7)),
      updatedAt: now.add(const Duration(hours: 6)),
      syncVersion: VectorTimestamp(
        modifiedAtUtc: now.add(const Duration(hours: 6)),
        deviceId: 'ios-iphone-17',
        revision: 4,
      ),
    );
  }

  group('FlightPhase (15 Smart States)', () {
    test('defines all 15 sequential smart states with valid metadata', () {
      expect(FlightPhase.values.length, 15);
      for (var i = 0; i < FlightPhase.values.length; i++) {
        final phase = FlightPhase.values[i];
        expect(phase.phaseNumber, i + 1);
        expect(phase.displayName, isNotEmpty);
        expect(phase.defaultPillLabel, isNotEmpty);
        expect(phase.uiAdaptationHint, isNotEmpty);
        expect(FlightPhase.fromPhaseNumber(i + 1), phase);
        expect(FlightPhase.fromName(phase.name), phase);
      }
      expect(FlightPhase.fromName('nonExistent'), FlightPhase.farOut);
    });
  });

  group('Domain Model JSON Serialization & Equality', () {
    test('Flight round-trips cleanly through JSON', () {
      final flight = buildSampleFlight();
      final encoded = jsonEncode(flight.toJson());
      final decoded = Flight.fromJson(
        jsonDecode(encoded) as Map<String, dynamic>,
      );

      expect(decoded, equals(flight));
      expect(decoded.hashCode, equals(flight.hashCode));
      expect(decoded.designator, 'BA 286');
      expect(decoded.routeLabel, 'SFO → LHR');
    });

    test('FlightSchedule computes effective times and delays accurately', () {
      final flight = buildSampleFlight();
      expect(flight.schedule.departureDelayMinutes, 15);
      expect(flight.schedule.arrivalDelayMinutes, 15);
      expect(
        flight.schedule.scheduledDuration,
        const Duration(hours: 10, minutes: 20),
      );
    });

    test('Telemetry computes flight level and clamped progress percentage', () {
      final telemetry = buildSampleFlight().telemetry!;
      expect(telemetry.flightLevelLabel, 'FL380');
      expect(telemetry.progressPercent, closeTo(58.0, 0.001));

      final lowAlt = telemetry.copyWith(altitudeFt: 12000, progressFraction: 1.5);
      expect(lowAlt.flightLevelLabel, isNull);
      expect(lowAlt.progressPercent, 100.0);
    });

    test('OperationalStatus helpers reflect disruption and delay states', () {
      final delayed = OperationalStatus.forPhase(
        FlightPhase.delayOrCancellation,
        updatedAt: now,
        pillLabel: 'Delayed 1h 45m',
        delayMinutes: 105,
        disruptionReason: DisruptionReason.atcFlowControl,
        rebookingAvailable: true,
      );

      expect(delayed.isDelayed, isTrue);
      expect(delayed.isOnTime, isFalse);
      expect(delayed.isDisrupted, isTrue);
      expect(delayed.severity, StatusSeverity.critical);
    });

    test('VectorTimestamp enforces deterministic LWW ordering', () {
      final t1 = VectorTimestamp(
        modifiedAtUtc: now,
        deviceId: 'device-a',
        revision: 1,
      );
      final t2 = t1.increment(
        deviceId: 'device-b',
        atUtc: now.add(const Duration(seconds: 5)),
      );
      final tSameTimeHigherRev = VectorTimestamp(
        modifiedAtUtc: now,
        deviceId: 'device-a',
        revision: 2,
      );
      final tSameTimeSameRev = VectorTimestamp(
        modifiedAtUtc: now,
        deviceId: 'device-z',
        revision: 1,
      );

      expect(t2.isNewerThan(t1), isTrue);
      expect(tSameTimeHigherRev.isNewerThan(t1), isTrue);
      expect(tSameTimeSameRev.isNewerThan(t1), isTrue);
    });

    test('FlightBackupPayload round-trips versioned backup envelope', () {
      final flight = buildSampleFlight();
      final payload = FlightBackupPayload(
        exportedAt: now,
        deviceId: 'web-chrome-1',
        flights: <Flight>[flight],
      );

      final encoded = jsonEncode(payload.toJson());
      final decoded = FlightBackupPayload.fromJson(
        jsonDecode(encoded) as Map<String, dynamic>,
      );

      expect(decoded.schemaVersion, FlightBackupPayload.currentSchemaVersion);
      expect(decoded.deviceId, 'web-chrome-1');
      expect(decoded.flights, hasLength(1));
      expect(decoded.flights.first, equals(flight));
    });
  });
}
