import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/math/geo_point.dart';
import '../../../core/math/great_circle_engine.dart';
import '../../../core/utils/flight_notes_importer.dart';
import '../../../core/utils/sqlite_dump_importer.dart';
import '../../../data/local/flight_local_repository.dart';
import '../../../data/local/local_database_providers.dart';
import '../../../data/remote/google_docs_feed_service.dart';
import '../../../data/remote/google_feed_parser.dart';
import '../../../domain/models/models.dart';
import '../../sync/sync_controller.dart';
import '../data/sample_flights.dart';
import '../engine/smart_state_engine.dart';

enum FlightListFilter {
  all('All'),
  upcoming('Upcoming'),
  passport('Logbook');

  const FlightListFilter(this.label);
  final String label;

  static FlightListFilter fromName(String? raw) {
    return FlightListFilter.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => FlightListFilter.all,
    );
  }
}

/// UI state for the Flighty dashboard, date-range slicer, Drift persistence,
/// and 15-state UX engine.
///
/// Starts completely empty (zero baked personal data) and hydrates persisted
/// user data from Drift (SQLite on Mobile, SQLite WASM / IndexedDB on Web).
class FlightsDashboardState {
  const FlightsDashboardState({
    required this.flights,
    required this.nowUtc,
    this.selectedFlightId,
    this.simulatedPhase,
    this.filter = FlightListFilter.all,
    this.isDemoData = false,
    this.dateRangeStartUtc,
    this.dateRangeEndUtc,
    this.dateSliceLabel,
    this.selectedYears = const <int>{},
    this.selectedAirports = const <String>{},
    this.selectedRoutes = const <String>{},
    this.linkedFeedRef,
    this.linkedFeedBearerToken,
    this.linkedFeedTitle,
    this.lastFeedSyncAtUtc,
    this.isSyncingFeed = false,
    this.isHydrated = false,
  });

  final List<Flight> flights;
  final String? selectedFlightId;
  final DateTime nowUtc;
  final FlightPhase? simulatedPhase;
  final FlightListFilter filter;
  final bool isDemoData;

  /// Optional inclusive UTC lower bound (`00:00:00Z`) for date slicing.
  final DateTime? dateRangeStartUtc;

  /// Optional inclusive UTC upper bound (`23:59:59.999Z`) for date slicing.
  final DateTime? dateRangeEndUtc;

  /// Optional human-readable label for the active preset (e.g. `2026 YTD`).
  final String? dateSliceLabel;

  /// Multi-select departure years (e.g. `{2024, 2026}`) chosen in the Time
  /// Filter dialog. Combines with optional custom date ranges.
  final Set<int> selectedYears;

  /// Multi-select uppercase IATA airport codes (matches flights departing from
  /// or arriving at any selected airport). Stacks with date slice and routes.
  final Set<String> selectedAirports;

  /// Multi-select canonical undirected route keys (`AAA-BBB`, alphabetically
  /// ordered) matching flights between those two airports in either direction.
  final Set<String> selectedRoutes;

  /// Runtime-linked Google Docs / Keep feed reference (never baked into app).
  final ParsedGoogleFeedRef? linkedFeedRef;
  final String? linkedFeedBearerToken;
  final String? linkedFeedTitle;
  final DateTime? lastFeedSyncAtUtc;
  final bool isSyncingFeed;

  /// `true` once initial local Drift hydration has completed.
  final bool isHydrated;

  bool get hasFlights => flights.isNotEmpty;

  bool get hasCustomDateRange =>
      dateRangeStartUtc != null || dateRangeEndUtc != null;

  bool get hasDateFilter => hasCustomDateRange || selectedYears.isNotEmpty;

  bool get hasSpatialFilter =>
      selectedAirports.isNotEmpty || selectedRoutes.isNotEmpty;

  bool get hasAnyFilter => hasDateFilter || hasSpatialFilter;

  /// Canonical undirected route key (`AAA-BBB`, alphabetically ordered).
  static String canonicalRouteKey(String iataA, String iataB) {
    final a = iataA.trim().toUpperCase();
    final b = iataB.trim().toUpperCase();
    return a.compareTo(b) <= 0 ? '$a-$b' : '$b-$a';
  }

  /// Formats a canonical route key (`AAA-BBB`) for UI badges (`AAA ↔ BBB`).
  static String formatRouteKey(String routeKey) {
    final parts = routeKey.split('-');
    if (parts.length == 2) return '${parts[0]} ↔ ${parts[1]}';
    return routeKey;
  }

  /// Human-readable summary of the active time filter (years + custom range).
  String? get effectiveTimeLabel {
    final parts = <String>[];
    if (selectedYears.isNotEmpty) {
      final sorted = selectedYears.toList()..sort((a, b) => b.compareTo(a));
      parts.add(
        sorted.length <= 2
            ? sorted.join(', ')
            : '${sorted.length} yrs',
      );
    }
    if (dateSliceLabel != null && dateSliceLabel!.isNotEmpty) {
      if (!parts.contains(dateSliceLabel)) {
        parts.add(dateSliceLabel!);
      }
    } else if (hasCustomDateRange) {
      parts.add('Custom');
    }
    return parts.isEmpty ? null : parts.join(' + ');
  }

