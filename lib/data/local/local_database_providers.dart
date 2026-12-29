import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/models.dart';
import 'database/app_database.dart';
import 'flight_local_repository.dart';

/// Singleton Drift database provider; override in tests with an in-memory DB.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Offline-first local repository wrapping [AppDatabase].
final flightLocalRepositoryProvider = Provider<FlightLocalRepository>((ref) {
  return FlightLocalRepository(ref.watch(appDatabaseProvider));
});

/// Reactive stream of upcoming and currently active flights.
final activeFlightsProvider = StreamProvider<List<Flight>>((ref) {
  return ref.watch(flightLocalRepositoryProvider).watchActiveFlights();
});

/// Reactive stream of archived flights logged to the Passport.
final archivedFlightsProvider = StreamProvider<List<Flight>>((ref) {
  return ref.watch(flightLocalRepositoryProvider).watchArchivedFlights();
});

/// Reactive stream watching a single flight by its UUID.
final flightByIdProvider =
    StreamProvider.family<Flight?, String>((ref, String id) {
  return ref.watch(flightLocalRepositoryProvider).watchFlightById(id);
});
