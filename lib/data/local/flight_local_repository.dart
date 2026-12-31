import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/models.dart';
import 'database/app_database.dart';

/// Lightweight UI preferences persisted inside Drift's `sync_metadata` table
/// (Option 1 "All DB" — zero extra plugins, atomic with flights/airports).
class PersistedUiState {
  const PersistedUiState({
    this.filterName,
    this.selectedFlightId,
    this.dateRangeStartUtc,
    this.dateRangeEndUtc,
    this.dateSliceLabel,
    this.linkedFeedUrl,
    this.linkedFeedTitle,
    this.selectedAirports = const <String>[],
    this.selectedRoutes = const <String>[],
    this.selectedYears = const <int>[],
  });

  final String? filterName;
  final String? selectedFlightId;
  final DateTime? dateRangeStartUtc;
  final DateTime? dateRangeEndUtc;
  final String? dateSliceLabel;
  final String? linkedFeedUrl;
  final String? linkedFeedTitle;
  final List<String> selectedAirports;
  final List<String> selectedRoutes;
  final List<int> selectedYears;
}

/// User-controlled Google Drive `appDataFolder` sync preferences persisted
/// atomically inside Drift's `sync_metadata` table.
///
/// Defaults to **disabled** (`driveSyncEnabled: false`) so the app stays 100%
/// local/offline-first unless the user explicitly opts in.
class SyncPreferences {
  const SyncPreferences({
    this.driveSyncEnabled = false,
    this.autoSyncOnChange = true,
    this.webClientId,
    this.driveFileId,
    this.signedInEmail,
  });

  final bool driveSyncEnabled;
  final bool autoSyncOnChange;
  final String? webClientId;
  final String? driveFileId;
  final String? signedInEmail;

  SyncPreferences copyWith({
    bool? driveSyncEnabled,
    bool? autoSyncOnChange,
    String? webClientId,
    String? driveFileId,
    String? signedInEmail,
    bool clearWebClientId = false,
    bool clearDriveFileId = false,
    bool clearSignedInEmail = false,
  }) {
    return SyncPreferences(
      driveSyncEnabled: driveSyncEnabled ?? this.driveSyncEnabled,
      autoSyncOnChange: autoSyncOnChange ?? this.autoSyncOnChange,
      webClientId:
          clearWebClientId ? null : (webClientId ?? this.webClientId),
      driveFileId:
          clearDriveFileId ? null : (driveFileId ?? this.driveFileId),
      signedInEmail:
          clearSignedInEmail ? null : (signedInEmail ?? this.signedInEmail),
    );
  }
}

/// Offline-first local repository translating between Drift SQLite/IndexedDB
/// rows and immutable domain [Flight] / [Airport] entities.
class FlightLocalRepository {
  FlightLocalRepository(
    this._db, {
    Uuid? uuid,
    DateTime Function()? clock,
  })  : _uuid = uuid ?? const Uuid(),
        _clock = clock ?? (() => DateTime.now().toUtc());