  /// Compact label combining active date slice and spatial filters for HUDs.
  String? get activeScopeBadge {
    final timeLbl = effectiveTimeLabel;
    final parts = <String>[
      if (timeLbl != null && timeLbl.isNotEmpty) timeLbl,
      if (selectedAirports.isNotEmpty)
        selectedAirports.length <= 2
            ? (selectedAirports.toList()..sort()).join('+')
            : '${selectedAirports.length} IATA',
      if (selectedRoutes.isNotEmpty)
        selectedRoutes.length == 1
            ? formatRouteKey(selectedRoutes.first)
            : '${selectedRoutes.length} ROUTES',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// Distinct departure years across all non-deleted flights, newest first.
  List<int> get availableYears {
    final years = <int>{};
    for (final f in flights) {
      if (f.isDeleted) continue;
      years.add(f.schedule.scheduledDeparture.toUtc().year);
    }
    final sorted = years.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  /// All non-deleted flights falling inside the active date slice or selected
  /// years (union across multiple selected years & custom range).
  List<Flight> get dateFilteredFlights {
    if (!hasDateFilter) {
      return flights.where((f) => !f.isDeleted).toList(growable: false);
    }
    final start = dateRangeStartUtc != null
        ? DateTime.utc(
            dateRangeStartUtc!.year,
            dateRangeStartUtc!.month,
            dateRangeStartUtc!.day,
          )
        : null;
    final end = dateRangeEndUtc != null
        ? DateTime.utc(
            dateRangeEndUtc!.year,
            dateRangeEndUtc!.month,
            dateRangeEndUtc!.day,
            23,
            59,
            59,
            999,
          )
        : null;

    return flights.where((f) {
      if (f.isDeleted) return false;
      final dep = f.schedule.scheduledDeparture.toUtc();
      final matchesYear = selectedYears.contains(dep.year);
      final matchesRange = hasCustomDateRange &&
          (start == null || !dep.isBefore(start)) &&
          (end == null || !dep.isAfter(end));
      return matchesYear || matchesRange;
    }).toList(growable: false);
  }

  /// Flights matching both the active date slice and any selected airport or
  /// route filters (multi-selection within airports/routes, stacked with AND
  /// against the active date slice).
  List<Flight> get scopedFlights {
    final dated = dateFilteredFlights;
    if (!hasSpatialFilter) return dated;
    return dated.where((f) {
      final orig = f.origin.iataCode.toUpperCase();
      final dest = f.destination.iataCode.toUpperCase();
      final matchesAirport = selectedAirports.contains(orig) ||
          selectedAirports.contains(dest);
      final matchesRoute = selectedRoutes.contains(
        canonicalRouteKey(orig, dest),
      );
      return matchesAirport || matchesRoute;
    }).toList(growable: false);
  }

  /// Flights matching the active date slice, spatial filters, and the
  /// All/Upcoming/Logbook tab.
  List<Flight> get filteredFlights {
    final scoped = scopedFlights;
    switch (filter) {
      case FlightListFilter.all:
        return scoped;
      case FlightListFilter.upcoming:
        return scoped.where((f) => !f.isArchived).toList(growable: false);
      case FlightListFilter.passport:
        return scoped.where((f) => f.isArchived).toList(growable: false);
    }
  }

  /// Active selected flight, automatically staying inside [scopedFlights]
  /// when a date slice or airport/route filter is applied.
  Flight? get selectedFlight {
    final scoped = scopedFlights;
    if (scoped.isEmpty) return null;
    if (selectedFlightId != null) {
      for (final flight in scoped) {
        if (flight.id == selectedFlightId) return flight;
      }
    }
    final filtered = filteredFlights;
    return filtered.isNotEmpty ? filtered.first : scoped.first;
  }

  double get totalMiles => scopedFlights
      .where((f) => !f.status.isCanceled)
      .fold<double>(0.0, (sum, f) => sum + (f.distanceMiles ?? 0.0));

  int get uniqueAirportCount {
    final codes = <String>{};
    for (final f in scopedFlights) {
      if (f.status.isCanceled) continue;
      codes.add(f.origin.iataCode);
      codes.add(f.destination.iataCode);
    }
    return codes.length;
  }

  int get uniqueCountryCount {
    final countries = <String>{};
    for (final f in scopedFlights) {
      if (f.status.isCanceled) continue;
      if (f.origin.countryCode != 'XX') countries.add(f.origin.countryCode);
      if (f.destination.countryCode != 'XX') {
        countries.add(f.destination.countryCode);
      }
    }
    return countries.length;
  }

  FlightsDashboardState copyWith({
    List<Flight>? flights,
    String? selectedFlightId,
    DateTime? nowUtc,
    FlightPhase? simulatedPhase,
    FlightListFilter? filter,
    bool? isDemoData,
    DateTime? dateRangeStartUtc,
    DateTime? dateRangeEndUtc,
    String? dateSliceLabel,
    Set<int>? selectedYears,
    Set<String>? selectedAirports,
    Set<String>? selectedRoutes,
    ParsedGoogleFeedRef? linkedFeedRef,
    String? linkedFeedBearerToken,
    String? linkedFeedTitle,
    DateTime? lastFeedSyncAtUtc,
    bool? isSyncingFeed,
    bool? isHydrated,
    bool clearSelectedFlight = false,
    bool clearSimulatedPhase = false,
    bool clearDateRange = false,
    bool clearSelectedYears = false,
    bool clearSelectedAirports = false,
    bool clearSpatialFilters = false,
    bool clearLinkedFeed = false,
  }) {
    return FlightsDashboardState(
      flights: flights ?? this.flights,
      selectedFlightId: clearSelectedFlight
          ? null
          : (selectedFlightId ?? this.selectedFlightId),
      nowUtc: nowUtc ?? this.nowUtc,
      simulatedPhase: clearSimulatedPhase
          ? null
          : (simulatedPhase ?? this.simulatedPhase),
      filter: filter ?? this.filter,
      isDemoData: isDemoData ?? this.isDemoData,
      dateRangeStartUtc: clearDateRange
          ? null
          : (dateRangeStartUtc ?? this.dateRangeStartUtc),
      dateRangeEndUtc: clearDateRange
          ? null
          : (dateRangeEndUtc ?? this.dateRangeEndUtc),
      dateSliceLabel: clearDateRange
          ? null
          : (dateSliceLabel ?? this.dateSliceLabel),
      selectedYears: clearSelectedYears
          ? const <int>{}
          : (selectedYears ?? this.selectedYears),
      selectedAirports: (clearSpatialFilters || clearSelectedAirports)
          ? const <String>{}
          : (selectedAirports ?? this.selectedAirports),
      selectedRoutes: clearSpatialFilters
          ? const <String>{}
          : (selectedRoutes ?? this.selectedRoutes),
      linkedFeedRef:
          clearLinkedFeed ? null : (linkedFeedRef ?? this.linkedFeedRef),
      linkedFeedBearerToken: clearLinkedFeed
          ? null
          : (linkedFeedBearerToken ?? this.linkedFeedBearerToken),
      linkedFeedTitle:
          clearLinkedFeed ? null : (linkedFeedTitle ?? this.linkedFeedTitle),
      lastFeedSyncAtUtc: clearLinkedFeed
          ? null
          : (lastFeedSyncAtUtc ?? this.lastFeedSyncAtUtc),
      isSyncingFeed: isSyncingFeed ?? this.isSyncingFeed,
      isHydrated: isHydrated ?? this.isHydrated,
    );
  }
}

final greatCircleEngineProvider = Provider<GreatCircleEngine>((ref) {
  return const GreatCircleEngine();
});

final smartStateEngineProvider = Provider<SmartStateEngine>((ref) {
  return SmartStateEngine(
    greatCircle: ref.watch(greatCircleEngineProvider),
  );
});

final flightNotesImporterProvider = Provider<FlightNotesImporter>((ref) {
  return FlightNotesImporter(
    greatCircle: ref.watch(greatCircleEngineProvider),
  );
});

final sqliteDumpImporterProvider = Provider<SqliteDumpImporter>((ref) {
  return SqliteDumpImporter(
    greatCircle: ref.watch(greatCircleEngineProvider),
  );
});

final googleDocsFeedServiceProvider = Provider<GoogleDocsFeedService>((ref) {
  return GoogleDocsFeedService();
});

/// Reactive controller managing user-loaded flights, Drift persistence (SQLite
/// on Mobile + WASM/IndexedDB on Web), live dead-reckoning ticks, date-range
/// slicing, import/export, and interactive 15-state UX simulation.
class FlightsController extends Notifier<FlightsDashboardState> {
  Timer? _clockTimer;
  Completer<void> _hydrationCompleter = Completer<void>();
  Future<void> _writeQueue = Future<void>.value();
  bool _disposed = false;
  bool _localUserMutationOccurred = false;
  String _deviceId = 'local-device';

  /// Resolves once initial local Drift hydration completes (useful for tests).
  Future<void> get whenHydrated => _hydrationCompleter.future;

  /// Resolves once all queued Drift writes have flushed to storage.
  Future<void> get whenIdle => _writeQueue;

  @override
  FlightsDashboardState build() {
    _disposed = false;
    _localUserMutationOccurred = false;
    _hydrationCompleter = Completer<void>();
    _writeQueue = Future<void>.value();

    final initialNow = DateTime.now().toUtc();

    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_disposed) {
        state = state.copyWith(nowUtc: DateTime.now().toUtc());
      }
    });
    ref.onDispose(() {
      _disposed = true;
      _clockTimer?.cancel();
      _clockTimer = null;
    });

    unawaited(_hydrateFromDrift());

    return FlightsDashboardState(
      flights: const <Flight>[],
      nowUtc: initialNow,
    );
  }

