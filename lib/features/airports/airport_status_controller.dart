import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/airport_directory.dart';
import '../../data/local/flight_local_repository.dart';
import '../../data/local/local_database_providers.dart';
import '../../data/remote/airport_status_service.dart';
import '../../domain/models/airport.dart';
import '../flights/state/flights_controller.dart';
import '../intelligence/flight_intelligence_controller.dart';

final airportStatusServiceProvider = Provider<AirportStatusService>((ref) {
  final service = AirportStatusService(
    weatherService: ref.watch(aviationWeatherServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Reactive state for M16 Live Airport Status & Persisted Favorite Airports.
class AirportStatusState {
  const AirportStatusState({
    this.favoriteAirports = const <String>{},
    this.statusByIata = const <String, AirportStatusInfo>{},
    this.isLoading = false,
    this.showStatusDotsOnMap = true,
    this.faaFeedAvailable = false,
    this.lastUpdatedUtc,
    this.isHydrated = false,
  });

  final Set<String> favoriteAirports;
  final Map<String, AirportStatusInfo> statusByIata;
  final bool isLoading;
  final bool showStatusDotsOnMap;
  final bool faaFeedAvailable;
  final DateTime? lastUpdatedUtc;
  final bool isHydrated;

  int get normalCount => statusByIata.values
      .where((s) => s.level == AirportStatusLevel.normal)
      .length;

  int get delaysCount => statusByIata.values
      .where((s) => s.level == AirportStatusLevel.delays)
      .length;

  int get disruptedCount => statusByIata.values
      .where((s) => s.level == AirportStatusLevel.disrupted)
      .length;

  /// Worst active status among tracked/favorite airports for the Control Tower badge.
  AirportStatusLevel? get headlineStatusLevel {
    if (statusByIata.isEmpty) return null;
    if (disruptedCount > 0) return AirportStatusLevel.disrupted;
    if (delaysCount > 0) return AirportStatusLevel.delays;
    return AirportStatusLevel.normal;
  }

  AirportStatusState copyWith({
    Set<String>? favoriteAirports,
    Map<String, AirportStatusInfo>? statusByIata,
    bool? isLoading,
    bool? showStatusDotsOnMap,
    bool? faaFeedAvailable,
    DateTime? lastUpdatedUtc,
    bool? isHydrated,
  }) {
    return AirportStatusState(
      favoriteAirports: favoriteAirports ?? this.favoriteAirports,
      statusByIata: statusByIata ?? this.statusByIata,
      isLoading: isLoading ?? this.isLoading,
      showStatusDotsOnMap: showStatusDotsOnMap ?? this.showStatusDotsOnMap,
      faaFeedAvailable: faaFeedAvailable ?? this.faaFeedAvailable,
      lastUpdatedUtc: lastUpdatedUtc ?? this.lastUpdatedUtc,
      isHydrated: isHydrated ?? this.isHydrated,
    );
  }
}

/// Manages M16 Favorite Airports persistence (Drift `sync_metadata`) and live
/// FAA NAS + Open-Meteo airport operational status lookups.
class AirportStatusController extends Notifier<AirportStatusState> {
  static const List<String> defaultMajorHubs = <String>[
    'SFO',
    'LAX',
    'JFK',
    'EWR',
    'ORD',
    'ATL',
    'DFW',
    'DEN',
    'SEA',
    'MIA',
    'LHR',
    'CDG',
    'FRA',
    'AMS',
    'MAD',
    'HND',
    'SIN',
    'DXB',
    'MEX',
    'PTY',
  ];

  Completer<void> _hydrationCompleter = Completer<void>();
  bool _disposed = false;
  bool _userChangedFavorites = false;

  Future<void> get whenHydrated => _hydrationCompleter.future;

  @override
  AirportStatusState build() {
    _disposed = false;
    _userChangedFavorites = false;
    _hydrationCompleter = Completer<void>();
    ref.onDispose(() {
      _disposed = true;
    });

    unawaited(_hydrate());
    return const AirportStatusState();
  }

  FlightLocalRepository? _tryReadRepo() {
    try {
      return ref.read(flightLocalRepositoryProvider);
    } catch (_) {
      return null;
    }
  }

  Future<void> _hydrate() async {
    try {
      final repo = _tryReadRepo();
      if (repo == null) {
        if (!_disposed) state = state.copyWith(isHydrated: true);
        return;
      }
      final saved = await repo.getFavoriteAirports();
      if (_disposed || _userChangedFavorites) return;
      state = state.copyWith(
        favoriteAirports: Set<String>.unmodifiable(saved),
        isHydrated: true,
      );
    } catch (e) {
      debugPrint('Airport favorites hydration skipped: $e');
      if (!_disposed) state = state.copyWith(isHydrated: true);
    } finally {
      if (!_hydrationCompleter.isCompleted) {
        _hydrationCompleter.complete();
      }
    }
  }

  Future<bool> toggleFavorite(String rawIata) async {
    final code = AirportDirectory.normalizeCode(rawIata);
    if (code.isEmpty) return false;

    _userChangedFavorites = true;
    final updated = Set<String>.from(state.favoriteAirports);
    final added = !updated.remove(code);
    if (added) {
      updated.add(code);
    }
    state = state.copyWith(
      favoriteAirports: Set<String>.unmodifiable(updated),
    );

    final repo = _tryReadRepo();
    if (repo != null) {
      try {
        await repo.setFavoriteAirports(updated);
      } catch (e) {
        debugPrint('Favorite airports persistence skipped: $e');
      }
    }
    return added;
  }

  void toggleShowStatusDotsOnMap() {
    state = state.copyWith(showStatusDotsOnMap: !state.showStatusDotsOnMap);
  }

  /// Refreshes FAA NAS US Ground Delays/Stops + Open-Meteo aviation weather
  /// delay risk for favorites, user-flown airports, and major global hubs.
  Future<void> refreshStatuses({
    Iterable<Airport> extraAirports = const <Airport>[],
    bool forceRefresh = false,
  }) async {
    if (_disposed || state.isLoading) return;
    state = state.copyWith(isLoading: true);

    try {
      final targets = <String, Airport>{};

      void addByCode(String code) {
        final norm = AirportDirectory.normalizeCode(code);
        final resolved = AirportDirectory.byIata[norm];
        if (resolved != null) {
          targets.putIfAbsent(norm, () => resolved);
        }
      }

      // 1. User favorites first
      for (final fav in state.favoriteAirports) {
        addByCode(fav);
      }
      // 2. Extra explicitly requested airports
      for (final airport in extraAirports) {
        if (airport.countryCode != 'XX') {
          targets.putIfAbsent(airport.iataCode.toUpperCase(), () => airport);
        }
      }
      // 3. Airports from user's logged flights (up to 12 most recent)
      try {
        final flights = ref.read(flightsControllerProvider).flights;
        for (final f in flights.take(12)) {
          if (f.isDeleted) continue;
          if (f.origin.countryCode != 'XX') {
            targets.putIfAbsent(f.origin.iataCode.toUpperCase(), () => f.origin);
          }
          if (f.destination.countryCode != 'XX') {
            targets.putIfAbsent(
              f.destination.iataCode.toUpperCase(),
              () => f.destination,
            );
          }
        }
      } catch (_) {}

      // 4. Fill with major global hubs (cap total Open-Meteo calls to 18)
      for (final hub in defaultMajorHubs) {
        if (targets.length >= 18) break;
        addByCode(hub);
      }

      final service = ref.read(airportStatusServiceProvider);
      final result = await service.fetchAirportStatuses(
        targets.values,
        forceRefresh: forceRefresh,
      );
      if (_disposed) return;

      final merged = Map<String, AirportStatusInfo>.from(state.statusByIata)
        ..addAll(result.statusesByIata);

      state = state.copyWith(
        statusByIata: Map<String, AirportStatusInfo>.unmodifiable(merged),
        isLoading: false,
        faaFeedAvailable: result.faaFeedSucceeded,
        lastUpdatedUtc: result.fetchedAtUtc,
      );
    } catch (e) {
      debugPrint('Airport status refresh failed: $e');
      if (!_disposed) {
        state = state.copyWith(isLoading: false);
      }
    }
  }
}

final airportStatusControllerProvider =
    NotifierProvider<AirportStatusController, AirportStatusState>(
  AirportStatusController.new,
);
