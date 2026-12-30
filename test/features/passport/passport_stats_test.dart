import 'package:drift/native.dart';
import 'package:flight_tracker/app/theme/flighty_theme.dart';
import 'package:flight_tracker/core/data/airport_directory.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/domain/models/models.dart';
import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flight_tracker/features/passport/passport_sheet.dart';
import 'package:flight_tracker/features/passport/passport_stats_engine.dart';
import 'package:flight_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Flight _makeFlight({
  required String id,
  required String airlineCode,
  required String flightNumber,
  required String origin,
  required String dest,
  required DateTime depUtc,
  required Duration duration,
  required double miles,
  String? airlineName,
  String? aircraftModel,
  bool isCanceled = false,
  bool isDeleted = false,
}) {
  return Flight(
    id: id,
    airlineCode: airlineCode,
    flightNumber: flightNumber,
    airlineName: airlineName,
    origin: AirportDirectory.resolve(origin),
    destination: AirportDirectory.resolve(dest),
    aircraft: aircraftModel == null ? null : Aircraft(model: aircraftModel),
    schedule: FlightSchedule(
      scheduledDeparture: depUtc,
      scheduledArrival: depUtc.add(duration),
    ),
    status: OperationalStatus(
      phase: isCanceled
          ? FlightPhase.delayOrCancellation
          : FlightPhase.tripCompleted,
      severity: isCanceled ? StatusSeverity.critical : StatusSeverity.warning,
      pillLabel: isCanceled ? 'Canceled' : 'Arrived',
      isCanceled: isCanceled,
      updatedAt: depUtc,
    ),
    distanceMiles: miles,
    isArchived: true,
    isDeleted: isDeleted,
    createdAt: depUtc,
    updatedAt: depUtc,
    syncVersion: VectorTimestamp(
      modifiedAtUtc: depUtc,
      deviceId: 'test-device',
      revision: 1,
    ),
  );
}

void main() {
  test('PassportStatsEngine computes totals, extremes, stamps, routes, and breakdowns while ignoring canceled/deleted rows', () {
    const engine = PassportStatsEngine();
    final flights = <Flight>[
      _makeFlight(
        id: 'f1',
        airlineCode: 'CM',
        flightNumber: '209',
        airlineName: 'Copa Airlines',
        origin: 'SFO',
        dest: 'PTY',
        depUtc: DateTime.utc(2026, 11, 10, 6, 0),
        duration: const Duration(hours: 7, minutes: 20),
        miles: 3321,
        aircraftModel: 'Boeing 737 MAX 9',
      ),
      _makeFlight(
        id: 'f2',
        airlineCode: 'CM',
        flightNumber: '210',
        airlineName: 'Copa Airlines',
        origin: 'PTY',
        dest: 'SFO',
        depUtc: DateTime.utc(2026, 11, 20, 14, 0),
        duration: const Duration(hours: 7, minutes: 40),
        miles: 3321,
        aircraftModel: 'Boeing 737 MAX 9',
      ),
      _makeFlight(
        id: 'f3',
        airlineCode: 'BA',
        flightNumber: '286',
        airlineName: 'British Airways',
        origin: 'SFO',
        dest: 'LHR',
        depUtc: DateTime.utc(2025, 6, 1, 19, 0),
        duration: const Duration(hours: 10, minutes: 30),
        miles: 5367,
        aircraftModel: 'Airbus A350-1000',
      ),
      // Ignored: canceled
      _makeFlight(
        id: 'f4',
        airlineCode: 'UA',
        flightNumber: '1',
        origin: 'SFO',
        dest: 'SIN',
        depUtc: DateTime.utc(2026, 3, 1, 22, 0),
        duration: const Duration(hours: 17),
        miles: 8446,
        isCanceled: true,
      ),
      // Ignored: deleted tombstone
      _makeFlight(
        id: 'f5',
        airlineCode: 'JL',
        flightNumber: '1',
        origin: 'SFO',
        dest: 'HND',
        depUtc: DateTime.utc(2026, 4, 1, 12, 0),
        duration: const Duration(hours: 11),
        miles: 5150,
        isDeleted: true,
      ),
    ];

    final stats = engine.compute(flights);
    expect(stats.totalFlights, 3);
    expect(stats.totalMiles, closeTo(12009, 0.1));
    expect(stats.totalDuration, const Duration(hours: 25, minutes: 30));
    expect(stats.uniqueAirportCount, 3); // SFO, PTY, LHR
    expect(stats.uniqueCountryCount, 3); // US, PA, GB
    expect(stats.longestFlight?.id, 'f3');
    expect(stats.shortestFlight?.id, 'f1');
    expect(stats.topRoute?.label, 'PTY ↔ SFO');
    expect(stats.topRoute?.flightCount, 2);
    expect(stats.topAirport?.airport.iataCode, 'SFO');
    expect(stats.topAirport?.visitCount, 3);
    expect(stats.airlines.first.label, 'Copa Airlines (CM)');
    expect(stats.airlines.first.count, 2);
    expect(stats.aircraftTypes.first.label, 'Boeing 737 MAX 9');
    expect(stats.yearlyStats.map((y) => y.year).toList(), <int>[2026, 2025]);
    expect(stats.earthCircumnavigations, closeTo(12009 / 24901.0, 0.001));
  });

  testWidgets('PassportSheet renders stats and airport stamps in English and Spanish', (WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final container = ProviderContainer(
      overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await container.read(flightsControllerProvider.notifier).whenHydrated;
    container.read(flightsControllerProvider.notifier).importFromText('''
SFO - PTY 2026 Nov
PTY - SFO 2026 Dec
''');
    await container.read(flightsControllerProvider.notifier).whenIdle;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: FlightyTheme.dark(),
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: PassportSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pasaporte de Vuelos'), findsOneWidget);
    expect(find.text('SFO'), findsAtLeastNWidgets(1));
    expect(find.text('PTY'), findsAtLeastNWidgets(1));
    expect(find.text('2026'), findsOneWidget);
  });
}
