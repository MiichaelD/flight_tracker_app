import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../data/local/flight_local_repository.dart';
import '../../data/local/local_database_providers.dart';

/// Selectable keyless Esri basemap styles (M15).
enum MapBaseStyle {
  adaptive,
  satellite,
  terrain;

  static MapBaseStyle fromName(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final value in MapBaseStyle.values) {
      if (value.name == normalized) return value;
    }
    return MapBaseStyle.adaptive;
  }
}

/// Selectable keyless live precipitation radar overlays (M15).
enum WeatherRadarLayer {
  none,
  rainViewerGlobal,
  noaaNexradUs;

  static WeatherRadarLayer fromName(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final value in WeatherRadarLayer.values) {
      if (value.name.toLowerCase() == normalized) return value;
    }
    return WeatherRadarLayer.none;
  }
}

/// Resolved RainViewer radar frame metadata.
class RainViewerFrame {
  const RainViewerFrame({
    required this.tileUrlTemplate,
    required this.frameTimeUtc,
  });

  final String tileUrlTemplate;
  final DateTime frameTimeUtc;
}

/// Keyless client for RainViewer's public global precipitation radar metadata
/// endpoint (`https://api.rainviewer.com/public/weather-maps.json`).
class RainViewerService {
  RainViewerService({http.Client? httpClient})
      : _http = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  static final Uri _metadataUri =
      Uri.https('api.rainviewer.com', '/public/weather-maps.json');

  final http.Client _http;
  final bool _ownsClient;

  /// Fetches the latest global RainViewer radar tile URL template.
  ///
  /// Uses color scheme `2` (Universal Blue / Rain & Snow mix) and smooth snow
  /// styling `1_1`.
  Future<RainViewerFrame?> fetchLatestRadarFrame() async {
    final response =
        await _http.get(_metadataUri).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) return null;

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) return null;

    final host = (decoded['host'] as String?)?.trim();
    final radar = decoded['radar'] as Map<String, dynamic>?;
    final past = radar?['past'] as List<dynamic>?;
    if (host == null || host.isEmpty || past == null || past.isEmpty) {
      return null;
    }

    final latest = past.last;
    if (latest is! Map<String, dynamic>) return null;

    final path = (latest['path'] as String?)?.trim();
    final timeSec = (latest['time'] as num?)?.toInt();
    if (path == null || path.isEmpty) return null;

    final normalizedHost =
        host.endsWith('/') ? host.substring(0, host.length - 1) : host;
    final normalizedPath = path.startsWith('/') ? path : '/$path';

    return RainViewerFrame(
      tileUrlTemplate: '$normalizedHost$normalizedPath/256/{z}/{x}/{y}/2/1_1.png',
      frameTimeUtc: timeSec != null
          ? DateTime.fromMillisecondsSinceEpoch(timeSec * 1000, isUtc: true)
          : DateTime.now().toUtc(),
    );
  }

  void dispose() {
    if (_ownsClient) {
      _http.close();
    }
  }
}

/// Reactive state for M15 Map Layers & Day/Night Solar Terminator.
class MapLayersState {
  const MapLayersState({
    this.baseStyle = MapBaseStyle.adaptive,
    this.weatherLayer = WeatherRadarLayer.none,
    this.showTerminator = true,
    this.rainViewerTileUrl,
    this.rainViewerFrameTimeUtc,
    this.isLoadingRadar = false,
    this.isHydrated = false,
  });

  /// Keyless Iowa Environmental Mesonet (IEM) / NOAA US NEXRAD base
  /// reflectivity composite TileLayer URL (standard `{z}/{x}/{y}`).
  static const String noaaNexradTileUrl =
      'https://mesonet.agron.iastate.edu/cache/tile.py/1.0.0/nexrad-n0q-900913/{z}/{x}/{y}.png';

  final MapBaseStyle baseStyle;
  final WeatherRadarLayer weatherLayer;
  final bool showTerminator;
  final String? rainViewerTileUrl;
  final DateTime? rainViewerFrameTimeUtc;
  final bool isLoadingRadar;
  final bool isHydrated;

  /// Active weather radar tile URL template, or `null` when weather overlay is
  /// off or still loading RainViewer metadata.
  String? get activeWeatherTileUrl {
    switch (weatherLayer) {
      case WeatherRadarLayer.none:
        return null;
      case WeatherRadarLayer.noaaNexradUs:
        return noaaNexradTileUrl;
      case WeatherRadarLayer.rainViewerGlobal:
        return rainViewerTileUrl;
    }
  }

  bool get hasActiveWeatherLayer => weatherLayer != WeatherRadarLayer.none;

