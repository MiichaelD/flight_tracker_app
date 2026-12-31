import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../../core/data/airport_directory.dart';
import '../../core/math/geo_point.dart';
import '../../core/math/great_circle_engine.dart';
import '../../core/math/solar_terminator.dart';
import '../../data/remote/airport_status_service.dart';
import '../../domain/models/models.dart';
import '../airports/airport_status_controller.dart';
import '../airports/airports_status_sheet.dart';
import '../flights/engine/smart_state_engine.dart';
import '../flights/state/flights_controller.dart';
import 'map_layers_controller.dart';
import 'map_layers_sheets.dart';

/// Interactive world map canvas powered by `flutter_map` with:
/// - Keyless Esri basemaps (Adaptive Dark/Light Gray Canvas, World Imagery
///   Satellite, World Terrain/Physical) using ArcGIS `{z}/{y}/{x}` ordering
/// - Keyless live precipitation radar overlays (RainViewer Global + IEM/NOAA
///   US NEXRAD) + floating Rain/Snow legend pill (M15)
/// - Toggleable pure-Dart real-time Day/Night solar terminator `PolygonLayer` (M15)
/// - Live Green/Amber/Red Airport Status dots + Control Tower button (M16)
/// - Offline [GreatCircleEngine] geodesic arcs & aircraft telemetry.
class GreatCircleMapCanvas extends ConsumerStatefulWidget {
  const GreatCircleMapCanvas({
    super.key,
    required this.allFlights,
    required this.selectedCardState,
    required this.totalMiles,
    required this.uniqueAirportCount,
    required this.uniqueCountryCount,
    this.dateSliceLabel,
    this.bottomOverlayPadding = 0.0,
    this.onOpenAirportsStatus,
    this.engine = const GreatCircleEngine(),
  });

  final List<Flight> allFlights;
  final FlightCardState? selectedCardState;
  final double totalMiles;
  final int uniqueAirportCount;
  final int uniqueCountryCount;
  final String? dateSliceLabel;

  /// Extra bottom padding used when auto-framing routes on mobile so the
  /// great-circle arc stays centered above the bottom sheet.
  final double bottomOverlayPadding;

  /// Triggered when tapping the top-right Control Tower button (M16).
  final VoidCallback? onOpenAirportsStatus;
  final GreatCircleEngine engine;

  @override
  ConsumerState<GreatCircleMapCanvas> createState() =>
      _GreatCircleMapCanvasState();
}

class _GreatCircleMapCanvasState extends ConsumerState<GreatCircleMapCanvas> {
  final MapController _mapController = MapController();
  bool _mapReady = false;
  String? _lastFramedFlightId;

  @override
  void didUpdateWidget(covariant GreatCircleMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_mapReady) return;

    final sliceChanged = oldWidget.dateSliceLabel != widget.dateSliceLabel ||
        oldWidget.allFlights.length != widget.allFlights.length;
    final newId = widget.selectedCardState?.flight.id;

