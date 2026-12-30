import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/flight_local_repository.dart';
import '../../data/local/local_database_providers.dart';
import '../../data/remote/google_drive_storage_provider.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/storage_provider.dart';
import '../flights/state/flights_controller.dart';

/// Result of a [SyncController.syncNow] invocation.
class SyncOutcome {
  const SyncOutcome({
    required this.succeeded,
    required this.message,
    this.downloadedCount = 0,
    this.mergedFromRemoteCount = 0,
    this.uploaded = false,
    this.skipped = false,
  });

  final bool succeeded;
  final String message;
  final int downloadedCount;
  final int mergedFromRemoteCount;
  final bool uploaded;
  final bool skipped;
}

/// Reactive UI and preference state for optional Google Drive `appDataFolder`
/// synchronization.
///
/// Defaults to **disabled** (`isEnabled: false`) so the app stays strictly
/// local-only unless the user opts in via Cloud Sync settings.
class CloudSyncState {
  const CloudSyncState({
    this.isEnabled = false,
    this.autoSyncOnChange = true,
    this.webClientId,
    this.signedInEmail,
    this.isAuthenticated = false,
    this.status = const SyncStatus.idle(),
    this.isHydrated = false,
    this.lastMessage,
  });

  final bool isEnabled;
  final bool autoSyncOnChange;
  final String? webClientId;
  final String? signedInEmail;
  final bool isAuthenticated;
  final SyncStatus status;
  final bool isHydrated;
  final String? lastMessage;

  bool get isBusy => status.isBusy;

  CloudSyncState copyWith({
    bool? isEnabled,
    bool? autoSyncOnChange,
    String? webClientId,
    String? signedInEmail,
    bool? isAuthenticated,
    SyncStatus? status,
    bool? isHydrated,
    String? lastMessage,
    bool clearWebClientId = false,
    bool clearSignedInEmail = false,
    bool clearLastMessage = false,
  }) {
    return CloudSyncState(
      isEnabled: isEnabled ?? this.isEnabled,
      autoSyncOnChange: autoSyncOnChange ?? this.autoSyncOnChange,
      webClientId:
          clearWebClientId ? null : (webClientId ?? this.webClientId),
      signedInEmail:
          clearSignedInEmail ? null : (signedInEmail ?? this.signedInEmail),
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      status: status ?? this.status,
      isHydrated: isHydrated ?? this.isHydrated,
      lastMessage:
          clearLastMessage ? null : (lastMessage ?? this.lastMessage),
    );
  }
}

/// Modular [StorageProvider] Riverpod binding (defaults to
/// [GoogleDriveStorageProvider]; override in tests with an in-memory fake).
final storageProvider = Provider<StorageProvider>((ref) {
  final repo = ref.watch(flightLocalRepositoryProvider);
  final provider = GoogleDriveStorageProvider(
    deviceIdResolver: repo.getOrCreateDeviceId,
    cachedFileIdReader: repo.getDriveFileId,
    cachedFileIdWriter: repo.setDriveFileId,
  );
  ref.onDispose(provider.dispose);
  return provider;
});

/// Orchestrates user-controlled Google Drive `appDataFolder` preferences
/// (enable / disable / clear) and two-way Last-Write-Wins (LWW) conflict
/// resolution between local Drift SQLite/WASM storage and Google Drive.
class SyncController extends Notifier<CloudSyncState> {
  static const Duration _autoSyncDebounce = Duration(milliseconds: 1500);

  Completer<void> _hydrationCompleter = Completer<void>();
  Timer? _debounceTimer;
  bool _disposed = false;
  bool _syncInFlight = false;
  String? _driveFileId;

  /// Resolves once persisted sync preferences have loaded from Drift.
  Future<void> get whenHydrated => _hydrationCompleter.future;

  @override
  CloudSyncState build() {
    _disposed = false;
    _syncInFlight = false;
    _hydrationCompleter = Completer<void>();
    _debounceTimer?.cancel();

    ref.onDispose(() {
      _disposed = true;
      _debounceTimer?.cancel();
      _debounceTimer = null;
    });

    unawaited(_hydrate());
    return const CloudSyncState();
  }