  MapLayersState copyWith({
    MapBaseStyle? baseStyle,
    WeatherRadarLayer? weatherLayer,
    bool? showTerminator,
    String? rainViewerTileUrl,
    DateTime? rainViewerFrameTimeUtc,
    bool? isLoadingRadar,
    bool? isHydrated,
  }) {
    return MapLayersState(
      baseStyle: baseStyle ?? this.baseStyle,
      weatherLayer: weatherLayer ?? this.weatherLayer,
      showTerminator: showTerminator ?? this.showTerminator,
      rainViewerTileUrl: rainViewerTileUrl ?? this.rainViewerTileUrl,
      rainViewerFrameTimeUtc:
          rainViewerFrameTimeUtc ?? this.rainViewerFrameTimeUtc,
      isLoadingRadar: isLoadingRadar ?? this.isLoadingRadar,
      isHydrated: isHydrated ?? this.isHydrated,
    );
  }
}

final rainViewerServiceProvider = Provider<RainViewerService>((ref) {
  final service = RainViewerService();
  ref.onDispose(service.dispose);
  return service;
});

/// Manages M15 Map Style, Weather Radar layers, and Day/Night Terminator state,
/// persisted in Drift's `sync_metadata` table.
class MapLayersController extends Notifier<MapLayersState> {
  Completer<void> _hydrationCompleter = Completer<void>();
  bool _disposed = false;
  bool _userChanged = false;

  Future<void> get whenHydrated => _hydrationCompleter.future;

  @override
  MapLayersState build() {
    _disposed = false;
    _userChanged = false;
    _hydrationCompleter = Completer<void>();
    ref.onDispose(() {
      _disposed = true;
    });

    unawaited(_hydrate());
    return const MapLayersState();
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
      final prefs = await repo.loadMapLayerPreferences();
      if (_disposed || _userChanged) return;

      final restoredWeather = WeatherRadarLayer.fromName(prefs.weatherLayer);
      state = state.copyWith(
        baseStyle: MapBaseStyle.fromName(prefs.baseStyle),
        weatherLayer: restoredWeather,
        showTerminator: prefs.showTerminator,
        isHydrated: true,
      );

      if (restoredWeather == WeatherRadarLayer.rainViewerGlobal) {
        unawaited(refreshRainViewer());
      }
    } catch (e) {
      debugPrint('Map layers hydration skipped: $e');
      if (!_disposed) state = state.copyWith(isHydrated: true);
    } finally {
      if (!_hydrationCompleter.isCompleted) {
        _hydrationCompleter.complete();
      }
    }
  }

  Future<void> _persist() async {
    final repo = _tryReadRepo();
    if (repo == null) return;
    try {
      await repo.saveMapLayerPreferences(
        baseStyle: state.baseStyle.name,
        weatherLayer: state.weatherLayer.name,
        showTerminator: state.showTerminator,
      );
    } catch (e) {
      debugPrint('Map layers persistence skipped: $e');
    }
  }

  Future<void> setBaseStyle(MapBaseStyle style) async {
    _userChanged = true;
    state = state.copyWith(baseStyle: style);
    await _persist();
  }

  Future<void> setWeatherLayer(WeatherRadarLayer layer) async {
    _userChanged = true;
    state = state.copyWith(weatherLayer: layer);
    await _persist();
    if (layer == WeatherRadarLayer.rainViewerGlobal &&
        state.rainViewerTileUrl == null) {
      unawaited(refreshRainViewer());
    }
  }

  Future<void> toggleTerminator() async {
    _userChanged = true;
    state = state.copyWith(showTerminator: !state.showTerminator);
    await _persist();
  }

  Future<void> setTerminatorVisible(bool visible) async {
    _userChanged = true;
    state = state.copyWith(showTerminator: visible);
    await _persist();
  }

  Future<void> refreshRainViewer() async {
    if (_disposed || state.isLoadingRadar) return;
    state = state.copyWith(isLoadingRadar: true);
    try {
      final service = ref.read(rainViewerServiceProvider);
      final frame = await service.fetchLatestRadarFrame();
      if (_disposed) return;
      state = state.copyWith(
        rainViewerTileUrl: frame?.tileUrlTemplate ?? state.rainViewerTileUrl,
        rainViewerFrameTimeUtc:
            frame?.frameTimeUtc ?? state.rainViewerFrameTimeUtc,
        isLoadingRadar: false,
      );
    } catch (e) {
      debugPrint('RainViewer radar metadata unavailable: $e');
      if (!_disposed) {
        state = state.copyWith(isLoadingRadar: false);
      }
    }
  }
}

final mapLayersControllerProvider =
    NotifierProvider<MapLayersController, MapLayersState>(
  MapLayersController.new,
);
