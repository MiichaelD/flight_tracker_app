import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../../core/math/geo_point.dart';
import '../../core/math/great_circle_engine.dart';
import '../../domain/models/models.dart';
import '../flights/engine/smart_state_engine.dart';

/// Interactive dark-mode world map canvas powered by `flutter_map` (CartoDB Dark
/// Matter tiles) and our offline [GreatCircleEngine] for geodesic route arcs
/// and dead-reckoning aircraft telemetry.
class GreatCircleMapCanvas extends StatefulWidget {
  const GreatCircleMapCanvas({
    super.key,
    required this.allFlights,
    required this.selectedCardState,
    required this.totalMiles,
    required this.uniqueAirportCount,
    required this.uniqueCountryCount,
    this.dateSliceLabel,
    this.bottomOverlayPadding = 0.0,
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
  final GreatCircleEngine engine;

  @override
  State<GreatCircleMapCanvas> createState() => _GreatCircleMapCanvasState();
}

class _GreatCircleMapCanvasState extends State<GreatCircleMapCanvas> {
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

    // Check if the route crosses the antimeridian (e.g. SFO -> NRT).
    final crossesAntimeridian = _crossesAntimeridian(waypoints);
    if (crossesAntimeridian) {
      // Center smoothly on the midpoint of the Pacific arc.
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
          44,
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
          36,
          48 + widget.bottomOverlayPadding,
        ),
      ),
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

  /// Splits a sequence of great-circle waypoints into contiguous segments
  /// whenever consecutive longitudes wrap across the ±180° antimeridian.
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

    // 1. Background Passport flight network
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
            color: FlightyColors.accent.withValues(alpha: 0.30),
          ),
        );
      }
    }

    // 2. Highlighted selected flight great-circle arc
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

      // Full route track
      for (final seg in _splitAntimeridianSegments(waypoints)) {
        polylines.add(
          Polyline(
            points: seg,
            strokeWidth: 2.2,
            color: FlightyColors.textSecondary.withValues(alpha: 0.55),
          ),
        );
      }

      // Completed / flown portion with glow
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

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];
    final selected = widget.selectedCardState;

    // Background airport dots
    final seenAirports = <String>{};
    if (selected != null) {
      seenAirports.add(selected.flight.origin.iataCode);
      seenAirports.add(selected.flight.destination.iataCode);
    }

    for (final flight in widget.allFlights) {
      if (flight.isDeleted) continue;
      for (final airport in <Airport>[flight.origin, flight.destination]) {
        if (airport.countryCode == 'XX') continue;
        if (!seenAirports.add(airport.iataCode)) continue;
        markers.add(
          Marker(
            point: LatLng(airport.latitude, airport.longitude),
            width: 8,
            height: 8,
            child: Container(
              decoration: BoxDecoration(
                color: FlightyColors.accent.withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      }
    }

    // Selected origin, destination & live aircraft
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
          child: _AirportBeaconMarker(iata: origin.iataCode, accent: accent),
        ),
      );
      markers.add(
        Marker(
          point: LatLng(dest.latitude, dest.longitude),
          width: 56,
          height: 36,
          alignment: Alignment.topCenter,
          child: _AirportBeaconMarker(iata: dest.iataCode, accent: accent),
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

  @override
  Widget build(BuildContext context) {
    final selected = widget.selectedCardState;
    final telemetry = selected?.telemetry;
    final isAirborne = selected?.phase.category == PhaseCategory.airborne;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mapBgColor =
        isDark ? const Color(0xFF1F2126) : const Color(0xFFE4EAF1);
    final baseTileUrl = isDark
        ? 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}'
        : 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}';
    final refTileUrl = isDark
        ? 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}'
        : 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Reference/MapServer/tile/{z}/{y}/{x}';

    return Container(
      color: mapBgColor,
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
              backgroundColor: mapBgColor,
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
              // Keyless Esri World Dark/Light Gray Canvas basemap (ArcGIS uses {z}/{y}/{x}).
              TileLayer(
                key: ValueKey<String>(baseTileUrl),
                urlTemplate: baseTileUrl,
                userAgentPackageName: 'com.example.flight_tracker',
                maxNativeZoom: 16,
                errorTileCallback: (TileImage tile, Object error, StackTrace? st) {
                  // Fail silently when offline or during headless widget tests.
                },
              ),
              // Subtle city, ocean, and country reference labels.
              TileLayer(
                key: ValueKey<String>(refTileUrl),
                urlTemplate: refTileUrl,
                userAgentPackageName: 'com.example.flight_tracker',
                maxNativeZoom: 16,
                errorTileCallback: (TileImage tile, Object error, StackTrace? st) {
                  // Fail silently when offline or during headless widget tests.
                },
              ),
              PolylineLayer(polylines: _buildPolylines()),
              MarkerLayer(markers: _buildMarkers()),
            ],
          ),

          // Top HUD bar: Route telemetry or Passport summary + camera buttons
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
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        if (selected != null)
                          _HudPill(
                            icon: Icons.public_rounded,
                            label:
                                '${selected.flight.routeLabel} · ${_formatMiles(selected.totalDistanceMiles)} MI',
                            accentColor:
                                FlightyColors.foregroundFor(selected.severity),
                          )
                        else
                          _HudPill(
                            icon: Icons.radar_rounded,
                            label: context.l10n.mapReadyHud,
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
                                '${widget.dateSliceLabel != null ? '${widget.dateSliceLabel!.toUpperCase()} · ' : ''}${context.l10n.mapStatsHud(widget.allFlights.length, widget.uniqueAirportCount, _formatMiles(widget.totalMiles))}',
                            accentColor: FlightyColors.accent,
                          ),
                      ],
                    ),
                  ),
                  if (widget.allFlights.isNotEmpty) ...<Widget>[
                    const SizedBox(width: 6),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _MapControlButton(
                          tooltip: context.l10n.tooltipFocusSelectedRoute,
                          icon: Icons.center_focus_strong_rounded,
                          onTap: _fitSelectedFlight,
                        ),
                        const SizedBox(height: 6),
                        _MapControlButton(
                          tooltip: context.l10n.tooltipShowAllRoutes,
                          icon: Icons.zoom_out_map_rounded,
                          onTap: _fitAllFlights,
                        ),
                      ],
                    ),
                  ],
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
                    context.l10n.mapEmptyPrompt,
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

class _AirportBeaconMarker extends StatelessWidget {
  const _AirportBeaconMarker({
    required this.iata,
    required this.accent,
  });

  final String iata;
  final Color accent;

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
          child: Text(
            iata,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: FlightyColors.textPrimary,
              height: 1.0,
            ),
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

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: FlightyColors.canvas.withValues(alpha: 0.85),
        shape: CircleBorder(
          side: BorderSide(color: FlightyColors.border),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 17, color: FlightyColors.textPrimary),
          ),
        ),
      ),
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