    if (sliceChanged && widget.allFlights.isNotEmpty) {
      _lastFramedFlightId = newId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitAllFlights();
      });
    } else if (newId != null && newId != _lastFramedFlightId) {
      _lastFramedFlightId = newId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitSelectedFlight();
      });
    }
  }

  void _fitSelectedFlight() {
    final selected = widget.selectedCardState?.flight;
    if (!_mapReady || selected == null) return;
    if (selected.origin.countryCode == 'XX' ||
        selected.destination.countryCode == 'XX') {
      return;
    }

    final origin = GeoPoint.fromAirport(selected.origin);
    final dest = GeoPoint.fromAirport(selected.destination);
    final waypoints = widget.engine.generateArcWaypoints(
      origin,
      dest,
      segments: 32,
    );

    if (_crossesAntimeridian(waypoints)) {
      final mid = widget.engine.interpolatePosition(origin, dest, 0.5);
      _mapController.move(LatLng(mid.latitude, mid.longitude), 2.3);
      return;
    }

    final latLngs = waypoints
        .map((p) => LatLng(p.latitude, p.longitude))
        .toList(growable: false);

    final bounds = LatLngBounds.fromPoints(latLngs);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        maxZoom: 7.0,
        padding: EdgeInsets.fromLTRB(
          44,
          96,
          64,
          48 + widget.bottomOverlayPadding,
        ),
      ),
    );
  }

  void _fitAllFlights() {
    if (!_mapReady) return;
    final pts = <LatLng>[];
    for (final f in widget.allFlights) {
      if (f.isDeleted) continue;
      if (f.origin.countryCode != 'XX') {
        pts.add(LatLng(f.origin.latitude, f.origin.longitude));
      }
      if (f.destination.countryCode != 'XX') {
        pts.add(LatLng(f.destination.latitude, f.destination.longitude));
      }
    }
    if (pts.isEmpty) {
      _mapController.move(const LatLng(24.0, -30.0), 2.0);
      return;
    }
    if (pts.length == 1) {
      _mapController.move(pts.first, 5.0);
      return;
    }
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(pts),
        maxZoom: 6.0,
        padding: EdgeInsets.fromLTRB(
          36,
          96,
          64,
          48 + widget.bottomOverlayPadding,
        ),
      ),
    );
  }

  Future<void> _openMapStyleSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const MapStyleSheet(),
    );
  }

  Future<void> _openWeatherLayersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const WeatherLayersSheet(),
    );
  }

  bool _crossesAntimeridian(List<GeoPoint> points) {
    for (var i = 1; i < points.length; i++) {
      if ((points[i].longitude - points[i - 1].longitude).abs() > 180.0) {
        return true;
      }
    }
    return false;
  }

  List<List<LatLng>> _splitAntimeridianSegments(List<GeoPoint> points) {
    if (points.length < 2) return const <List<LatLng>>[];
    final segments = <List<LatLng>>[];
    var current = <LatLng>[LatLng(points.first.latitude, points.first.longitude)];

    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      if ((curr.longitude - prev.longitude).abs() > 180.0) {
        if (current.length >= 2) segments.add(current);
        current = <LatLng>[LatLng(curr.latitude, curr.longitude)];
      } else {
        current.add(LatLng(curr.latitude, curr.longitude));
      }
    }
    if (current.length >= 2) segments.add(current);
    return segments;
  }

  List<Polyline> _buildPolylines() {
    final polylines = <Polyline>[];
    final selected = widget.selectedCardState;
    final selectedId = selected?.flight.id;

    final drawnRoutes = <String>{};
    for (final flight in widget.allFlights) {
      if (flight.id == selectedId || flight.isDeleted) continue;
      if (flight.origin.countryCode == 'XX' ||
          flight.destination.countryCode == 'XX') {
        continue;
      }

      final routeKey =
          flight.origin.iataCode.compareTo(flight.destination.iataCode) < 0
              ? '${flight.origin.iataCode}-${flight.destination.iataCode}'
              : '${flight.destination.iataCode}-${flight.origin.iataCode}';
      if (!drawnRoutes.add(routeKey)) continue;

      final waypoints = widget.engine.generateArcWaypoints(
        GeoPoint.fromAirport(flight.origin),
        GeoPoint.fromAirport(flight.destination),
        segments: 24,
      );
      for (final seg in _splitAntimeridianSegments(waypoints)) {
        polylines.add(
          Polyline(
            points: seg,
            strokeWidth: 1.5,
            color: FlightyColors.accent.withValues(alpha: 0.34),
          ),
        );
      }
    }

    if (selected != null &&
        selected.flight.origin.countryCode != 'XX' &&
        selected.flight.destination.countryCode != 'XX') {
      final origin = GeoPoint.fromAirport(selected.flight.origin);
      final dest = GeoPoint.fromAirport(selected.flight.destination);
      final accent = FlightyColors.foregroundFor(selected.severity);
      final waypoints = widget.engine.generateArcWaypoints(
        origin,
        dest,
        segments: 64,
      );

      for (final seg in _splitAntimeridianSegments(waypoints)) {
        polylines.add(
          Polyline(
            points: seg,
            strokeWidth: 2.2,
            color: FlightyColors.textSecondary.withValues(alpha: 0.55),
          ),
        );
      }

      final progress = selected.progressFraction.clamp(0.0, 1.0);
      if (progress > 0.0) {
        final splitIndex = (progress * (waypoints.length - 1)).round();
        final flown = waypoints.sublist(0, math.max(2, splitIndex + 1));
        for (final seg in _splitAntimeridianSegments(flown)) {
          polylines.add(
            Polyline(
              points: seg,
              strokeWidth: 7.0,
              color: accent.withValues(alpha: 0.28),
            ),
          );
          polylines.add(
            Polyline(
              points: seg,
              strokeWidth: 3.0,
              color: accent,
            ),
          );
        }
      }
    }

    return polylines;
  }

  List<Marker> _buildMarkers(AirportStatusState airportStatus) {
    final markers = <Marker>[];
    final selected = widget.selectedCardState;

    final seenAirports = <String>{};
    if (selected != null) {
      seenAirports.add(selected.flight.origin.iataCode.toUpperCase());
      seenAirports.add(selected.flight.destination.iataCode.toUpperCase());
    }

    // 1. Live Green/Amber/Red Airport Status dots + Favorites (M16)
    if (airportStatus.showStatusDotsOnMap) {
      final statusAirportCodes = <String>{
        ...airportStatus.statusByIata.keys,
        ...airportStatus.favoriteAirports,
      };
      for (final code in statusAirportCodes) {
        if (seenAirports.contains(code)) continue;
        final airport = AirportDirectory.byIata[code];
        if (airport == null || airport.countryCode == 'XX') continue;
        seenAirports.add(code);

        final info = airportStatus.statusByIata[code];
        final isFavorite = airportStatus.favoriteAirports.contains(code);
        final dotColor = info != null
            ? airportStatusColor(info.level)
            : FlightyColors.amber;

        final showMiniLabel = isFavorite ||
            (info != null && info.level != AirportStatusLevel.normal);

        if (showMiniLabel) {
          markers.add(
            Marker(
              point: LatLng(airport.latitude, airport.longitude),
              width: 64,
              height: 28,
              alignment: Alignment.center,
              child: _AirportStatusMapMarker(
                iata: code,
                color: dotColor,
                isFavorite: isFavorite,
              ),
            ),
          );
        } else {
          markers.add(
            Marker(
              point: LatLng(airport.latitude, airport.longitude),
              width: 12,
              height: 12,
              child: Container(
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: FlightyColors.canvas.withValues(alpha: 0.85),
                    width: 1.5,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: dotColor.withValues(alpha: 0.55),
                      blurRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
          );
        }
      }
    }

    // 2. Remaining background Passport airport dots
    for (final flight in widget.allFlights) {
      if (flight.isDeleted) continue;
      for (final airport in <Airport>[flight.origin, flight.destination]) {
        if (airport.countryCode == 'XX') continue;
        final code = airport.iataCode.toUpperCase();
        if (!seenAirports.add(code)) continue;
        markers.add(
          Marker(
            point: LatLng(airport.latitude, airport.longitude),
            width: 8,
            height: 8,
            child: Container(
              decoration: BoxDecoration(
                color: FlightyColors.accent.withValues(alpha: 0.72),
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      }
    }

    // 3. Selected origin, destination & live aircraft
    if (selected != null &&
        selected.flight.origin.countryCode != 'XX' &&
        selected.flight.destination.countryCode != 'XX') {
      final accent = FlightyColors.foregroundFor(selected.severity);
      final origin = selected.flight.origin;
      final dest = selected.flight.destination;

      markers.add(
        Marker(
          point: LatLng(origin.latitude, origin.longitude),
          width: 56,
          height: 36,
          alignment: Alignment.topCenter,
          child: _AirportBeaconMarker(
            iata: origin.iataCode,
            accent: accent,
            statusColor: airportStatus.showStatusDotsOnMap
                ? (airportStatus.statusByIata[origin.iataCode.toUpperCase()] !=
                        null
                    ? airportStatusColor(
                        airportStatus
                            .statusByIata[origin.iataCode.toUpperCase()]!
                            .level,
                      )
                    : null)
                : null,
          ),
        ),
      );
      markers.add(
        Marker(
          point: LatLng(dest.latitude, dest.longitude),
          width: 56,
          height: 36,
          alignment: Alignment.topCenter,
          child: _AirportBeaconMarker(
            iata: dest.iataCode,
            accent: accent,
            statusColor: airportStatus.showStatusDotsOnMap
                ? (airportStatus.statusByIata[dest.iataCode.toUpperCase()] !=
                        null
                    ? airportStatusColor(
                        airportStatus
                            .statusByIata[dest.iataCode.toUpperCase()]!
                            .level,
                      )
                    : null)
                : null,
          ),
        ),
      );

      final progress = selected.progressFraction.clamp(0.0, 1.0);
      if (progress > 0.0 && progress < 1.0) {
        final tel = selected.telemetry;
        final aircraftGeo = tel != null
            ? GeoPoint(latitude: tel.latitude, longitude: tel.longitude)
            : widget.engine.interpolatePosition(
                GeoPoint.fromAirport(origin),
                GeoPoint.fromAirport(dest),
                progress,
              );
        final headingDeg = tel?.headingDegrees ??
            widget.engine.initialBearingDegrees(
              aircraftGeo,
              GeoPoint.fromAirport(dest),
            );
        markers.add(
          Marker(
            point: LatLng(aircraftGeo.latitude, aircraftGeo.longitude),
            width: 32,
            height: 32,
            child: Transform.rotate(
              angle: headingDeg * math.pi / 180.0,
              child: Container(
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.airplanemode_active_rounded,
                  size: 18,
                  color: FlightyColors.textPrimary,
                ),
              ),
            ),
          ),
        );
      }
    }

    return markers;
  }

  ({String baseUrl, String? refUrl, int maxNativeZoom, Color bgColor})
      _resolveEsriBasemap(MapBaseStyle style, bool isDark) {
    switch (style) {
      case MapBaseStyle.adaptive:
        return (
          baseUrl: isDark
              ? 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}'
              : 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}',
          refUrl: isDark
              ? 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}'
              : 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
          maxNativeZoom: 16,
          bgColor: isDark ? const Color(0xFF1F2126) : const Color(0xFFE4EAF1),
        );
      case MapBaseStyle.satellite:
        return (
          baseUrl:
              'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
          refUrl:
              'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
          maxNativeZoom: 17,
          bgColor: const Color(0xFF0A1424),
        );
      case MapBaseStyle.terrain:
        return (
          baseUrl:
              'https://server.arcgisonline.com/ArcGIS/rest/services/World_Terrain_Base/MapServer/tile/{z}/{y}/{x}',
          refUrl:
              'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Reference_Overlay/MapServer/tile/{z}/{y}/{x}',
          maxNativeZoom: 13,
          bgColor: const Color(0xFFCADAE8),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selected = widget.selectedCardState;
    final telemetry = selected?.telemetry;
    final isAirborne = selected?.phase.category == PhaseCategory.airborne;

    final layers = ref.watch(mapLayersControllerProvider);
    final layersController = ref.read(mapLayersControllerProvider.notifier);
    final airportStatus = ref.watch(airportStatusControllerProvider);
    final nowUtc = ref.watch(
      flightsControllerProvider.select((s) => s.nowUtc),
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final basemap = _resolveEsriBasemap(layers.baseStyle, isDark);
    final weatherTileUrl = layers.activeWeatherTileUrl;

    final terminatorPoints = layers.showTerminator
        ? SolarTerminator.nightPolygon(nowUtc, stepDegrees: 3.0)
        : null;

    final towerStatusLevel = airportStatus.headlineStatusLevel;
    final towerBadgeColor = towerStatusLevel != null
        ? airportStatusColor(towerStatusLevel)
        : null;

    return Container(
      color: basemap.bgColor,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(28.0, -45.0),
              initialZoom: 2.2,
              minZoom: 1.5,
              maxZoom: 14.0,
              backgroundColor: basemap.bgColor,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onMapReady: () {
                _mapReady = true;
                if (widget.selectedCardState != null) {
                  _lastFramedFlightId = widget.selectedCardState!.flight.id;
                  _fitSelectedFlight();
                }
              },
            ),
            children: <Widget>[
              // 1. Keyless Esri Basemap (ArcGIS {z}/{y}/{x})
              TileLayer(
                key: ValueKey<String>(basemap.baseUrl),
                urlTemplate: basemap.baseUrl,
                userAgentPackageName: 'com.example.flight_tracker',
                maxNativeZoom: basemap.maxNativeZoom,
                errorTileCallback:
                    (TileImage tile, Object error, StackTrace? st) {},
              ),
              // 2. Subtle Esri city/country reference overlay
              if (basemap.refUrl != null)
                TileLayer(
                  key: ValueKey<String>(basemap.refUrl!),
                  urlTemplate: basemap.refUrl!,
                  userAgentPackageName: 'com.example.flight_tracker',
                  maxNativeZoom: basemap.maxNativeZoom,
                  errorTileCallback:
                      (TileImage tile, Object error, StackTrace? st) {},
                ),
              // 3. Keyless live precipitation radar overlay (RainViewer / NOAA NEXRAD)
              if (weatherTileUrl != null)
                TileLayer(
                  key: ValueKey<String>('radar_$weatherTileUrl'),
                  urlTemplate: weatherTileUrl,
                  userAgentPackageName: 'com.example.flight_tracker',
                  maxNativeZoom: layers.weatherLayer ==
                          WeatherRadarLayer.rainViewerGlobal
                      ? 7
                      : 10,
                  tileBuilder: (
                    BuildContext ctx,
                    Widget tileWidget,
                    TileImage tile,
                  ) {
                    return Opacity(opacity: 0.62, child: tileWidget);
                  },
                  errorTileCallback:
                      (TileImage tile, Object error, StackTrace? st) {},
                ),
              // 4. Real-time pure-Dart Day/Night solar terminator PolygonLayer (M15)
              if (terminatorPoints != null && terminatorPoints.length >= 3)
                PolygonLayer(
                  key: const ValueKey<String>('solar_terminator_layer'),
                  polygons: <Polygon>[
                    Polygon(
                      points: terminatorPoints,
                      color: const Color(0xFF040916).withValues(
                        alpha: isDark ? 0.42 : 0.28,
                      ),
                      borderColor: FlightyColors.amber.withValues(alpha: 0.45),
                      borderStrokeWidth: 1.2,
                    ),
                  ],
                ),
              // 5. Great-circle flight arcs
              PolylineLayer(polylines: _buildPolylines()),
              // 6. Airport beacons, live status dots, and active aircraft
              MarkerLayer(markers: _buildMarkers(airportStatus)),
            ],
          ),

          // Top HUD bar + Top-Right Floating Glass Pill Stack (M15 + M16)
          Positioned(
            top: 10,
            left: 12,
            right: 12,
            child: SafeArea(
              bottom: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            if (selected != null)
                              _HudPill(
                                icon: Icons.public_rounded,
                                label:
                                    '${selected.flight.routeLabel} · ${_formatMiles(selected.totalDistanceMiles)} MI',
                                accentColor: FlightyColors.foregroundFor(
                                  selected.severity,
                                ),
                              )
                            else
                              _HudPill(
                                icon: Icons.radar_rounded,
                                label: l10n.mapReadyHud,
                                accentColor: FlightyColors.accent,
                              ),
                            if (isAirborne && telemetry != null)
                              _HudPill(
                                icon: Icons.sensors_rounded,
                                label:
                                    '${telemetry.flightLevelLabel ?? '${(telemetry.altitudeFt ?? 0).round()} FT'} · ${(telemetry.groundSpeedMph ?? 0).round()} MPH',
                                accentColor: FlightyColors.green,
                              )
                            else if (widget.allFlights.isNotEmpty)
                              _HudPill(
                                icon: Icons.flight_rounded,
                                label:
                                    '${widget.dateSliceLabel != null ? '${widget.dateSliceLabel!.toUpperCase()} · ' : ''}${l10n.mapStatsHud(widget.allFlights.length, widget.uniqueAirportCount, _formatMiles(widget.totalMiles))}',
                                accentColor: FlightyColors.accent,
                              ),
                          ],
                        ),
                        // Floating Rain/Snow Legend Pill when radar is active (M15)
                        if (layers.hasActiveWeatherLayer) ...<Widget>[
                          const SizedBox(height: 8),
                          WeatherRadarLegendPill(
                            key: const ValueKey<String>(
                              'weather_radar_legend_pill',
                            ),
                            layer: layers.weatherLayer,
                            isLoading: layers.isLoadingRadar,
                            onDismiss: () => layersController
                                .setWeatherLayer(WeatherRadarLayer.none),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Top-Right Floating Glass Pill Stack (M15 + M16 + Camera)
                  _FloatingGlassPillStack(
                    children: <Widget>[
                      _GlassStackIconButton(
                        key: const ValueKey<String>('map_style_pill_btn'),
                        tooltip: l10n.tooltipMapStyle,
                        icon: layers.baseStyle == MapBaseStyle.satellite
                            ? Icons.satellite_alt_rounded
                            : layers.baseStyle == MapBaseStyle.terrain
                                ? Icons.terrain_rounded
                                : Icons.layers_rounded,
                        isActive: layers.baseStyle != MapBaseStyle.adaptive,
                        activeColor: FlightyColors.accent,
                        onTap: _openMapStyleSheet,
                      ),
                      _GlassStackIconButton(
                        key: const ValueKey<String>('map_weather_pill_btn'),
                        tooltip: l10n.tooltipWeatherLayers,
                        icon: layers.hasActiveWeatherLayer
                            ? Icons.thunderstorm_rounded
                            : Icons.cloud_outlined,
                        isActive: layers.hasActiveWeatherLayer,
                        activeColor: FlightyColors.accent,
                        onTap: _openWeatherLayersSheet,
                      ),
                      _GlassStackIconButton(
                        key: const ValueKey<String>('map_terminator_pill_btn'),
                        tooltip: l10n.tooltipDayNightTerminator,
                        icon: layers.showTerminator
                            ? Icons.brightness_4_rounded
                            : Icons.brightness_4_outlined,
                        isActive: layers.showTerminator,
                        activeColor: FlightyColors.amber,
                        onTap: layersController.toggleTerminator,
                      ),
                      if (widget.onOpenAirportsStatus != null)
                        _GlassStackIconButton(
                          key: const ValueKey<String>(
                            'map_control_tower_pill_btn',
                          ),
                          tooltip: l10n.tooltipControlTower,
                          icon: Icons.cell_tower_rounded,
                          isActive: towerBadgeColor != null,
                          activeColor: towerBadgeColor ?? FlightyColors.accent,
                          statusDotColor: towerBadgeColor,
                          onTap: widget.onOpenAirportsStatus!,
                        ),
                      if (widget.allFlights.isNotEmpty) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Divider(
                            height: 1,
                            color: FlightyColors.border.withValues(alpha: 0.8),
                          ),
                        ),
                        _GlassStackIconButton(
                          tooltip: l10n.tooltipFocusSelectedRoute,
                          icon: Icons.center_focus_strong_rounded,
                          onTap: _fitSelectedFlight,
                        ),
                        _GlassStackIconButton(
                          tooltip: l10n.tooltipShowAllRoutes,
                          icon: Icons.zoom_out_map_rounded,
                          onTap: _fitAllFlights,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Empty state helper chip
          if (widget.allFlights.isEmpty)
            Align(
              alignment: const Alignment(0, -0.35),
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: FlightyColors.canvas.withValues(alpha: 0.84),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: FlightyColors.border),
                  ),
                  child: Text(
                    l10n.mapEmptyPrompt,
                    style: FlightyTextStyles.monoCaption,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatMiles(double miles) {
    final rounded = miles.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < rounded.length; i++) {
      final remaining = rounded.length - i;
      if (i > 0 && remaining % 3 == 0) buf.write(',');
      buf.write(rounded[i]);
    }
    return buf.toString();
  }
}

class _FloatingGlassPillStack extends StatelessWidget {
  const _FloatingGlassPillStack({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: 40,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: FlightyColors.surface.withValues(alpha: 0.80),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: FlightyColors.border.withValues(alpha: 0.9),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _GlassStackIconButton extends StatelessWidget {
  const _GlassStackIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.isActive = false,
    this.activeColor,
    this.statusDotColor,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;
  final Color? activeColor;
  final Color? statusDotColor;

  @override
  Widget build(BuildContext context) {
    final tint = isActive
        ? (activeColor ?? FlightyColors.accent)
        : FlightyColors.textPrimary;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 36,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                if (isActive)
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                  ),
                Icon(icon, size: 18, color: tint),
                if (statusDotColor != null)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusDotColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: FlightyColors.surface,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AirportStatusMapMarker extends StatelessWidget {
  const _AirportStatusMapMarker({
    required this.iata,
    required this.color,
    required this.isFavorite,
  });

  final String iata;
  final Color color;
  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: FlightyColors.canvas.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isFavorite ? FlightyColors.amber : color,
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            iata,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: FlightyColors.textPrimary,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _AirportBeaconMarker extends StatelessWidget {
  const _AirportBeaconMarker({
    required this.iata,
    required this.accent,
    this.statusColor,
  });

  final String iata;
  final Color accent;
  final Color? statusColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: FlightyColors.canvas.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: accent.withValues(alpha: 0.7)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (statusColor != null) ...<Widget>[
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 3),
              ],
              Text(
                iata,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: FlightyColors.textPrimary,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: FlightyColors.textPrimary,
            shape: BoxShape.circle,
            border: Border.all(color: accent, width: 2),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: accent.withValues(alpha: 0.65),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({
    required this.icon,
    required this.label,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: FlightyColors.canvas.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accentColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: accentColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: FlightyTextStyles.monoPill.copyWith(
                fontSize: 11,
                color: FlightyColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
