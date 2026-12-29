import '../models/flight.dart';
import '../models/sync_models.dart';

/// Modular cloud storage & synchronization contract separating the Flutter UI
/// and domain layer from backend-specific implementations (such as Google Drive
/// `appDataFolder`).
abstract class StorageProvider {
  /// Performs one-time setup (e.g. loading cached tokens and restoring silent auth).
  Future<void> initialize();

  /// Triggers interactive or silent authentication; returns `true` on success.
  Future<bool> authenticate();

  /// Serializes and uploads [flights] to the remote backup container.
  Future<void> uploadBackup(List<FlightRecord> flights);

  /// Downloads and deserializes the remote flight backup payload.
  Future<List<FlightRecord>> downloadBackup();

  /// Reactive stream emitting synchronization lifecycle updates.
  Stream<SyncStatus> get syncStateStream;
}