  FlightLocalRepository? _tryReadRepo() {
    try {
      return ref.read(flightLocalRepositoryProvider);
    } catch (_) {
      return null;
    }
  }

  StorageProvider? _tryReadStorage() {
    try {
      return ref.read(storageProvider);
    } catch (_) {
      return null;
    }
  }

  Future<void> _hydrate() async {
    try {
      final repo = _tryReadRepo();
      final storage = _tryReadStorage();
      if (repo == null) {
        if (!_disposed) {
          state = state.copyWith(isHydrated: true);
        }
        return;
      }

      final prefs = await repo.loadSyncPreferences();
      final lastSyncedAt = await repo.getLastSyncedAt();
      final localCount = (await repo.getAllNonDeletedFlights()).length;
      if (_disposed) return;

      _driveFileId = prefs.driveFileId;
      storage?.configure(webClientId: prefs.webClientId);

      // Strictly opt-in: only initialize Google auth when user enabled sync.
      var authenticated = false;
      String? email = prefs.signedInEmail;
      if (prefs.driveSyncEnabled && storage != null) {
        try {
          await storage.initialize();
          authenticated = storage.isAuthenticated;
          email = storage.signedInAccount ?? email;
        } catch (e) {
          debugPrint('Silent Drive auth init skipped: $e');
        }
      }

      if (_disposed) return;
      state = CloudSyncState(
        isEnabled: prefs.driveSyncEnabled,
        autoSyncOnChange: prefs.autoSyncOnChange,
        webClientId: prefs.webClientId,
        signedInEmail: email,
        isAuthenticated: authenticated,
        status: SyncStatus(
          state: lastSyncedAt != null ? SyncState.synced : SyncState.idle,
          lastSyncedAt: lastSyncedAt,
          syncedRecordCount: localCount,
        ),
        isHydrated: true,
      );

      // If opted in and silently authenticated, run a quiet startup sync.
      if (prefs.driveSyncEnabled && authenticated && prefs.autoSyncOnChange) {
        unawaited(syncNow(interactive: false));
      }
    } catch (e) {
      debugPrint('Cloud sync hydration skipped: $e');
      if (!_disposed) {
        state = state.copyWith(isHydrated: true);
      }
    } finally {
      if (!_hydrationCompleter.isCompleted) {
        _hydrationCompleter.complete();
      }
    }
  }

  Future<void> _persistPreferences({
    required bool isEnabled,
    required bool autoSyncOnChange,
    required String? webClientId,
    required String? driveFileId,
    required String? signedInEmail,
  }) async {
    final repo = _tryReadRepo();
    if (repo == null) return;
    await repo.saveSyncPreferences(
      SyncPreferences(
        driveSyncEnabled: isEnabled,
        autoSyncOnChange: autoSyncOnChange,
        webClientId: webClientId,
        driveFileId: driveFileId,
        signedInEmail: signedInEmail,
      ),
    );
  }

  /// Saves an optional Google Cloud OAuth Web Client ID for Web Sign-In.
  Future<void> setWebClientId(String? value) async {
    final cleaned = value?.trim();
    final effective =
        (cleaned == null || cleaned.isEmpty) ? null : cleaned;

    _tryReadStorage()?.configure(webClientId: effective);
    state = state.copyWith(
      webClientId: effective,
      clearWebClientId: effective == null,
    );

    await _persistPreferences(
      isEnabled: state.isEnabled,
      autoSyncOnChange: state.autoSyncOnChange,
      webClientId: effective,
      driveFileId: _driveFileId,
      signedInEmail: state.signedInEmail,
    );
  }

  /// Enables or disables automatic background sync when flights change locally.
  Future<void> setAutoSyncOnChange(bool enabled) async {
    if (!enabled) {
      _debounceTimer?.cancel();
    }
    state = state.copyWith(autoSyncOnChange: enabled);
    await _persistPreferences(
      isEnabled: state.isEnabled,
      autoSyncOnChange: enabled,
      webClientId: state.webClientId,
      driveFileId: _driveFileId,
      signedInEmail: state.signedInEmail,
    );
  }