  FlightLocalRepository? _tryReadRepository() {
    try {
      return ref.read(flightLocalRepositoryProvider);
    } catch (_) {
      return null;
    }
  }

  Future<void> _hydrateFromDrift() async {
    try {
      final repo = _tryReadRepository();
      if (repo == null) return;

      _deviceId = await repo.getOrCreateDeviceId();
      final storedFlights = await repo.getAllNonDeletedFlights();
      final uiState = await repo.loadUiState();

      if (_disposed || _localUserMutationOccurred) return;

      final linkedRef = uiState.linkedFeedUrl != null
          ? GoogleFeedParser.parseUrl(uiState.linkedFeedUrl!)
          : null;

      final hydrated = state.copyWith(
        flights: storedFlights,
        filter: FlightListFilter.fromName(uiState.filterName),
        selectedFlightId: uiState.selectedFlightId,
        dateRangeStartUtc: uiState.dateRangeStartUtc,
        dateRangeEndUtc: uiState.dateRangeEndUtc,
        dateSliceLabel: uiState.dateSliceLabel,
        selectedYears: uiState.selectedYears.toSet(),
        selectedAirports: uiState.selectedAirports.toSet(),
        selectedRoutes: uiState.selectedRoutes.toSet(),
        linkedFeedRef: linkedRef,
        linkedFeedTitle: uiState.linkedFeedTitle,
        isDemoData: false,
        isHydrated: true,
      );

      final effectiveSelectedId = hydrated.selectedFlight?.id;
      state = hydrated.copyWith(
        selectedFlightId: effectiveSelectedId,
        clearSelectedFlight: effectiveSelectedId == null,
      );
    } catch (e) {
      // Gracefully fall back to in-memory session if local storage is unavailable
      // (for example, headless widget tests without path_provider channels).
      debugPrint('Drift hydration skipped: $e');
      if (!_disposed) {
        state = state.copyWith(isHydrated: true);
      }
    } finally {
      if (!_hydrationCompleter.isCompleted) {
        _hydrationCompleter.complete();
      }
    }
  }

