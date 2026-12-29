import 'dart:convert';

import 'package:flight_tracker/core/utils/flight_notes_importer.dart';
import 'package:flight_tracker/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const importer = FlightNotesImporter();
  final now = DateTime.utc(2026, 12, 21, 18, 0);

  group('FlightNotesImporter', () {
    test('parses plain-text flight notes, Spanish/English months, aliases, and skips Not Taken by default', () {
      const notes = '''
# Flights
TIJ - CUN 2008 jul
SFO - SAN 2014 Dic
DUB - JKF 2014 Jun
DEN - DTW 2014 Sep - not taken, flat tire
SFO - MEX - 2024 Sept
SFO - DWF 2024 Feb
SEA - JUN - 2025 Jun
From: https://example.com/note
''';

      final result = importer.parse(notes, nowUtc: now);

      expect(result.flights, hasLength(6));
      expect(result.skippedNotTakenCount, 1);
      expect(result.unparsedLines, isEmpty);
      expect(
        result.normalizedAliases,
        containsAll(<String>['JKF → JFK', 'DWF → DFW', 'JUN → JNU']),
      );
      expect(result.totalMiles, greaterThan(7000));

      // Verify Spanish month "Dic" parsed to December 2014.
      final dicFlight = result.flights[1];
      expect(dicFlight.origin.iataCode, 'SFO');
      expect(dicFlight.destination.iataCode, 'SAN');
      expect(dicFlight.schedule.scheduledDeparture.year, 2014);
      expect(dicFlight.schedule.scheduledDeparture.month, 12);
    });

    test('includes Not Taken flights as canceled when includeNotTaken is true', () {
      const notes = 'SFO - JFK 2020 April - Not taken, Coronavirus';
      final result = importer.parse(
        notes,
        nowUtc: now,
        includeNotTaken: true,
      );

      expect(result.flights, hasLength(1));
      expect(result.flights.first.status.isCanceled, isTrue);
      expect(result.flights.first.status.pillLabel, 'Not Taken');
      expect(result.flights.first.passenger?.notes, 'Not taken, Coronavirus');
    });

    test('parses versioned FlightBackupPayload JSON cleanly', () {
      final parsedNotes = importer.parse('SFO - LHR 2025 Sep', nowUtc: now);
      final backup = FlightBackupPayload(
        exportedAt: now,
        deviceId: 'test-device',
        flights: parsedNotes.flights,
      );

      final result = importer.parse(
        jsonEncode(backup.toJson()),
        nowUtc: now,
      );

      expect(result.flights, hasLength(1));
      expect(result.flights.first.origin.iataCode, 'SFO');
      expect(result.flights.first.destination.iataCode, 'LHR');
    });
  });
}
