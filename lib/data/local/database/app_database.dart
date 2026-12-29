import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// Cross-platform Drift SQLite / IndexedDB (WASM) local database.
///
/// Uses SQLite on iOS, Android, and desktop, and automatically selects
/// IndexedDB/OPFS via WebAssembly when running on Flutter Web.
@DriftDatabase(
  tables: <Type>[
    AirportsTable,
    FlightsTable,
    SyncMetadataTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openDefaultConnection());

  /// Convenience constructor for in-memory headless unit tests.
  factory AppDatabase.forTesting(QueryExecutor executor) =>
      AppDatabase(executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_flights_departure '
            'ON flights (is_deleted, is_archived, scheduled_departure_utc)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_flights_sync '
            'ON flights (sync_modified_at_utc, sync_revision)',
          );
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  static QueryExecutor _openDefaultConnection() {
    return driftDatabase(
      name: 'flight_tracker',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Airport queries
  // ---------------------------------------------------------------------------

  Future<void> upsertAirportRow(AirportsTableCompanion entry) {
    return into(airportsTable).insertOnConflictUpdate(entry);
  }

  Future<AirportRow?> getAirportRowByIata(String iataCode) {
    return (select(airportsTable)
          ..where((t) => t.iataCode.equals(iataCode.toUpperCase())))
        .getSingleOrNull();
  }

  Stream<List<AirportRow>> watchAllAirportRows() {
    return (select(airportsTable)
          ..orderBy(<OrderingTerm Function(AirportsTable)>[
            (t) => OrderingTerm.asc(t.iataCode),
          ]))
        .watch();
  }

  // ---------------------------------------------------------------------------
  // Flight queries
  // ---------------------------------------------------------------------------

  Future<void> upsertFlightRow(FlightsTableCompanion entry) {
    return into(flightsTable).insertOnConflictUpdate(entry);
  }

  Future<FlightRow?> getFlightRowById(String id) {
    return (select(flightsTable)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Stream<FlightRow?> watchFlightRowById(String id) {
    return (select(flightsTable)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  /// Watches upcoming and in-progress flights (not archived, not deleted),
  /// ordered chronologically by scheduled departure.
  Stream<List<FlightRow>> watchActiveFlightRows() {
    return (select(flightsTable)
          ..where((t) => t.isDeleted.equals(false) & t.isArchived.equals(false))
          ..orderBy(<OrderingTerm Function(FlightsTable)>[
            (t) => OrderingTerm.asc(t.scheduledDepartureUtc),
          ]))
        .watch();
  }

  /// Watches completed flights logged to the Passport (archived, not deleted),
  /// newest first.
  Stream<List<FlightRow>> watchArchivedFlightRows() {
    return (select(flightsTable)
          ..where((t) => t.isDeleted.equals(false) & t.isArchived.equals(true))
          ..orderBy(<OrderingTerm Function(FlightsTable)>[
            (t) => OrderingTerm.desc(t.scheduledDepartureUtc),
          ]))
        .watch();
  }

  /// Returns every flight row including soft-deleted tombstones so Drive sync
  /// can propagate deletions deterministically across devices.
  Future<List<FlightRow>> getAllFlightRowsForSync() {
    return (select(flightsTable)
          ..orderBy(<OrderingTerm Function(FlightsTable)>[
            (t) => OrderingTerm.desc(t.updatedAtUtc),
          ]))
        .get();
  }

  /// Computes cumulative Passport statistics over non-deleted archived flights.
  Future<double> getTotalLoggedMiles() async {
    final sumExp = flightsTable.distanceMiles.sum();
    final query = selectOnly(flightsTable)
      ..addColumns(<Expression<Object>>[sumExp])
      ..where(
        flightsTable.isDeleted.equals(false) &
            flightsTable.isArchived.equals(true),
      );
    final row = await query.getSingle();
    return row.read(sumExp) ?? 0.0;
  }

  Future<int> hardDeleteFlightRow(String id) {
    return (delete(flightsTable)..where((t) => t.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Sync metadata queries
  // ---------------------------------------------------------------------------

  Future<String?> getSyncMetadataValue(String key) async {
    final row = await (select(syncMetadataTable)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSyncMetadataValue(
    String key,
    String value, {
    DateTime? updatedAtUtc,
  }) {
    return into(syncMetadataTable).insertOnConflictUpdate(
      SyncMetadataTableCompanion(
        key: Value<String>(key),
        value: Value<String>(value),
        updatedAtUtc: Value<DateTime>((updatedAtUtc ?? DateTime.now()).toUtc()),
      ),
    );
  }
}