  static const String _deviceIdMetaKey = 'device_id';
  static const String _lastSyncedAtMetaKey = 'last_synced_at_utc';
  static const String _uiFilterKey = 'ui_filter';
  static const String _uiSelectedFlightIdKey = 'ui_selected_flight_id';
  static const String _uiDateStartKey = 'ui_date_slice_start_utc';
  static const String _uiDateEndKey = 'ui_date_slice_end_utc';
  static const String _uiDateLabelKey = 'ui_date_slice_label';
  static const String _linkedFeedUrlKey = 'linked_feed_url';
  static const String _linkedFeedTitleKey = 'linked_feed_title';
  static const String _driveSyncEnabledKey = 'drive_sync_enabled';
  static const String _driveAutoSyncKey = 'drive_auto_sync_on_change';
  static const String _driveWebClientIdKey = 'drive_web_client_id';
  static const String _driveFileIdKey = 'drive_file_id';
  static const String _driveSignedInEmailKey = 'drive_signed_in_email';
  static const String _uiLocaleKey = 'ui_locale';
  static const String _liveActivityEnabledKey = 'live_activity_enabled';
  static const String _uiSelectedAirportsKey = 'ui_selected_airports';
  static const String _uiSelectedRoutesKey = 'ui_selected_routes';
  static const String _uiSelectedYearsKey = 'ui_selected_years';
  static const String _uiThemeModeKey = 'ui_theme_mode';
  static const String _liveWeatherEnabledKey = 'live_weather_enabled';
  static const String _enrichmentProviderKey = 'enrichment_provider';
  static const String _enrichmentApiKey = 'enrichment_api_key';
  static const String _mapBaseStyleKey = 'map_base_style';
  static const String _mapWeatherLayerKey = 'map_weather_layer';
  static const String _mapShowTerminatorKey = 'map_show_terminator';
  static const String _favoriteAirportsKey = 'favorite_airports';
  static const String _yearInReviewBannerCollapsedKey =
      'year_in_review_banner_collapsed';

  final AppDatabase _db;
  final Uuid _uuid;
  final DateTime Function() _clock;

  // ---------------------------------------------------------------------------
  // Device & Sync Metadata
  // ---------------------------------------------------------------------------

