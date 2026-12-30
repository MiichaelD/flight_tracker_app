import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/flight_local_repository.dart';
import '../../data/local/local_database_providers.dart';
import '../../data/remote/aviation_weather_service.dart';
import '../../data/remote/flight_enrichment_service.dart';
import '../../domain/models/models.dart';
import '../flights/state/flights_controller.dart';

final aviationWeatherServiceProvider = Provider<AviationWeatherService>((ref) {
  final service = AviationWeatherService(
    greatCircle: ref.watch(greatCircleEngineProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

final flightEnrichmentServiceProvider = Provider<FlightEnrichmentService>((ref) {
  final service = FlightEnrichmentService(
    greatCircle: ref.watch(greatCircleEngineProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Reactive state for Phase 5 Online Flight Enrichment (M13) & Aviation Weather
/// Intelligence (M14).
class FlightIntelligenceState {
  const FlightIntelligenceState({
    this.isWeatherEnabled = true,
    this.provider = 'opensky',
    this.apiKey,
    this.weatherByRoute = const <String, RouteWeatherReport>{},
    this.loadingRoutes = const <String>{},
    this.isEnriching = false,
    this.isHydrated = false,
    this.lastStatusMessage,
  });

  final bool isWeatherEnabled;
  final String provider;
  final String? apiKey;
  final Map<String, RouteWeatherReport> weatherByRoute;
  final Set<String> loadingRoutes;
  final bool isEnriching;
  final bool isHydrated;
  final String? lastStatusMessage;

  static String routeKeyFor(Flight flight) =>
      '${flight.origin.iataCode.toUpperCase()}-${flight.destination.iataCode.toUpperCase()}';

  RouteWeatherReport? weatherFor(Flight? flight) {
    if (flight == null) return null;
    return weatherByRoute[routeKeyFor(flight)];
  }

  bool isLoadingWeatherFor(Flight? flight) {
    if (flight == null) return false;
    return loadingRoutes.contains(routeKeyFor(flight));
  }

  FlightIntelligenceState copyWith({
    bool? isWeatherEnabled,
    String? provider,
    String? apiKey,
    Map<String, RouteWeatherReport>? weatherByRoute,
    Set<String>? loadingRoutes,
    bool? isEnriching,
    bool? isHydrated,
    String? lastStatusMessage,
    bool clearApiKey = false,
    bool clearStatusMessage = false,
  }) {
    return FlightIntelligenceState(
      isWeatherEnabled: isWeatherEnabled ?? this.isWeatherEnabled,
      provider: provider ?? this.provider,
      apiKey: clearApiKey ? null : (apiKey ?? this.apiKey),
      weatherByRoute: weatherByRoute ?? this.weatherByRoute,
      loadingRoutes: loadingRoutes ?? this.loadingRoutes,
      isEnriching: isEnriching ?? this.isEnriching,
      isHydrated: isHydrated ?? this.isHydrated,
      lastStatusMessage:
          clearStatusMessage ? null : (lastStatusMessage ?? this.lastStatusMessage),
    );
  }
}

/// Manages Phase 5 aviation weather fetching, caching, live ADS-B / API
/// enrichment, and user-saved provider preferences.
class FlightIntelligenceController extends Notifier<FlightIntelligenceState> {
  Completer<void> _hydrationCompleter = Completer<void>();
  bool _disposed = false;

  Future<void> get whenHydrated => _hydrationCompleter.future;

  @override
  FlightIntelligenceState build() {
    _disposed = false;
    _hydrationCompleter = Completer<void>();
    ref.onDispose(() {
      _disposed = true;
    });

    unawaited(_hydrate());
    return const FlightIntelligenceState();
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
      final weatherEnabled = await repo.getLiveWeatherEnabled();
      final cfg = await repo.loadEnrichmentConfig();
      if (_disposed) return;

      state = state.copyWith(
        isWeatherEnabled: weatherEnabled,
        provider: cfg.provider,
        apiKey: cfg.apiKey,
        isHydrated: true,
      );
    } catch (e) {
      debugPrint('FlightIntelligence hydration skipped: $e');
      if (!_disposed) state = state.copyWith(isHydrated: true);
    } finally {
      if (!_hydrationCompleter.isCompleted) {
        _hydrationCompleter.complete();
      }
    }
  }

  Future<void> setWeatherEnabled(bool enabled) async {
    state = state.copyWith(isWeatherEnabled: enabled);
    final repo = _tryReadRepo();
    if (repo != null) {
      try {
        await repo.setLiveWeatherEnabled(enabled);
      } catch (_) {}
    }
  }

  Future<void> saveEnrichmentConfig({
    required String provider,
    String? apiKey,
  }) async {
    final cleanedKey = apiKey?.trim();
    final effectiveKey =
        (cleanedKey == null || cleanedKey.isEmpty) ? null : cleanedKey;
    state = state.copyWith(
      provider: provider,
      apiKey: effectiveKey,
      clearApiKey: effectiveKey == null,
    );
    final repo = _tryReadRepo();
    if (repo != null) {
      try {
        await repo.saveEnrichmentConfig(
          provider: provider,
          apiKey: effectiveKey,
        );
      } catch (_) {}
    }
  }

  /// Fetches keyless origin & destination weather and route wind intelligence
  /// for [flight]. Safe to call repeatedly (15-min cache per airport).
  Future<RouteWeatherReport?> fetchWeatherForFlight(
    Flight flight, {
    bool forceRefresh = false,
  }) async {
    if (_disposed || !state.isWeatherEnabled) return null;
    final key = FlightIntelligenceState.routeKeyFor(flight);
    if (!forceRefresh && state.weatherByRoute.containsKey(key)) {
      return state.weatherByRoute[key];
    }
    if (state.loadingRoutes.contains(key)) return null;

    state = state.copyWith(
      loadingRoutes: <String>{...state.loadingRoutes, key},
    );

    try {
      final service = ref.read(aviationWeatherServiceProvider);
      final report = await service.fetchRouteWeather(
        origin: flight.origin,
        destination: flight.destination,
        forceRefresh: forceRefresh,
      );
      if (_disposed) return report;

      final nextMap = Map<String, RouteWeatherReport>.from(state.weatherByRoute);
      if (report != null) {
        nextMap[key] = report;
      }
      final nextLoading = Set<String>.from(state.loadingRoutes)..remove(key);
      state = state.copyWith(
        weatherByRoute: nextMap,
        loadingRoutes: nextLoading,
      );
      return report;
    } catch (e) {
      if (!_disposed) {
        final nextLoading = Set<String>.from(state.loadingRoutes)..remove(key);
        state = state.copyWith(
          loadingRoutes: nextLoading,
          lastStatusMessage: 'Weather unavailable offline.',
        );
      }
      return null;
    }
  }

  /// Enriches [flight] using M13 (AviationStack if API key configured + keyless
  /// OpenSky ADS-B + offline fleet/schedule fallback) and refreshes M14 weather.
  Future<FlightEnrichmentResult> enrichFlight(Flight flight) async {
    state = state.copyWith(isEnriching: true, clearStatusMessage: true);
    try {
      final enrichmentService = ref.read(flightEnrichmentServiceProvider);
      final result = await enrichmentService.enrichFlight(
        flight,
        provider: state.provider,
        apiKey: state.apiKey,
      );

      if (result.hasUpdates && !_disposed) {
        ref
            .read(flightsControllerProvider.notifier)
            .updateFlight(result.enrichedFlight);
      }

      if (state.isWeatherEnabled && !_disposed) {
        await fetchWeatherForFlight(
          result.enrichedFlight,
          forceRefresh: true,
        );
      }

      final msg = result.hasUpdates
          ? '${result.sourceLabel}: updated ${result.updatedFields.join(', ')}.'
          : '${result.sourceLabel}: flight details already up to date.';

      if (!_disposed) {
        state = state.copyWith(
          isEnriching: false,
          lastStatusMessage: msg,
        );
      }
      return result;
    } catch (e) {
      if (!_disposed) {
        state = state.copyWith(
          isEnriching: false,
          lastStatusMessage: 'Enrichment failed: $e',
        );
      }
      return FlightEnrichmentResult(
        enrichedFlight: flight,
        sourceLabel: 'Offline',
        updatedFields: const <String>[],
      );
    }
  }
}

final flightIntelligenceControllerProvider =
    NotifierProvider<FlightIntelligenceController, FlightIntelligenceState>(
  FlightIntelligenceController.new,
);
