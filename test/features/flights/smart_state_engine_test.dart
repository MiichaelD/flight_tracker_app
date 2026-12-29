import 'package:flight_tracker/features/flights/data/sample_flights.dart';
import 'package:flight_tracker/features/flights/engine/smart_state_engine.dart';
import 'package:flight_tracker/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = SmartStateEngine();
  final referenceNow = DateTime.utc(2026, 12, 21, 18, 0);
  final sampleFlight = SampleFlights.buildInitialFlights(referenceNow).first;

  group('SmartStateEngine (15 Smart States)', () {
    test('evaluates every one of the 15 FlightPhase states cleanly', () {
      for (final phase in FlightPhase.values) {
        final state = engine.evaluate(
          flight: sampleFlight,
          nowUtc: referenceNow,
          phaseOverride: phase,
        );

        expect(state.phase, phase);
        expect(state.pillLabel, isNotEmpty);
        expect(state.primaryCell.label, isNotEmpty);
        expect(state.primaryCell.value, isNotEmpty);
        expect(state.secondaryCell.label, isNotEmpty);
        expect(state.secondaryCell.value, isNotEmpty);
        expect(state.tertiaryCell.label, isNotEmpty);
        expect(state.tertiaryCell.value, isNotEmpty);
        expect(state.totalDistanceMiles, greaterThan(5000));
      }
    });

    test('automatically transitions across pre-flight, airborne, and post-flight phases', () {
      final dep = DateTime.utc(2026, 12, 25, 19, 0);
      final arr = dep.add(const Duration(hours: 10));
      final flight = sampleFlight.copyWith(
        schedule: FlightSchedule(
          scheduledDeparture: dep,
          scheduledArrival: arr,
        ),
        status: OperationalStatus.forPhase(FlightPhase.farOut, updatedAt: dep),
        isArchived: false,
      );

      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.subtract(const Duration(days: 3)),
            )
            .phase,
        FlightPhase.farOut,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.subtract(const Duration(hours: 12)),
            )
            .phase,
        FlightPhase.checkInWindow,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.subtract(const Duration(hours: 5)),
            )
            .phase,
        FlightPhase.headToAirport,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.subtract(const Duration(hours: 2)),
            )
            .phase,
        FlightPhase.inboundAircraftTracking,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.subtract(const Duration(minutes: 60)),
            )
            .phase,
        FlightPhase.atGate,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.subtract(const Duration(minutes: 30)),
            )
            .phase,
        FlightPhase.boardingActive,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.subtract(const Duration(minutes: 10)),
            )
            .phase,
        FlightPhase.taxiingAndDeparture,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.add(const Duration(minutes: 30)),
            )
            .phase,
        FlightPhase.airborneClimb,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.add(const Duration(hours: 5)),
            )
            .phase,
        FlightPhase.inFlightCruising,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: dep.add(const Duration(hours: 9, minutes: 20)),
            )
            .phase,
        FlightPhase.descentAndApproach,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: arr.add(const Duration(minutes: 5)),
            )
            .phase,
        FlightPhase.landedAndTaxiToGate,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: arr.add(const Duration(minutes: 25)),
            )
            .phase,
        FlightPhase.connectionAssistant,
      );
      expect(
        engine
            .evaluate(
              flight: flight,
              nowUtc: arr.add(const Duration(hours: 2)),
            )
            .phase,
        FlightPhase.tripCompleted,
      );
    });

    test('triggers Phase 15 disruption when delayed >= 45m or canceled', () {
      final dep = DateTime.utc(2026, 12, 25, 19, 0);
      final delayedFlight = sampleFlight.copyWith(
        schedule: FlightSchedule(
          scheduledDeparture: dep,
          scheduledArrival: dep.add(const Duration(hours: 10)),
        ),
        status: OperationalStatus.forPhase(
          FlightPhase.atGate,
          updatedAt: dep.subtract(const Duration(hours: 1)),
          delayMinutes: 105,
          disruptionReason: DisruptionReason.atcFlowControl,
        ),
      );

      final result = engine.evaluate(
        flight: delayedFlight,
        nowUtc: dep.subtract(const Duration(hours: 1)),
      );
      expect(result.phase, FlightPhase.delayOrCancellation);
      expect(result.severity, StatusSeverity.critical);
      expect(result.pillLabel, 'Delayed 1h 45m');
    });
  });
}
