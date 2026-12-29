import 'package:drift/native.dart';
import 'package:flight_tracker/data/local/database/app_database.dart';
import 'package:flight_tracker/data/local/flight_local_repository.dart';
import 'package:flight_tracker/data/local/local_database_providers.dart';
import 'package:flight_tracker/domain/models/models.dart';
import 'package:flight_tracker/features/flights/state/flights_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FlightsController persists flights, edits, tombstones, and UI state across restarts', () async {
    final sharedDb = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(sharedDb.close);

    // --- Session 1: User imports flights, edits one, deletes one, slices date ---
    final session1 = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(sharedDb),
      ],
    );
    final notifier1 = session1.read(flightsControllerProvider.notifier);
    await notifier1.whenHydrated;

    notifier1.importFromText('''
SFO - MEX 2025 Nov
SFO - PTY 2026 Nov
PTY - SFO 2026 Dec
''');
    await notifier1.whenIdle;

    var state1 = session1.read(flightsControllerProvider);
    expect(state1.flights, hasLength(3));

    // Edit the newest flight's comment
    final target = state1.flights.first;
    notifier1.updateFlight(
      target.copyWith(
        passenger: const PassengerInfo(notes: 'Persisted memo'),
      ),
    );

    // Delete the 2025 flight (soft-delete tombstone!)
    final oldFlight = state1.flights.last;
    notifier1.deleteFlight(oldFlight.id);

    // Apply a date slice and filter
    notifier1.setDateRange(
      startUtc: DateTime.utc(2026, 1, 1),
      endUtc: DateTime.utc(2026, 12, 31),
      label: '2026',
    );
    notifier1.setFilter(FlightListFilter.all);
    await notifier1.whenIdle;

    // Verify tombstone exists in sync query even though hidden from UI
    final syncRecords = await FlightLocalRepository(sharedDb).getAllFlightsForSync();
    expect(syncRecords.where((f) => f.isDeleted), hasLength(1));

    session1.dispose();

    // --- Session 2: Fresh app boot hydrates everything from Drift ---
    final session2 = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(sharedDb),
      ],
    );
    addTearDown(session2.dispose);

    final notifier2 = session2.read(flightsControllerProvider.notifier);
    await notifier2.whenHydrated;

    final state2 = session2.read(flightsControllerProvider);
    expect(state2.isHydrated, isTrue);
    expect(state2.flights, hasLength(2));
    expect(state2.flights.first.passenger?.notes, 'Persisted memo');
    expect(state2.hasDateFilter, isTrue);
    expect(state2.dateSliceLabel, '2026');
    expect(state2.dateRangeStartUtc, DateTime.utc(2026, 1, 1));

    // Loading Demo Mode stays strictly in-memory and must NOT overwrite Drift!
    notifier2.loadDemoFlights();
    await notifier2.whenIdle;
    final stillStored =
        await FlightLocalRepository(sharedDb).getAllNonDeletedFlights();
    expect(stillStored, hasLength(2));
    expect(stillStored.first.passenger?.notes, 'Persisted memo');
  });
}