  /// Opts the user into Google Drive `appDataFolder` sync, authenticates with
  /// Google, persists the preference in Drift, and optionally runs an initial
  /// two-way sync right away.
  Future<SyncOutcome> enableDriveSync({bool syncImmediately = true}) async {
    final storage = _tryReadStorage();
    if (storage == null) {
      return const SyncOutcome(
        succeeded: false,
        message: 'Cloud storage provider is unavailable.',
      );
    }

    storage.configure(webClientId: state.webClientId);
    state = state.copyWith(
      status: state.status.copyWith(state: SyncState.authenticating),
      clearLastMessage: true,
    );

    try {
      var authed = storage.isAuthenticated;
      if (!authed) {
        authed = await storage.authenticate();
      }
      if (!authed) {
        state = state.copyWith(
          isEnabled: false,
          isAuthenticated: false,
          status: SyncStatus(
            state: SyncState.idle,
            lastSyncedAt: state.status.lastSyncedAt,
            syncedRecordCount: state.status.syncedRecordCount,
          ),
          lastMessage: 'Google Sign-In was canceled.',
        );
        return const SyncOutcome(
          succeeded: false,
          message: 'Google Sign-In was canceled.',
        );
      }

      final email = storage.signedInAccount ?? state.signedInEmail;
      state = state.copyWith(
        isEnabled: true,
        isAuthenticated: true,
        signedInEmail: email,
        status: SyncStatus(
          state: SyncState.idle,
          lastSyncedAt: state.status.lastSyncedAt,
          syncedRecordCount: state.status.syncedRecordCount,
        ),
        lastMessage: 'Google Drive sync enabled.',
      );

      await _persistPreferences(
        isEnabled: true,
        autoSyncOnChange: state.autoSyncOnChange,
        webClientId: state.webClientId,
        driveFileId: _driveFileId,
        signedInEmail: email,
      );

      if (syncImmediately) {
        return await syncNow(interactive: false);
      }
      return const SyncOutcome(
        succeeded: true,
        message: 'Google Drive sync enabled.',
      );
    } catch (e) {
      final msg = _formatError(e);
      state = state.copyWith(
        isEnabled: false,
        isAuthenticated: false,
        status: SyncStatus(
          state: SyncState.error,
          lastSyncedAt: state.status.lastSyncedAt,
          syncedRecordCount: state.status.syncedRecordCount,
          errorMessage: msg,
        ),
        lastMessage: msg,
      );
      await _persistPreferences(
        isEnabled: false,
        autoSyncOnChange: state.autoSyncOnChange,
        webClientId: state.webClientId,
        driveFileId: _driveFileId,
        signedInEmail: state.signedInEmail,
      );
      return SyncOutcome(succeeded: false, message: msg);
    }
  }

  /// Disables Google Drive sync (saved in Drift). Local flights are kept
  /// intact. Pass [signOut] = `true` to also disconnect cached Google auth.
  Future<void> disableDriveSync({bool signOut = false}) async {
    _debounceTimer?.cancel();
    final storage = _tryReadStorage();
    if (signOut && storage != null) {
      try {
        await storage.signOut();
      } catch (e) {
        debugPrint('Google sign-out skipped: $e');
      }
    }

    final nextEmail = signOut ? null : state.signedInEmail;
    state = state.copyWith(
      isEnabled: false,
      isAuthenticated: signOut ? false : state.isAuthenticated,
      signedInEmail: nextEmail,
      clearSignedInEmail: signOut,
      status: SyncStatus(
        state: SyncState.idle,
        lastSyncedAt: state.status.lastSyncedAt,
        syncedRecordCount: state.status.syncedRecordCount,
      ),
      lastMessage: signOut
          ? 'Google Drive sync disabled and signed out.'
          : 'Google Drive sync disabled. Local flights stay on this device.',
    );

    await _persistPreferences(
      isEnabled: false,
      autoSyncOnChange: state.autoSyncOnChange,
      webClientId: state.webClientId,
      driveFileId: _driveFileId,
      signedInEmail: nextEmail,
    );
  }

