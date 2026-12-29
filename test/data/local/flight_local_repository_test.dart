import 'package:drift/native.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/flight_local_repository.dart';
import 'package:flight_tracker/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late FlightLocalRepository repo;
  late DateTime fakeNow;

  const sfo = Airport(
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

  const lhr = Airport(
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

  const jfk = Airport(
    iataCode: 'JFK',
    icaoCode: 'KJFK',
    name: 'John F. Kennedy International Airport',
    city: 'New York',
    countryCode: 'US',
    latitude: 40.6413,
    longitude: -73.7781,
    timezoneId: 'America/New_York',
    utcOffsetMinutes: -300,
  );

  Flight buildFlight({
    required String id,
    required Airport origin,
    required Airport destination,
    required DateTime scheduledDeparture,
    String airlineCode = 'BA',
    String flightNumber = '286',
    double distanceMiles = 5367.0,
    bool isArchived = false,
    bool isDeleted = false,
    int revision = 1,
    String deviceId = 'device-local',
    DateTime? syncModifiedAt,
  }) {
    final modified = syncModifiedAt ?? scheduledDeparture;
    return Flight(
      id: id,
      airlineCode: airlineCode,
      flightNumber: flightNumber,
      origin: origin,
      destination: destination,
      aircraft: const Aircraft(
        model: 'Airbus A350-1000',
        tailNumber: 'G-XWBA',
        cruiseSpeedMph: 560,
        cruiseAltitudeFt: 38000,
      ),
      schedule: FlightSchedule(
        scheduledDeparture: scheduledDeparture,
        scheduledArrival:
            scheduledDeparture.add(const Duration(hours: 10, minutes: 20)),
      ),
      logistics: const AirportLogistics(
        departureTerminal: 'Intl T A',
        departureGate: 'A12',
      ),
      status: OperationalStatus.forPhase(
        isArchived ? FlightPhase.tripCompleted : FlightPhase.atGate,
        updatedAt: modified,
      ),
      distanceMiles: distanceMiles,
      isArchived: isArchived,
      isDeleted: isDeleted,
      createdAt: modified,
      updatedAt: modified,
      syncVersion: VectorTimestamp(
        modifiedAtUtc: modified,
        deviceId: deviceId,
        revision: revision,
      ),
    );
  }

  setUp(() {
    fakeNow = DateTime.utc(2026, 12, 21, 18, 0);
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = FlightLocalRepository(db, clock: () => fakeNow);
  });

  tearDown(() async {
    await db.close();
  });

  test('upserts flights alongside airports and emits reactive streams', () async {
    final earlier = buildFlight(
      id: 'flight-1',
      origin: sfo,
      destination: jfk,
      scheduledDeparture: DateTime.utc(2026, 12, 22, 14, 0),
      airlineCode: 'UA',
      flightNumber: '512',
      distanceMiles: 2586.0,
    );
    final later = buildFlight(
      id: 'flight-2',
      origin: sfo,
      destination: lhr,
      scheduledDeparture: DateTime.utc(2026, 12, 25, 19, 30),
    );

    await repo.upsertFlights(<Flight>[later, earlier]);

    // Airports should be auto-persisted cleanly.
    expect(await repo.getAirportByIata('SFO'), equals(sfo));
    expect(await repo.getAirportByIata('LHR'), equals(lhr));
    expect(await repo.getAirportByIata('JFK'), equals(jfk));

    // Active flights stream should return chronological order.
    final active = await repo.watchActiveFlights().first;
    expect(active.map((f) => f.id).toList(), <String>['flight-1', 'flight-2']);
    expect(active.first, equals(earlier));
  });

  test('archives flights into Passport and sums cumulative miles', () async {
    final flightA = buildFlight(
      id: 'flight-a',
      origin: sfo,
      destination: lhr,
      scheduledDeparture: DateTime.utc(2026, 11, 10, 19, 0),
      distanceMiles: 5367.0,
    );
    final flightB = buildFlight(
      id: 'flight-b',
      origin: sfo,
      destination: jfk,
      scheduledDeparture: DateTime.utc(2026, 12, 1, 15, 0),
      distanceMiles: 2586.0,
    );

    await repo.upsertFlights(<Flight>[flightA, flightB]);
    await repo.archiveFlight('flight-a');
    await repo.archiveFlight('flight-b');

    expect(await repo.watchActiveFlights().first, isEmpty);

    final archived = await repo.watchArchivedFlights().first;
    expect(archived.map((f) => f.id).toList(), <String>['flight-b', 'flight-a']);
    expect(await repo.getTotalLoggedMiles(), closeTo(7953.0, 0.01));
  });

  test('softDeleteFlight hides flight from active streams but preserves tombstone for sync', () async {
    final flight = buildFlight(
      id: 'flight-del',
      origin: sfo,
      destination: lhr,
      scheduledDeparture: DateTime.utc(2026, 12, 24, 19, 30),
    );
    await repo.upsertFlight(flight);

    final tombstoned = await repo.softDeleteFlight('flight-del');
    expect(tombstoned, isNotNull);
    expect(tombstoned!.isDeleted, isTrue);
    expect(tombstoned.syncVersion.revision, 2);

    expect(await repo.watchActiveFlights().first, isEmpty);

    final syncRecords = await repo.getAllFlightsForSync();
    expect(syncRecords, hasLength(1));
    expect(syncRecords.first.isDeleted, isTrue);
  });

  test('mergeRemoteFlights applies Last-Write-Wins (LWW) conflict resolution', () async {
    final baseTime = DateTime.utc(2026, 12, 20, 12, 0);
    final localFlight = buildFlight(
      id: 'flight-lww',
      origin: sfo,
      destination: lhr,
      scheduledDeparture: DateTime.utc(2026, 12, 28, 19, 30),
      revision: 2,
      deviceId: 'device-ios',
      syncModifiedAt: baseTime,
    );
    await repo.upsertFlight(localFlight);

    // Older remote update should be ignored.
    final staleRemote = localFlight.copyWith(
      logistics: const AirportLogistics(departureGate: 'Z99'),
      syncVersion: VectorTimestamp(
        modifiedAtUtc: baseTime.subtract(const Duration(minutes: 5)),
        deviceId: 'device-web',
        revision: 1,
      ),
    );
    expect(await repo.mergeRemoteFlights(<Flight>[staleRemote]), 0);
    expect(
      (await repo.getFlightById('flight-lww'))!.logistics.departureGate,
      'A12',
    );

    // Newer remote update should win cleanly.
    final newerRemote = localFlight.copyWith(
      logistics: const AirportLogistics(departureGate: 'B44'),
      syncVersion: VectorTimestamp(
        modifiedAtUtc: baseTime.add(const Duration(minutes: 10)),
        deviceId: 'device-web',
        revision: 3,
      ),
    );
    expect(await repo.mergeRemoteFlights(<Flight>[newerRemote]), 1);
    expect(
      (await repo.getFlightById('flight-lww'))!.logistics.departureGate,
      'B44',
    );
  });

  test('persists stable device ID and sync timestamp metadata', () async {
    final firstId = await repo.getOrCreateDeviceId();
    final secondId = await repo.getOrCreateDeviceId();
    expect(firstId, isNotEmpty);
    expect(secondId, equals(firstId));

    expect(await repo.getLastSyncedAt(), isNull);
    final syncedAt = DateTime.utc(2026, 12, 21, 18, 30);
    await repo.setLastSyncedAt(syncedAt);
    expect(await repo.getLastSyncedAt(), equals(syncedAt));
  });
}
