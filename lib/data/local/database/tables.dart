import 'package:drift/drift.dart';

/// Cached airports table indexed by 3-letter IATA code.
@DataClassName('AirportRow')
class AirportsTable extends Table {
  @override
  String get tableName => 'airports';

  TextColumn get iataCode => text().withLength(min: 3, max: 3)();
  TextColumn get icaoCode => text().nullable()();
  TextColumn get name => text()();
  TextColumn get city => text()();
  TextColumn get countryCode => text().withLength(min: 2, max: 2)();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get timezoneId => text()();
  IntColumn get utcOffsetMinutes => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {iataCode};
}

/// Primary offline-first flights table.
///
/// Combines indexed relational columns (for fast sorting, filtering, Passport
/// statistics, and LWW sync queries) with [payloadJson] for lossless storage of
/// nested domain value objects (`FlightSchedule`, `AirportLogistics`,
/// `Telemetry`, `InboundAircraftInfo`, `ConnectionInfo`, `PassengerInfo`).
@DataClassName('FlightRow')
class FlightsTable extends Table {
  @override
  String get tableName => 'flights';

  TextColumn get id => text()();
  TextColumn get airlineCode => text()();
  TextColumn get flightNumber => text()();
  @ReferenceName('departingFlights')
  TextColumn get originIata =>
      text().withLength(min: 3, max: 3).references(AirportsTable, #iataCode)();

  @ReferenceName('arrivingFlights')
  TextColumn get destinationIata =>
      text().withLength(min: 3, max: 3).references(AirportsTable, #iataCode)();
  DateTimeColumn get scheduledDepartureUtc => dateTime()();
  DateTimeColumn get scheduledArrivalUtc => dateTime()();
  TextColumn get phase => text()();
  TextColumn get severity => text()();
  RealColumn get distanceMiles => real().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAtUtc => dateTime()();
  DateTimeColumn get updatedAtUtc => dateTime()();

  // Record-level vector timestamp columns for LWW multi-device sync.
  DateTimeColumn get syncModifiedAtUtc => dateTime()();
  TextColumn get syncDeviceId => text()();
  IntColumn get syncRevision => integer().withDefault(const Constant(1))();

  // Lossless serialized domain payload.
  TextColumn get payloadJson => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Key-value metadata table for local device identity and Drive sync cursors.
@DataClassName('SyncMetadataRow')
class SyncMetadataTable extends Table {
  @override
  String get tableName => 'sync_metadata';

  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAtUtc => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