  /// Schedules a debounced silent background sync after local flight mutations.
  void scheduleAutoSync() {
    if (_disposed || !state.isEnabled || !state.autoSyncOnChange) return;
    final flightsState = ref.read(flightsControllerProvider);
    if (flightsState.isDemoData) return;

    _debounceTimer?.cancel();
    _debounceTimer = Timer(_autoSyncDebounce, () {
      if (!_disposed && state.isEnabled && state.autoSyncOnChange) {
        unawaited(syncNow(interactive: false));
      }
    });
  }

  /// Runs a full two-way Last-Write-Wins (LWW) sync cycle:
  /// 1. Waits for pending local Drift writes to flush.
  /// 2. Downloads `flighty_backup_v1.json` from Google Drive `appDataFolder`.
  /// 3. Merges remote records (including soft-delete tombstones) into Drift.
  /// 4. Uploads the merged snapshot back to Drive when local has newer changes.
  /// 5. Refreshes [FlightsController] when remote updates were applied.
  Future<SyncOutcome> syncNow({bool interactive = true}) async {
    if (_disposed) {
      return const SyncOutcome(
        succeeded: false,
        skipped: true,
        message: 'Sync controller disposed.',
      );
    }

    if (!state.isEnabled) {
      return const SyncOutcome(
        succeeded: false,
        skipped: true,
        message: 'Google Drive sync is disabled.',
      );
    }

    final flightsState = ref.read(flightsControllerProvider);
    if (flightsState.isDemoData) {
      const msg =
          'Demo Mode is active. Exit Demo Mode so sample flights are not uploaded to Google Drive.';
      state = state.copyWith(lastMessage: msg);
      return const SyncOutcome(
        succeeded: false,
        skipped: true,
        message: msg,
      );
    }

    if (_syncInFlight) {
      return const SyncOutcome(
        succeeded: false,
        skipped: true,
        message: 'Sync is already in progress.',
      );
    }

    final repo = _tryReadRepo();
    final storage = _tryReadStorage();
    if (repo == null || storage == null) {
      return const SyncOutcome(
        succeeded: false,
        message: 'Local database or cloud storage provider unavailable.',
      );
    }

    _syncInFlight = true;
    _debounceTimer?.cancel();
    storage.configure(webClientId: state.webClientId);

    try {
      // Flush all pending local Drift mutations before snapshotting.
      await ref.read(flightsControllerProvider.notifier).whenIdle;

      if (!storage.isAuthenticated) {
        if (!interactive) {
          await storage.initialize();
        }
        if (!storage.isAuthenticated) {
          if (!interactive) {
            return const SyncOutcome(
              succeeded: false,
              skipped: true,
              message: 'Sign in to Google Drive to sync.',
            );
          }
          state = state.copyWith(
            status: state.status.copyWith(state: SyncState.authenticating),
          );
          final authed = await storage.authenticate();
          if (!authed) {
            state = state.copyWith(
              isAuthenticated: false,
              status: SyncStatus(
                state: SyncState.idle,
                lastSyncedAt: state.status.lastSyncedAt,
                syncedRecordCount: state.status.syncedRecordCount,
              ),
              lastMessage: 'Google Sign-In was canceled.',
            );
            return const SyncOutcome(
              succeeded: false,
              message: 'Google Sign-In was canceled.',
            );
          }
        }
      }

      if (_disposed) {
        return const SyncOutcome(
          succeeded: false,
          skipped: true,
          message: 'Sync canceled.',
        );
      }

      state = state.copyWith(
        isAuthenticated: true,
        signedInEmail: storage.signedInAccount ?? state.signedInEmail,
        status: state.status.copyWith(
          state: SyncState.syncing,
          errorMessage: null,
        ),
        clearLastMessage: true,
      );

      // Step 1: Download remote snapshot from appDataFolder.
      final remoteFlights = await storage.downloadBackup();

      // Step 2: Merge remote -> local using LWW VectorTimestamp + tombstones.
      final appliedFromRemote = await repo.mergeRemoteFlights(remoteFlights);

      // Step 3: Read post-merge local state (including tombstones).
      final mergedLocal = await repo.getAllFlightsForSync();

      // Step 4: Upload back to Drive if local has records/revisions remote lacks.
      final shouldUpload = _needsRemoteUpload(
        localFlights: mergedLocal,
        remoteFlights: remoteFlights,
      );
      if (shouldUpload) {
        await storage.uploadBackup(mergedLocal);
      }

      final now = DateTime.now().toUtc();
      await repo.setLastSyncedAt(now);
      _driveFileId = await repo.getDriveFileId();

      final activeCount = mergedLocal.where((f) => !f.isDeleted).length;

      // Step 5: Reload FlightsController UI if remote updates changed Drift.
      if (appliedFromRemote > 0 && !_disposed) {
        await ref
            .read(flightsControllerProvider.notifier)
            .reloadFromLocalRepository();
      }

      final email = storage.signedInAccount ?? state.signedInEmail;
      await _persistPreferences(
        isEnabled: state.isEnabled,
        autoSyncOnChange: state.autoSyncOnChange,
        webClientId: state.webClientId,
        driveFileId: _driveFileId,
        signedInEmail: email,
      );

      final summary = _buildSummaryMessage(
        mergedFromRemote: appliedFromRemote,
        uploaded: shouldUpload,
        activeCount: activeCount,
      );

      if (!_disposed) {
        state = state.copyWith(
          isAuthenticated: true,
          signedInEmail: email,
          status: SyncStatus(
            state: SyncState.synced,
            lastSyncedAt: now,
            pendingChangesCount: 0,
            syncedRecordCount: activeCount,
          ),
          lastMessage: summary,
        );
      }

      return SyncOutcome(
        succeeded: true,
        message: summary,
        downloadedCount: remoteFlights.length,
        mergedFromRemoteCount: appliedFromRemote,
        uploaded: shouldUpload,
      );
    } on DriveSyncException catch (e) {
      if (!_disposed) {
        state = state.copyWith(
          status: SyncStatus(
            state: e.isOffline ? SyncState.offline : SyncState.error,
            lastSyncedAt: state.status.lastSyncedAt,
            syncedRecordCount: state.status.syncedRecordCount,
            errorMessage: e.message,
          ),
          lastMessage: e.message,
        );
      }
      return SyncOutcome(succeeded: false, message: e.message);
    } catch (e) {
      final msg = _formatError(e);
      if (!_disposed) {
        state = state.copyWith(
          status: SyncStatus(
            state: SyncState.error,
            lastSyncedAt: state.status.lastSyncedAt,
            syncedRecordCount: state.status.syncedRecordCount,
            errorMessage: msg,
          ),
          lastMessage: msg,
        );
      }
      return SyncOutcome(succeeded: false, message: msg);
    } finally {
      _syncInFlight = false;
    }
  }