  /// Returns a stable per-install device identifier used in [VectorTimestamp].
  Future<String> getOrCreateDeviceId() async {
    final existing = await _db.getSyncMetadataValue(_deviceIdMetaKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final generated = _uuid.v4();
    await _db.setSyncMetadataValue(
      _deviceIdMetaKey,
      generated,
      updatedAtUtc: _clock(),
    );
    return generated;
  }

  Future<DateTime?> getLastSyncedAt() async {
    final raw = await _db.getSyncMetadataValue(_lastSyncedAtMetaKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  Future<void> setLastSyncedAt(DateTime timestampUtc) {
    return _db.setSyncMetadataValue(
      _lastSyncedAtMetaKey,
      timestampUtc.toUtc().toIso8601String(),
      updatedAtUtc: _clock(),
    );
  }

  Future<void> clearLastSyncedAt() {
    return _db.setSyncMetadataValue(
      _lastSyncedAtMetaKey,
      '',
      updatedAtUtc: _clock(),
    );
  }

  /// Loads user-controlled Google Drive sync preferences from `sync_metadata`.
  Future<SyncPreferences> loadSyncPreferences() async {
    Future<String?> readNonEmpty(String key) async {
      final v = await _db.getSyncMetadataValue(key);
      return (v == null || v.isEmpty) ? null : v;
    }

    final enabledRaw = await readNonEmpty(_driveSyncEnabledKey);
    final autoRaw = await readNonEmpty(_driveAutoSyncKey);

    return SyncPreferences(
      driveSyncEnabled: enabledRaw == 'true',
      autoSyncOnChange: autoRaw == null ? true : autoRaw == 'true',
      webClientId: await readNonEmpty(_driveWebClientIdKey),
      driveFileId: await readNonEmpty(_driveFileIdKey),
      signedInEmail: await readNonEmpty(_driveSignedInEmailKey),
    );
  }

  /// Persists user-controlled Google Drive sync preferences atomically.
  Future<void> saveSyncPreferences(SyncPreferences prefs) {
    final now = _clock();
    return _db.transaction(() async {
      await _db.setSyncMetadataValue(
        _driveSyncEnabledKey,
        prefs.driveSyncEnabled ? 'true' : 'false',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _driveAutoSyncKey,
        prefs.autoSyncOnChange ? 'true' : 'false',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _driveWebClientIdKey,
        prefs.webClientId?.trim() ?? '',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _driveFileIdKey,
        prefs.driveFileId?.trim() ?? '',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _driveSignedInEmailKey,
        prefs.signedInEmail?.trim() ?? '',
        updatedAtUtc: now,
      );
    });
  }

  Future<String?> getDriveFileId() async {
    final v = await _db.getSyncMetadataValue(_driveFileIdKey);
    return (v == null || v.isEmpty) ? null : v;
  }

  Future<void> setDriveFileId(String? fileId) {
    return _db.setSyncMetadataValue(
      _driveFileIdKey,
      fileId?.trim() ?? '',
      updatedAtUtc: _clock(),
    );
  }

  /// Reads the persisted user language code (`en`, `es`, or `null` for system).
  Future<String?> getAppLocaleCode() async {
    final v = await _db.getSyncMetadataValue(_uiLocaleKey);
    return (v == null || v.isEmpty) ? null : v;
  }

  /// Saves the preferred app language code (`null` resets to system default).
  Future<void> setAppLocaleCode(String? code) {
    return _db.setSyncMetadataValue(
      _uiLocaleKey,
      code?.trim().toLowerCase() ?? '',
      updatedAtUtc: _clock(),
    );
  }

  /// Reads the persisted user theme preference (`light`, `dark`, or `null` for system).
  Future<String?> getAppThemeMode() async {
    final v = await _db.getSyncMetadataValue(_uiThemeModeKey);
    return (v == null || v.isEmpty) ? null : v;
  }

  /// Persists the preferred app theme mode (`null` resets to system default).
  Future<void> setAppThemeMode(String? mode) {
    return _db.setSyncMetadataValue(
      _uiThemeModeKey,
      mode?.trim().toLowerCase() ?? '',
      updatedAtUtc: _clock(),
    );
  }

  /// Reads whether native Live Activities / Ongoing Notifications are enabled.
  Future<bool> getLiveActivityEnabled() async {
    final v = await _db.getSyncMetadataValue(_liveActivityEnabledKey);
    return v == 'true';
  }

  /// Persists the opt-in preference for native Live Activities / Ongoing
  /// Notifications inside `sync_metadata`.
  Future<void> setLiveActivityEnabled(bool enabled) {
    return _db.setSyncMetadataValue(
      _liveActivityEnabledKey,
      enabled ? 'true' : 'false',
      updatedAtUtc: _clock(),
    );
  }

  /// Reads whether keyless online aviation weather & ADS-B intelligence is enabled.
  Future<bool> getLiveWeatherEnabled() async {
    final v = await _db.getSyncMetadataValue(_liveWeatherEnabledKey);
    return v == null || v.isEmpty ? true : v == 'true';
  }

  Future<void> setLiveWeatherEnabled(bool enabled) {
    return _db.setSyncMetadataValue(
      _liveWeatherEnabledKey,
      enabled ? 'true' : 'false',
      updatedAtUtc: _clock(),
    );
  }

  /// Reads optional user-supplied aviation API provider & key for M13 enrichment.
  Future<({String provider, String? apiKey})> loadEnrichmentConfig() async {
    final provider = await _db.getSyncMetadataValue(_enrichmentProviderKey);
    final apiKey = await _db.getSyncMetadataValue(_enrichmentApiKey);
    return (
      provider: (provider == null || provider.isEmpty) ? 'opensky' : provider,
      apiKey: (apiKey == null || apiKey.isEmpty) ? null : apiKey,
    );
  }

  Future<void> saveEnrichmentConfig({
    required String provider,
    String? apiKey,
  }) {
    final now = _clock();
    return _db.transaction(() async {
      await _db.setSyncMetadataValue(
        _enrichmentProviderKey,
        provider.trim().toLowerCase(),
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _enrichmentApiKey,
        apiKey?.trim() ?? '',
        updatedAtUtc: now,
      );
    });
  }

  /// Reads persisted M15 map layer preferences (`adaptive`/`satellite`/`terrain`,
  /// weather radar mode, and solar terminator toggle).
  Future<({String baseStyle, String weatherLayer, bool showTerminator})>
      loadMapLayerPreferences() async {
    final style = await _db.getSyncMetadataValue(_mapBaseStyleKey);
    final weather = await _db.getSyncMetadataValue(_mapWeatherLayerKey);
    final term = await _db.getSyncMetadataValue(_mapShowTerminatorKey);
    return (
      baseStyle: (style == null || style.isEmpty) ? 'adaptive' : style,
      weatherLayer: (weather == null || weather.isEmpty) ? 'none' : weather,
      showTerminator: (term == null || term.isEmpty) ? true : term == 'true',
    );
  }

  Future<void> saveMapLayerPreferences({
    required String baseStyle,
    required String weatherLayer,
    required bool showTerminator,
  }) {
    final now = _clock();
    return _db.transaction(() async {
      await _db.setSyncMetadataValue(
        _mapBaseStyleKey,
        baseStyle.trim().toLowerCase(),
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _mapWeatherLayerKey,
        weatherLayer.trim().toLowerCase(),
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _mapShowTerminatorKey,
        showTerminator ? 'true' : 'false',
        updatedAtUtc: now,
      );
    });
  }

  /// Reads persisted M16 Favorite Airports (uppercase IATA codes).
  Future<List<String>> getFavoriteAirports() async {
    final raw = await _db.getSyncMetadataValue(_favoriteAirportsKey);
    if (raw == null || raw.isEmpty) return const <String>[];
    return raw
        .split(',')
        .map((e) => e.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }

  /// Persists M16 Favorite Airports list inside `sync_metadata`.
  Future<void> setFavoriteAirports(Iterable<String> iataCodes) {
    final sorted = iataCodes
        .map((e) => e.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return _db.setSyncMetadataValue(
      _favoriteAirportsKey,
      sorted.join(','),
      updatedAtUtc: _clock(),
    );
  }

  /// Reads whether the M17 Year-in-Review dashboard banner is collapsed.
  Future<bool> getYearInReviewBannerCollapsed() async {
    final raw = await _db.getSyncMetadataValue(_yearInReviewBannerCollapsedKey);
    return raw == 'true';
  }

  Future<void> setYearInReviewBannerCollapsed(bool collapsed) {
    return _db.setSyncMetadataValue(
      _yearInReviewBannerCollapsedKey,
      collapsed ? 'true' : 'false',
      updatedAtUtc: _clock(),
    );
  }

  /// Loads lightweight UI preferences from the `sync_metadata` table.
  Future<PersistedUiState> loadUiState() async {
    Future<String?> readNonEmpty(String key) async {
      final v = await _db.getSyncMetadataValue(key);
      return (v == null || v.isEmpty) ? null : v;
    }

    final startRaw = await readNonEmpty(_uiDateStartKey);
    final endRaw = await readNonEmpty(_uiDateEndKey);
    final airportsRaw = await readNonEmpty(_uiSelectedAirportsKey);
    final routesRaw = await readNonEmpty(_uiSelectedRoutesKey);
    final yearsRaw = await readNonEmpty(_uiSelectedYearsKey);

    List<String> splitCsv(String? raw) {
      if (raw == null || raw.isEmpty) return const <String>[];
      return raw
          .split(',')
          .map((e) => e.trim().toUpperCase())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
    }

    final parsedYears = (yearsRaw == null || yearsRaw.isEmpty)
        ? const <int>[]
        : yearsRaw
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .toList(growable: false);

    return PersistedUiState(
      filterName: await readNonEmpty(_uiFilterKey),
      selectedFlightId: await readNonEmpty(_uiSelectedFlightIdKey),
      dateRangeStartUtc:
          startRaw == null ? null : DateTime.tryParse(startRaw)?.toUtc(),
      dateRangeEndUtc:
          endRaw == null ? null : DateTime.tryParse(endRaw)?.toUtc(),
      dateSliceLabel: await readNonEmpty(_uiDateLabelKey),
      linkedFeedUrl: await readNonEmpty(_linkedFeedUrlKey),
      linkedFeedTitle: await readNonEmpty(_linkedFeedTitleKey),
      selectedAirports: splitCsv(airportsRaw),
      selectedRoutes: splitCsv(routesRaw),
      selectedYears: parsedYears,
    );
  }

  /// Persists lightweight UI state atomically into `sync_metadata`.
  Future<void> saveUiState(PersistedUiState uiState) {
    final now = _clock();
    return _db.transaction(() async {
      await _db.setSyncMetadataValue(
        _uiFilterKey,
        uiState.filterName ?? '',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _uiSelectedFlightIdKey,
        uiState.selectedFlightId ?? '',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _uiDateStartKey,
        uiState.dateRangeStartUtc?.toUtc().toIso8601String() ?? '',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _uiDateEndKey,
        uiState.dateRangeEndUtc?.toUtc().toIso8601String() ?? '',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _uiDateLabelKey,
        uiState.dateSliceLabel ?? '',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _linkedFeedUrlKey,
        uiState.linkedFeedUrl ?? '',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _linkedFeedTitleKey,
        uiState.linkedFeedTitle ?? '',
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _uiSelectedAirportsKey,
        uiState.selectedAirports.join(','),
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _uiSelectedRoutesKey,
        uiState.selectedRoutes.join(','),
        updatedAtUtc: now,
      );
      await _db.setSyncMetadataValue(
        _uiSelectedYearsKey,
        uiState.selectedYears.join(','),
        updatedAtUtc: now,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Airports
  // ---------------------------------------------------------------------------

  Future<void> upsertAirport(Airport airport) {
    return _db.upsertAirportRow(_airportToCompanion(airport));
  }

  Future<Airport?> getAirportByIata(String iataCode) async {
    final row = await _db.getAirportRowByIata(iataCode);
    return row == null ? null : _rowToAirport(row);
  }

  Stream<List<Airport>> watchAllAirports() {
    return _db
        .watchAllAirportRows()
        .map((rows) => rows.map(_rowToAirport).toList(growable: false));
  }

  // ---------------------------------------------------------------------------
  // Flights (Offline-First CRUD & Reactive Streams)
  // ---------------------------------------------------------------------------

  /// Inserts or updates a [flight] atomically alongside its origin and
  /// destination airports so foreign-key invariants are always satisfied.
  Future<void> upsertFlight(Flight flight) {
    return _db.transaction(() async {
      await _db.upsertAirportRow(_airportToCompanion(flight.origin));
      await _db.upsertAirportRow(_airportToCompanion(flight.destination));
      await _db.upsertFlightRow(_flightToCompanion(flight));
    });
  }

  /// Inserts or updates a batch of flights in a single database transaction.
  Future<void> upsertFlights(Iterable<Flight> flights) {
    return _db.transaction(() async {
      for (final flight in flights) {
        await _db.upsertAirportRow(_airportToCompanion(flight.origin));
        await _db.upsertAirportRow(_airportToCompanion(flight.destination));
        await _db.upsertFlightRow(_flightToCompanion(flight));
      }
    });
  }

  Future<Flight?> getFlightById(String id) async {
    final row = await _db.getFlightRowById(id);
    return row == null ? null : _rowToFlight(row);
  }

  Stream<Flight?> watchFlightById(String id) {
    return _db
        .watchFlightRowById(id)
        .map((row) => row == null ? null : _rowToFlight(row));
  }

  /// Watches upcoming and in-progress flights (non-deleted, non-archived).
  Stream<List<Flight>> watchActiveFlights() {
    return _db
        .watchActiveFlightRows()
        .map((rows) => rows.map(_rowToFlight).toList(growable: false));
  }

  /// Watches completed flights logged to the Passport (non-deleted, archived).
  Stream<List<Flight>> watchArchivedFlights() {
    return _db
        .watchArchivedFlightRows()
        .map((rows) => rows.map(_rowToFlight).toList(growable: false));
  }

  /// Marks a flight as archived (logged to Passport) and increments its LWW
  /// vector timestamp.
  Future<Flight?> archiveFlight(String id) async {
    final existing = await getFlightById(id);
    if (existing == null) return null;

    final now = _clock();
    final deviceId = await getOrCreateDeviceId();
    final updated = existing.copyWith(
      isArchived: true,
      updatedAt: now,
      syncVersion: existing.syncVersion.increment(
        deviceId: deviceId,
        atUtc: now,
      ),
    );
    await upsertFlight(updated);
    return updated;
  }

  /// Soft-deletes a flight by writing a tombstone (`isDeleted: true`) with an
  /// incremented [VectorTimestamp] so the deletion propagates during Drive sync.
  Future<Flight?> softDeleteFlight(String id) async {
    final existing = await getFlightById(id);
    if (existing == null) return null;

    final now = _clock();
    final deviceId = await getOrCreateDeviceId();
    final tombstoned = existing.copyWith(
      isDeleted: true,
      updatedAt: now,
      syncVersion: existing.syncVersion.increment(
        deviceId: deviceId,
        atUtc: now,
      ),
    );
    await upsertFlight(tombstoned);
    return tombstoned;
  }

  /// Returns all non-deleted flights ordered newest-first for fast startup hydration.
  Future<List<Flight>> getAllNonDeletedFlights() async {
    final rows = await _db.getAllFlightRowsForSync();
    final flights = rows
        .where((r) => !r.isDeleted)
        .map(_rowToFlight)
        .toList();
    flights.sort(
      (a, b) => b.schedule.scheduledDeparture
          .compareTo(a.schedule.scheduledDeparture),
    );
    return flights;
  }

  /// Replaces all stored flights atomically inside a single transaction.
  Future<void> replaceAllFlights(Iterable<Flight> flights) {
    return _db.transaction(() async {
      await _db.delete(_db.flightsTable).go();
      for (final flight in flights) {
        await _db.upsertAirportRow(_airportToCompanion(flight.origin));
        await _db.upsertAirportRow(_airportToCompanion(flight.destination));
        await _db.upsertFlightRow(_flightToCompanion(flight));
      }
    });
  }

  /// Removes all local flights (used by explicit "Clear All Flights").
  Future<void> clearAllFlights() {
    return _db.transaction(() async {
      await _db.delete(_db.flightsTable).go();
    });
  }

  /// Soft-deletes every active local flight with an incremented
  /// [VectorTimestamp] tombstone so clearing flights propagates across
  /// Google Drive `appDataFolder` sync instead of resurrecting deleted rows.
  Future<void> softDeleteAllFlights() async {
    final now = _clock();
    final deviceId = await getOrCreateDeviceId();
    await _db.transaction(() async {
      final rows = await _db.getAllFlightRowsForSync();
      for (final row in rows) {
        if (row.isDeleted) continue;
        final existing = _rowToFlight(row);
        final tombstoned = existing.copyWith(
          isDeleted: true,
          updatedAt: now,
          syncVersion: existing.syncVersion.increment(
            deviceId: deviceId,
            atUtc: now,
          ),
        );
        await _db.upsertFlightRow(_flightToCompanion(tombstoned));
      }
    });
  }

  /// Returns all flights including tombstones for full Google Drive backup.
  Future<List<Flight>> getAllFlightsForSync() async {
    final rows = await _db.getAllFlightRowsForSync();
    return rows.map(_rowToFlight).toList(growable: false);
  }

  /// Merges [remoteFlights] into local storage using deterministic
  /// Last-Write-Wins (LWW) comparison on [Flight.syncVersion].
  ///
  /// Returns the number of local records inserted or updated.
  Future<int> mergeRemoteFlights(Iterable<Flight> remoteFlights) async {
    var appliedCount = 0;
    await _db.transaction(() async {
      for (final remote in remoteFlights) {
        final localRow = await _db.getFlightRowById(remote.id);
        if (localRow == null) {
          await _db.upsertAirportRow(_airportToCompanion(remote.origin));
          await _db.upsertAirportRow(_airportToCompanion(remote.destination));
          await _db.upsertFlightRow(_flightToCompanion(remote));
          appliedCount++;
          continue;
        }

        final local = _rowToFlight(localRow);
        if (remote.syncVersion.isNewerThan(local.syncVersion)) {
          await _db.upsertAirportRow(_airportToCompanion(remote.origin));
          await _db.upsertAirportRow(_airportToCompanion(remote.destination));
          await _db.upsertFlightRow(_flightToCompanion(remote));
          appliedCount++;
        }
      }
    });
    return appliedCount;
  }

  /// Cumulative logged miles across all archived, non-deleted Passport flights.
  Future<double> getTotalLoggedMiles() => _db.getTotalLoggedMiles();

  // ---------------------------------------------------------------------------
  // Mapping Helpers
  // ---------------------------------------------------------------------------

  AirportsTableCompanion _airportToCompanion(Airport airport) {
    return AirportsTableCompanion(
      iataCode: Value<String>(airport.iataCode.toUpperCase()),
      icaoCode: Value<String?>(airport.icaoCode?.toUpperCase()),
      name: Value<String>(airport.name),
      city: Value<String>(airport.city),
      countryCode: Value<String>(airport.countryCode.toUpperCase()),
      latitude: Value<double>(airport.latitude),
      longitude: Value<double>(airport.longitude),
      timezoneId: Value<String>(airport.timezoneId),
      utcOffsetMinutes: Value<int?>(airport.utcOffsetMinutes),
    );
  }

  Airport _rowToAirport(AirportRow row) {
    return Airport(
      iataCode: row.iataCode,
      icaoCode: row.icaoCode,
      name: row.name,
      city: row.city,
      countryCode: row.countryCode,
      latitude: row.latitude,
      longitude: row.longitude,
      timezoneId: row.timezoneId,
      utcOffsetMinutes: row.utcOffsetMinutes,
    );
  }

  FlightsTableCompanion _flightToCompanion(Flight flight) {
    return FlightsTableCompanion(
      id: Value<String>(flight.id),
      airlineCode: Value<String>(flight.airlineCode.toUpperCase()),
      flightNumber: Value<String>(flight.flightNumber),
      originIata: Value<String>(flight.origin.iataCode.toUpperCase()),
      destinationIata: Value<String>(flight.destination.iataCode.toUpperCase()),
      scheduledDepartureUtc:
          Value<DateTime>(flight.schedule.scheduledDeparture.toUtc()),
      scheduledArrivalUtc:
          Value<DateTime>(flight.schedule.scheduledArrival.toUtc()),
      phase: Value<String>(flight.status.phase.name),
      severity: Value<String>(flight.status.severity.name),
      distanceMiles: Value<double?>(flight.distanceMiles),
      isArchived: Value<bool>(flight.isArchived),
      isDeleted: Value<bool>(flight.isDeleted),
      createdAtUtc: Value<DateTime>(flight.createdAt.toUtc()),
      updatedAtUtc: Value<DateTime>(flight.updatedAt.toUtc()),
      syncModifiedAtUtc:
          Value<DateTime>(flight.syncVersion.modifiedAtUtc.toUtc()),
      syncDeviceId: Value<String>(flight.syncVersion.deviceId),
      syncRevision: Value<int>(flight.syncVersion.revision),
      payloadJson: Value<String>(jsonEncode(flight.toJson())),
    );
  }

  Flight _rowToFlight(FlightRow row) {
    final decoded = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    return Flight.fromJson(decoded);
  }
}