  void _enqueuePersistence(Future<void> Function(FlightLocalRepository repo) op) {
    _writeQueue = _writeQueue.then((_) async {
      if (_disposed) return;
      final repo = _tryReadRepository();
      if (repo == null) return;
      try {
        await op(repo);
      } catch (e) {
        debugPrint('Drift write skipped: $e');
      }
    });
  }

  void _persistUiStateSnapshot() {
    if (state.isDemoData) return;
    final snapshot = PersistedUiState(
      filterName: state.filter.name,
      selectedFlightId: state.selectedFlightId,
      dateRangeStartUtc: state.dateRangeStartUtc,
      dateRangeEndUtc: state.dateRangeEndUtc,
      dateSliceLabel: state.dateSliceLabel,
      linkedFeedUrl: state.linkedFeedRef?.originalUrl,
      linkedFeedTitle: state.linkedFeedTitle,
      selectedAirports: state.selectedAirports.toList()..sort(),
      selectedRoutes: state.selectedRoutes.toList()..sort(),
      selectedYears: state.selectedYears.toList()..sort(),
    );
    _enqueuePersistence((repo) => repo.saveUiState(snapshot));
  }

  /// Reloads non-deleted flights from Drift after an external/cloud sync merge
  /// without re-triggering auto-sync.
  Future<void> reloadFromLocalRepository() async {
    final repo = _tryReadRepository();
    if (repo == null || _disposed || state.isDemoData) return;
    await whenIdle;
    final storedFlights = await repo.getAllNonDeletedFlights();
    if (_disposed || state.isDemoData) return;

    final next = state.copyWith(
      flights: storedFlights,
      isHydrated: true,
    );
    final nextSelectedId = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelectedId,
      clearSelectedFlight: nextSelectedId == null,
    );
  }

  void _notifyCloudSyncOfLocalMutation() {
    if (_disposed || state.isDemoData) return;
    try {
      final syncState = ref.read(syncControllerProvider);
      if (syncState.isEnabled && syncState.autoSyncOnChange) {
        ref.read(syncControllerProvider.notifier).scheduleAutoSync();
      }
    } catch (_) {
      // Ignore when SyncController is not mounted or unavailable in tests.
    }
  }

  void selectFlight(String flightId) {
    state = state.copyWith(
      selectedFlightId: flightId,
      clearSimulatedPhase: true,
    );
    _persistUiStateSnapshot();
  }

  void setFilter(FlightListFilter filter) {
    state = state.copyWith(filter: filter);
    _persistUiStateSnapshot();
  }

  void setSimulatedPhase(FlightPhase? phase) {
    if (phase == null) {
      state = state.copyWith(clearSimulatedPhase: true);
    } else {
      state = state.copyWith(simulatedPhase: phase);
    }
  }

  // ---------------------------------------------------------------------------
  // Date Range Slicing
  // ---------------------------------------------------------------------------

  /// Applies an inclusive UTC date slice `[startUtc, endUtc]`.
  void setDateRange({
    required DateTime startUtc,
    required DateTime endUtc,
    String? label,
  }) {
    final normalizedStart = DateTime.utc(
      startUtc.year,
      startUtc.month,
      startUtc.day,
    );
    final normalizedEnd = DateTime.utc(
      endUtc.year,
      endUtc.month,
      endUtc.day,
    );
    final orderedStart =
        normalizedStart.isAfter(normalizedEnd) ? normalizedEnd : normalizedStart;
    final orderedEnd =
        normalizedStart.isAfter(normalizedEnd) ? normalizedStart : normalizedEnd;

    final next = state.copyWith(
      dateRangeStartUtc: orderedStart,
      dateRangeEndUtc: orderedEnd,
      dateSliceLabel: label,
      clearSimulatedPhase: true,
    );
    final nextSelected = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelected,
      clearSelectedFlight: nextSelected == null,
    );
    _persistUiStateSnapshot();
  }

  /// Slices from January 1 of [year] (defaults to current UTC year) to today.
  void setYearToDate({int? year}) {
    final today = state.nowUtc.toUtc();
    final targetYear = year ?? today.year;
    final endDate = targetYear == today.year
        ? today
        : DateTime.utc(targetYear, 12, 31);
    setDateRange(
      startUtc: DateTime.utc(targetYear, 1, 1),
      endUtc: endDate,
      label: targetYear == today.year ? '$targetYear YTD' : '$targetYear',
    );
  }

  /// Slices to a rolling 12-month window ending today.
  void setLast12Months() {
    final today = state.nowUtc.toUtc();
    final start = DateTime.utc(today.year - 1, today.month, today.day);
    setDateRange(
      startUtc: start,
      endUtc: today,
      label: 'Last 12M',
    );
  }

  /// Slices to a single full calendar [year] (`Jan 1` – `Dec 31`).
  void setYearSlice(int year) {
    setDateRange(
      startUtc: DateTime.utc(year, 1, 1),
      endUtc: DateTime.utc(year, 12, 31),
      label: '$year',
    );
  }

  /// Toggles a calendar [year] in [FlightsDashboardState.selectedYears]
  /// (multi-select timeframe stacking!).
  void toggleYearFilter(int year) {
    final updated = Set<int>.from(state.selectedYears);
    if (!updated.remove(year)) {
      updated.add(year);
    }
    final next = state.copyWith(
      selectedYears: Set<int>.unmodifiable(updated),
      clearSimulatedPhase: true,
    );
    final nextSelected = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelected,
      clearSelectedFlight: nextSelected == null,
    );
    _persistUiStateSnapshot();
  }

  /// Clears only the custom date range (leaving any multi-selected years).
  void clearCustomDateRangeOnly() {
    final next = state.copyWith(
      clearDateRange: true,
      clearSimulatedPhase: true,
    );
    final nextSelected = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelected,
      clearSelectedFlight: nextSelected == null,
    );
    _persistUiStateSnapshot();
  }

  /// Clears any active date filter (custom range and selected years).
  void clearDateRange() {
    final next = state.copyWith(
      clearDateRange: true,
      clearSelectedYears: true,
      clearSimulatedPhase: true,
    );
    final nextSelected = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelected,
      clearSelectedFlight: nextSelected == null,
    );
    _persistUiStateSnapshot();
  }

  // ---------------------------------------------------------------------------
  // Stackable Airport & Route Filters (Multi-Select)
  // ---------------------------------------------------------------------------

  /// Toggles an IATA airport code in [FlightsDashboardState.selectedAirports].
  /// Stacks with other selected airports, routes, and the active date slice.
  void toggleAirportFilter(String rawIata) {
    final code = rawIata.trim().toUpperCase();
    if (code.isEmpty) return;

    final updated = Set<String>.from(state.selectedAirports);
    if (!updated.remove(code)) {
      updated.add(code);
    }

    final next = state.copyWith(
      selectedAirports: Set<String>.unmodifiable(updated),
      clearSimulatedPhase: true,
    );
    final nextSelected = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelected,
      clearSelectedFlight: nextSelected == null,
    );
    _persistUiStateSnapshot();
  }

  /// Toggles an undirected route (`iataA ↔ iataB`) in
  /// [FlightsDashboardState.selectedRoutes]. Optionally focuses [focusFlightId]
  /// when enabling (e.g. when tapping Longest or Shortest Flight in Passport).
  void toggleRouteFilter(
    String iataA,
    String iataB, {
    String? focusFlightId,
  }) {
    final key = FlightsDashboardState.canonicalRouteKey(iataA, iataB);
    final updated = Set<String>.from(state.selectedRoutes);
    final added = !updated.remove(key);
    if (added) {
      updated.add(key);
    }

    final next = state.copyWith(
      selectedRoutes: Set<String>.unmodifiable(updated),
      selectedFlightId: added && focusFlightId != null
          ? focusFlightId
          : state.selectedFlightId,
      clearSimulatedPhase: true,
    );
    final nextSelected = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelected,
      clearSelectedFlight: nextSelected == null,
    );
    _persistUiStateSnapshot();
  }

  /// Clears only selected airports (preserving active routes and time filters).
  void clearAirportFilters() {
    final next = state.copyWith(
      clearSelectedAirports: true,
      clearSimulatedPhase: true,
    );
    final nextSelected = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelected,
      clearSelectedFlight: nextSelected == null,
    );
    _persistUiStateSnapshot();
  }

  /// Clears all selected airport and route filters while preserving Date Slice.
  void clearSpatialFilters() {
    final next = state.copyWith(
      clearSpatialFilters: true,
      clearSimulatedPhase: true,
    );
    final nextSelected = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelected,
      clearSelectedFlight: nextSelected == null,
    );
    _persistUiStateSnapshot();
  }

  /// Clears date slice, selected years, and airport/route filters in one tap.
  /// Pass [resetListFilter] to also return the list tab to [FlightListFilter.all].
  void clearAllFilters({bool resetListFilter = false}) {
    final next = state.copyWith(
      filter: resetListFilter ? FlightListFilter.all : null,
      clearDateRange: true,
      clearSelectedYears: true,
      clearSpatialFilters: true,
      clearSimulatedPhase: true,
    );
    final nextSelected = next.selectedFlight?.id;
    state = next.copyWith(
      selectedFlightId: nextSelected,
      clearSelectedFlight: nextSelected == null,
    );
    _persistUiStateSnapshot();
  }

  /// Loads generic non-personal sample flights strictly in-memory so evaluating
  /// Demo Mode never pollutes or overwrites persisted user data in Drift.
  void loadDemoFlights() {
    _localUserMutationOccurred = true;
    final now = DateTime.now().toUtc();
    final demo = SampleFlights.buildInitialFlights(now);
    state = FlightsDashboardState(
      flights: demo,
      selectedFlightId: demo.first.id,
      nowUtc: now,
      isDemoData: true,
      isHydrated: true,
    );
  }

  /// Imports flights parsed from user-supplied notes, JSON, or `.sql` dumps.
  FlightImportResult importFromText(
    String rawText, {
    bool includeNotTaken = false,
    bool replaceExisting = false,
  }) {
    final now = DateTime.now().toUtc();
    final importer = ref.read(flightNotesImporterProvider);
    final result = importer.parse(
      rawText,
      nowUtc: now,
      includeNotTaken: includeNotTaken,
    );
    return importParsedResult(result, replaceExisting: replaceExisting);
  }

  /// Applies an already-parsed [FlightImportResult] (from text, JSON, `.docx`,
  /// `.sql` dump, or binary `.sqlite` database) and persists to Drift.
  FlightImportResult importParsedResult(
    FlightImportResult result, {
    bool replaceExisting = false,
  }) {
    if (result.flights.isEmpty) {
      return result;
    }

    _localUserMutationOccurred = true;
    final sortedImported = List<Flight>.from(result.flights)
      ..sort(
        (a, b) => b.schedule.scheduledDeparture
            .compareTo(a.schedule.scheduledDeparture),
      );

    final shouldReplace = replaceExisting || state.isDemoData;
    final List<Flight> merged;
    if (shouldReplace) {
      merged = sortedImported;
    } else {
      // Deduplicate by flight ID (imported wins if matching ID) while preserving sort.
      final byId = <String, Flight>{
        for (final f in state.flights) f.id: f,
        for (final f in sortedImported) f.id: f,
      };
      merged = byId.values.toList()
        ..sort(
          (a, b) => b.schedule.scheduledDeparture
              .compareTo(a.schedule.scheduledDeparture),
        );
    }

    state = state.copyWith(
      flights: merged,
      selectedFlightId: merged.first.id,
      isDemoData: false,
      isHydrated: true,
      clearSimulatedPhase: true,
      clearDateRange: true,
      clearSelectedYears: true,
      clearSpatialFilters: true,
    );

    if (shouldReplace) {
      _enqueuePersistence((repo) => repo.replaceAllFlights(merged));
    } else {
      _enqueuePersistence((repo) => repo.upsertFlights(sortedImported));
    }
    _persistUiStateSnapshot();
    _notifyCloudSyncOfLocalMutation();
    return result;
  }

  /// Links a Google Docs / Keep feed and imports its fetched [plainText] payload.
  FlightImportResult importFromFetchedFeed({
    required GoogleFeedFetchResult fetched,
    String? bearerToken,
    bool includeNotTaken = false,
    bool replaceExisting = true,
  }) {
    final result = importFromText(
      fetched.plainText,
      includeNotTaken: includeNotTaken,
      replaceExisting: replaceExisting,
    );
    state = state.copyWith(
      linkedFeedRef: fetched.ref,
      linkedFeedBearerToken: bearerToken,
      linkedFeedTitle: fetched.documentTitle ?? fetched.ref.kind.label,
      lastFeedSyncAtUtc: DateTime.now().toUtc(),
      isSyncingFeed: false,
    );
    _persistUiStateSnapshot();
    return result;
  }

  /// Re-fetches and re-parses the currently linked Google Doc feed.
  Future<FlightImportResult> refreshLinkedFeed({
    bool includeNotTaken = false,
  }) async {
    final feedRef = state.linkedFeedRef;
    if (feedRef == null) {
      throw const GoogleFeedException(
        GoogleFeedErrorCode.invalidUrl,
        'No Google Doc feed is currently linked.',
      );
    }

    state = state.copyWith(isSyncingFeed: true);
    try {
      final service = ref.read(googleDocsFeedServiceProvider);
      final fetched = await service.fetch(
        feedRef,
        bearerToken: state.linkedFeedBearerToken,
      );
      return importFromFetchedFeed(
        fetched: fetched,
        bearerToken: state.linkedFeedBearerToken,
        includeNotTaken: includeNotTaken,
        replaceExisting: true,
      );
    } finally {
      state = state.copyWith(isSyncingFeed: false);
    }
  }

  void addCustomFlight({
    required String airlineCode,
    required String flightNumber,
    required Airport origin,
    required Airport destination,
    required DateTime departureUtc,
    required Duration duration,
    String? gate,
    String? terminal,
    String? aircraftModel,
    String? notes,
  }) {
    _localUserMutationOccurred = true;
    final now = DateTime.now().toUtc();
    final gc = ref.read(greatCircleEngineProvider);
    final distance = gc.distanceMiles(
      GeoPoint.fromAirport(origin),
      GeoPoint.fromAirport(destination),
    );

    final id = 'flight-${now.microsecondsSinceEpoch}';
    final arrivalUtc = departureUtc.toUtc().add(duration);
    final isPast = arrivalUtc.isBefore(now);
    final cleanNotes = notes?.trim();

    final flight = Flight(
      id: id,
      airlineCode: airlineCode.trim().isEmpty
          ? 'LOG'
          : airlineCode.trim().toUpperCase(),
      flightNumber:
          flightNumber.trim().isEmpty ? '001' : flightNumber.trim(),
      origin: origin,
      destination: destination,
      aircraft: (aircraftModel != null && aircraftModel.trim().isNotEmpty)
          ? Aircraft(
              model: aircraftModel.trim(),
              cruiseSpeedMph: 550,
              cruiseAltitudeFt: 37000,
            )
          : const Aircraft(
              model: 'Airbus A350-900',
              icaoTypeCode: 'A359',
              cruiseSpeedMph: 560,
              cruiseAltitudeFt: 38000,
            ),
      schedule: FlightSchedule(
        scheduledDeparture: departureUtc.toUtc(),
        scheduledArrival: arrivalUtc,
      ),
      logistics: AirportLogistics(
        departureGate: gate?.trim().isEmpty ?? true ? null : gate!.trim(),
        departureTerminal:
            terminal?.trim().isEmpty ?? true ? null : terminal!.trim(),
      ),
      status: OperationalStatus.forPhase(
        isPast ? FlightPhase.tripCompleted : FlightPhase.farOut,
        updatedAt: now,
      ),
      passenger: (cleanNotes != null && cleanNotes.isNotEmpty)
          ? PassengerInfo(notes: cleanNotes)
          : null,
      distanceMiles: distance,
      isArchived: isPast,
      createdAt: now,
      updatedAt: now,
      syncVersion: VectorTimestamp(
        modifiedAtUtc: now,
        deviceId: _deviceId,
        revision: 1,
      ),
    );

    final wasDemo = state.isDemoData;
    final base = wasDemo ? <Flight>[] : state.flights;
    state = state.copyWith(
      flights: <Flight>[flight, ...base],
      selectedFlightId: id,
      isDemoData: false,
      isHydrated: true,
      clearSimulatedPhase: true,
    );

    if (wasDemo) {
      _enqueuePersistence((repo) => repo.replaceAllFlights(<Flight>[flight]));
    } else {
      _enqueuePersistence((repo) => repo.upsertFlight(flight));
    }
    _persistUiStateSnapshot();
    _notifyCloudSyncOfLocalMutation();
  }

  void archiveSelectedFlight() {
    final selected = state.selectedFlight;
    if (selected == null) return;
    _localUserMutationOccurred = true;
    final now = DateTime.now().toUtc();
    Flight? archivedFlight;
    final updated = state.flights.map((f) {
      if (f.id != selected.id) return f;
      archivedFlight = f.copyWith(
        isArchived: true,
        updatedAt: now,
        syncVersion: f.syncVersion.increment(
          deviceId: _deviceId,
          atUtc: now,
        ),
      );
      return archivedFlight!;
    }).toList(growable: false);

    state = state.copyWith(flights: updated);
    if (!state.isDemoData && archivedFlight != null) {
      final toSave = archivedFlight!;
      _enqueuePersistence((repo) => repo.upsertFlight(toSave));
      _notifyCloudSyncOfLocalMutation();
    }
  }

  /// Updates an existing flight in-place, recomputing great-circle distance,
  /// incrementing its [VectorTimestamp], and persisting to Drift.
  void updateFlight(Flight edited) {
    _localUserMutationOccurred = true;
    final now = DateTime.now().toUtc();
    final gc = ref.read(greatCircleEngineProvider);
    final distance = (edited.origin.countryCode == 'XX' ||
            edited.destination.countryCode == 'XX')
        ? (edited.distanceMiles ?? 0.0)
        : gc.distanceMiles(
            GeoPoint.fromAirport(edited.origin),
            GeoPoint.fromAirport(edited.destination),
          );

    final stamped = edited.copyWith(
      distanceMiles: distance,
      updatedAt: now,
      syncVersion: edited.syncVersion.increment(
        deviceId: _deviceId,
        atUtc: now,
      ),
    );

    final updatedList = state.flights
        .map((f) => f.id == stamped.id ? stamped : f)
        .toList(growable: false);

    state = state.copyWith(
      flights: updatedList,
      selectedFlightId: stamped.id,
      clearSimulatedPhase: true,
    );

    if (!state.isDemoData) {
      _enqueuePersistence((repo) => repo.upsertFlight(stamped));
      _persistUiStateSnapshot();
      _notifyCloudSyncOfLocalMutation();
    }
  }

  /// Soft-deletes a flight by [flightId] (writing a tombstone to Drift so
  /// deletions propagate cleanly during multi-device Drive sync).
  void deleteFlight(String flightId) {
    _localUserMutationOccurred = true;
    final wasDemo = state.isDemoData;
    final remaining = state.flights
        .where((f) => f.id != flightId)
        .toList(growable: false);
    final next = state.copyWith(
      flights: remaining,
      clearSimulatedPhase: true,
    );
    final nextSelectedId = next.selectedFlight?.id;

    state = next.copyWith(
      selectedFlightId: nextSelectedId,
      clearSelectedFlight: nextSelectedId == null,
    );

    if (!wasDemo) {
      _enqueuePersistence((repo) => repo.softDeleteFlight(flightId));
      _persistUiStateSnapshot();
      _notifyCloudSyncOfLocalMutation();
    }
  }

  void clearAllFlights() {
    _localUserMutationOccurred = true;
    final wasDemo = state.isDemoData;
    state = FlightsDashboardState(
      flights: const <Flight>[],
      nowUtc: DateTime.now().toUtc(),
      isHydrated: true,
    );
    if (!wasDemo) {
      var driveEnabled = false;
      try {
        driveEnabled = ref.read(syncControllerProvider).isEnabled;
      } catch (_) {
        driveEnabled = false;
      }
      _enqueuePersistence((repo) async {
        if (driveEnabled) {
          await repo.softDeleteAllFlights();
        } else {
          await repo.clearAllFlights();
        }
        await repo.saveUiState(const PersistedUiState());
      });
      _notifyCloudSyncOfLocalMutation();
    }
  }

  /// Exports the user's flights as versioned `flighty_backup_v1.json`.
  String exportBackupJson() {
    final payload = FlightBackupPayload(
      exportedAt: DateTime.now().toUtc(),
      deviceId: _deviceId,
      flights: state.flights,
    );
    return const JsonEncoder.withIndent('  ').convert(payload.toJson());
  }

  /// Exports the user's flights as a portable SQLite `.sql` dump script.
  String exportSqlDump() {
    return SqliteDumpImporter.exportSqlDump(state.flights);
  }
}

final flightsControllerProvider =
    NotifierProvider<FlightsController, FlightsDashboardState>(
  FlightsController.new,
);

/// Computed [FlightCardState] for the currently selected flight (null when empty).
final selectedFlightCardStateProvider = Provider<FlightCardState?>((ref) {
  final dashboard = ref.watch(flightsControllerProvider);
  final selected = dashboard.selectedFlight;
  if (selected == null) return null;

  final engine = ref.watch(smartStateEngineProvider);
  return engine.evaluate(
    flight: selected,
    nowUtc: dashboard.nowUtc,
    phaseOverride: dashboard.simulatedPhase,
  );
});

/// Computed [FlightCardState] list for filtered flights in the sidebar / sheet.
final filteredFlightCardStatesProvider = Provider<List<FlightCardState>>((ref) {
  final dashboard = ref.watch(flightsControllerProvider);
  final engine = ref.watch(smartStateEngineProvider);
  final selectedId = dashboard.selectedFlight?.id;
  return dashboard.filteredFlights.map((flight) {
    final override = flight.id == selectedId ? dashboard.simulatedPhase : null;
    return engine.evaluate(
      flight: flight,
      nowUtc: dashboard.nowUtc,
      phaseOverride: override,
    );
  }).toList(growable: false);
});