  /// Permanently deletes `flighty_backup_v1.json` from Google Drive's hidden
  /// `appDataFolder` and clears local Drive sync cursors. Local flights stored
  /// in Drift remain completely untouched.
  Future<SyncOutcome> clearCloudBackup({
    bool disableSyncAfterClear = true,
  }) async {
    _debounceTimer?.cancel();
    final repo = _tryReadRepo();
    final storage = _tryReadStorage();
    if (repo == null || storage == null) {
      return const SyncOutcome(
        succeeded: false,
        message: 'Cloud storage provider unavailable.',
      );
    }

    storage.configure(webClientId: state.webClientId);
    state = state.copyWith(
      status: state.status.copyWith(state: SyncState.syncing),
      clearLastMessage: true,
    );

    try {
      if (!storage.isAuthenticated) {
        final authed = await storage.authenticate();
        if (!authed) {
          state = state.copyWith(
            status: SyncStatus(
              state: SyncState.idle,
              lastSyncedAt: state.status.lastSyncedAt,
              syncedRecordCount: state.status.syncedRecordCount,
            ),
            lastMessage: 'Sign in to Google Drive to clear cloud backup.',
          );
          return const SyncOutcome(
            succeeded: false,
            message: 'Sign in to Google Drive to clear cloud backup.',
          );
        }
      }

      await storage.deleteBackup();
      await repo.setDriveFileId(null);
      await repo.clearLastSyncedAt();
      _driveFileId = null;

      final nextEnabled = disableSyncAfterClear ? false : state.isEnabled;
      await _persistPreferences(
        isEnabled: nextEnabled,
        autoSyncOnChange: state.autoSyncOnChange,
        webClientId: state.webClientId,
        driveFileId: null,
        signedInEmail: state.signedInEmail,
      );

      final message = disableSyncAfterClear
          ? 'Google Drive appDataFolder backup deleted and sync disabled. Local flights were kept.'
          : 'Google Drive appDataFolder backup deleted. Local flights were kept.';

      if (!_disposed) {
        state = state.copyWith(
          isEnabled: nextEnabled,
          isAuthenticated: storage.isAuthenticated,
          status: const SyncStatus.idle(),
          lastMessage: message,
        );
      }
      return SyncOutcome(succeeded: true, message: message);
    } catch (e) {
      final msg = _formatError(e);
      if (!_disposed) {
        state = state.copyWith(
          status: SyncStatus(
            state: SyncState.error,
            lastSyncedAt: state.status.lastSyncedAt,
            syncedRecordCount: state.status.syncedRecordCount,
            errorMessage: msg,
          ),
          lastMessage: msg,
        );
      }
      return SyncOutcome(succeeded: false, message: msg);
    }
  }

