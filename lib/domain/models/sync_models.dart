import 'flight.dart';

/// Lifecycle states emitted by a [StorageProvider] during Google Drive sync.
enum SyncState {
  idle,
  authenticating,
  syncing,
  synced,
  offline,
  conflict,
  error;

  static SyncState fromName(String? value) {
    return SyncState.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SyncState.idle,
    );
  }
}

/// Snapshot of cloud backup and synchronization health.
class SyncStatus {
  const SyncStatus({
    required this.state,
    this.lastSyncedAt,
    this.pendingChangesCount = 0,
    this.syncedRecordCount = 0,
    this.errorMessage,
  });

  const SyncStatus.idle()
      : state = SyncState.idle,
        lastSyncedAt = null,
        pendingChangesCount = 0,
        syncedRecordCount = 0,
        errorMessage = null;

  final SyncState state;
  final DateTime? lastSyncedAt;
  final int pendingChangesCount;
  final int syncedRecordCount;
  final String? errorMessage;

  bool get isBusy =>
      state == SyncState.authenticating || state == SyncState.syncing;

  bool get hasError => state == SyncState.error;

  SyncStatus copyWith({
    SyncState? state,
    DateTime? lastSyncedAt,
    int? pendingChangesCount,
    int? syncedRecordCount,
    String? errorMessage,
  }) {
    return SyncStatus(
      state: state ?? this.state,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      pendingChangesCount: pendingChangesCount ?? this.pendingChangesCount,
      syncedRecordCount: syncedRecordCount ?? this.syncedRecordCount,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SyncStatus &&
        other.state == state &&
        other.lastSyncedAt == lastSyncedAt &&
        other.pendingChangesCount == pendingChangesCount &&
        other.syncedRecordCount == syncedRecordCount &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(
        state,
        lastSyncedAt,
        pendingChangesCount,
        syncedRecordCount,
        errorMessage,
      );

  @override
  String toString() =>
      'SyncStatus(state: ${state.name}, pending: $pendingChangesCount, synced: $syncedRecordCount)';
}

/// Record-level vector timestamp used for deterministic Last-Write-Wins (LWW)
/// conflict resolution across Mobile and Web devices.
class VectorTimestamp implements Comparable<VectorTimestamp> {
  const VectorTimestamp({
    required this.modifiedAtUtc,
    required this.deviceId,
    this.revision = 1,
  });

  /// UTC wall-clock timestamp when the record was last mutated.
  final DateTime modifiedAtUtc;

  /// Stable identifier of the device that authored this mutation.
  final String deviceId;

  /// Monotonically increasing logical revision counter for this record.
  final int revision;

  /// Produces the next logical revision authored by [deviceId] at [atUtc].
  VectorTimestamp increment({
    required String deviceId,
    required DateTime atUtc,
  }) {
    return VectorTimestamp(
      modifiedAtUtc: atUtc.toUtc(),
      deviceId: deviceId,
      revision: revision + 1,
    );
  }

  /// Deterministic LWW ordering:
  /// 1. Newer UTC modification timestamp wins.
  /// 2. Higher logical [revision] breaks timestamp ties.
  /// 3. Lexicographical [deviceId] breaks simultaneous ties deterministically.
  @override
  int compareTo(VectorTimestamp other) {
    final timeDiff = modifiedAtUtc.toUtc().compareTo(other.modifiedAtUtc.toUtc());
    if (timeDiff != 0) return timeDiff;

    final revDiff = revision.compareTo(other.revision);
    if (revDiff != 0) return revDiff;

    return deviceId.compareTo(other.deviceId);
  }

  bool isNewerThan(VectorTimestamp other) => compareTo(other) > 0;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'modifiedAtUtc': modifiedAtUtc.toUtc().toIso8601String(),
      'deviceId': deviceId,
      'revision': revision,
    };
  }

  factory VectorTimestamp.fromJson(Map<String, dynamic> json) {
    return VectorTimestamp(
      modifiedAtUtc: DateTime.parse(json['modifiedAtUtc'] as String).toUtc(),
      deviceId: json['deviceId'] as String,
      revision: (json['revision'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VectorTimestamp &&
        other.modifiedAtUtc.toUtc() == modifiedAtUtc.toUtc() &&
        other.deviceId == deviceId &&
        other.revision == revision;
  }

  @override
  int get hashCode => Object.hash(modifiedAtUtc.toUtc(), deviceId, revision);

  @override
  String toString() =>
      'VectorTimestamp(utc: ${modifiedAtUtc.toUtc().toIso8601String()}, rev: $revision, device: $deviceId)';
}

/// Versioned JSON envelope serialized to Google Drive `appDataFolder`
/// (e.g. `flighty_backup_v1.json`).
class FlightBackupPayload {
  const FlightBackupPayload({
    required this.exportedAt,
    required this.deviceId,
    required this.flights,
    this.schemaVersion = currentSchemaVersion,
  });

  static const int currentSchemaVersion = 1;
  static const String defaultFileName = 'flighty_backup_v1.json';

  final int schemaVersion;
  final DateTime exportedAt;
  final String deviceId;
  final List<Flight> flights;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'schemaVersion': schemaVersion,
      'exportedAt': exportedAt.toUtc().toIso8601String(),
      'deviceId': deviceId,
      'flights': flights.map((f) => f.toJson()).toList(growable: false),
    };
  }

  factory FlightBackupPayload.fromJson(Map<String, dynamic> json) {
    final rawFlights = (json['flights'] as List<dynamic>? ?? const <dynamic>[])
        .cast<Map<String, dynamic>>();
    return FlightBackupPayload(
      schemaVersion:
          (json['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
      exportedAt: DateTime.parse(json['exportedAt'] as String).toUtc(),
      deviceId: (json['deviceId'] as String?) ?? 'unknown',
      flights: rawFlights.map(Flight.fromJson).toList(growable: false),
    );
  }
}
