import '../models/flight.dart';
import '../models/sync_models.dart';

/// Modular cloud storage & synchronization contract separating the Flutter UI
/// and domain layer from backend-specific implementations (such as Google Drive
/// `appDataFolder`).
abstract class StorageProvider {
  /// Performs one-time setup (e.g. loading cached tokens and attempting silent
  /// auth without prompting the user).
  Future<void> initialize();

  /// Applies optional runtime configuration (such as a custom Web OAuth
  /// Client ID supplied in settings).
  void configure({String? webClientId}) {}

  /// Whether this provider currently holds valid authentication state.
  bool get isAuthenticated;

  /// Optional display identifier (e.g. Google account email) for the active
  /// authenticated user.
  String? get signedInAccount;

  /// Triggers interactive or silent authentication; returns `true` on success.
  Future<bool> authenticate();

  /// Serializes and uploads [flights] to the remote backup container.
  Future<void> uploadBackup(List<FlightRecord> flights);

  /// Downloads and deserializes the remote flight backup payload.
  /// Returns an empty list if no remote backup file exists yet.
  Future<List<FlightRecord>> downloadBackup();

  /// Permanently deletes the remote backup file(s) from the cloud container
  /// (e.g. removes `flighty_backup_v1.json` from Google Drive `appDataFolder`).
  Future<void> deleteBackup();

  /// Signs out and clears cached local credentials without deleting local or
  /// remote flight records.
  Future<void> signOut();

  /// Reactive stream emitting synchronization lifecycle updates.
  Stream<SyncStatus> get syncStateStream;
}