  /// Returns `true` when [localFlights] contains any record absent from
  /// [remoteFlights] or with a newer/different [VectorTimestamp] or tombstone
  /// state, requiring an upload to keep Drive converged.
  @visibleForTesting
  static bool needsRemoteUpload({
    required List<Flight> localFlights,
    required List<Flight> remoteFlights,
  }) =>
      _needsRemoteUpload(
        localFlights: localFlights,
        remoteFlights: remoteFlights,
      );

  static bool _needsRemoteUpload({
    required List<Flight> localFlights,
    required List<Flight> remoteFlights,
  }) {
    if (localFlights.isEmpty && remoteFlights.isEmpty) return false;
    if (localFlights.length != remoteFlights.length) return true;

    final remoteById = <String, Flight>{
      for (final r in remoteFlights) r.id: r,
    };

    for (final local in localFlights) {
      final remote = remoteById[local.id];
      if (remote == null) return true;
      if (local.syncVersion != remote.syncVersion) return true;
      if (local.isDeleted != remote.isDeleted) return true;
      if (local.isArchived != remote.isArchived) return true;
    }
    return false;
  }

  static String _buildSummaryMessage({
    required int mergedFromRemote,
    required bool uploaded,
    required int activeCount,
  }) {
    if (mergedFromRemote > 0 && uploaded) {
      return 'Synced $activeCount flights ($mergedFromRemote updated from Drive, local changes uploaded).';
    }
    if (mergedFromRemote > 0) {
      return 'Downloaded $mergedFromRemote update${mergedFromRemote == 1 ? '' : 's'} from Google Drive.';
    }
    if (uploaded) {
      return 'Backed up $activeCount flight${activeCount == 1 ? '' : 's'} to Google Drive.';
    }
    return 'Already up to date ($activeCount flight${activeCount == 1 ? '' : 's'}).';
  }

  static String _formatError(Object error) {
    if (error is DriveSyncException) return error.message;
    if (error is StateError) return error.message;
    final raw = error.toString();
    return raw.startsWith('Exception: ') ? raw.substring(11) : raw;
  }
}

final syncControllerProvider =
    NotifierProvider<SyncController, CloudSyncState>(SyncController.new);
