import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import 'map_layers_controller.dart';

/// Bottom sheet for selecting the keyless Esri basemap style (M15).
class MapStyleSheet extends ConsumerWidget {
  const MapStyleSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final layers = ref.watch(mapLayersControllerProvider);
    final controller = ref.read(mapLayersControllerProvider.notifier);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: FlightyColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Icon(
                  Icons.layers_rounded,
                  color: FlightyColors.accent,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.mapStyleSheetTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: FlightyColors.textPrimary,
                        ),
                      ),
                      Text(
                        l10n.mapStyleSheetSubtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: FlightyColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _LayerOptionTile(
              key: const ValueKey<String>('map_style_adaptive'),
              icon: Icons.contrast_rounded,
              accent: FlightyColors.accent,
              title: l10n.mapStyleAdaptive,
              subtitle: l10n.mapStyleAdaptiveDesc,
              selected: layers.baseStyle == MapBaseStyle.adaptive,
              onTap: () async {
                await controller.setBaseStyle(MapBaseStyle.adaptive);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 8),
            _LayerOptionTile(
              key: const ValueKey<String>('map_style_satellite'),
              icon: Icons.satellite_alt_rounded,
              accent: FlightyColors.green,
              title: l10n.mapStyleSatellite,
              subtitle: l10n.mapStyleSatelliteDesc,
              selected: layers.baseStyle == MapBaseStyle.satellite,
              onTap: () async {
                await controller.setBaseStyle(MapBaseStyle.satellite);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 8),
            _LayerOptionTile(
              key: const ValueKey<String>('map_style_terrain'),
              icon: Icons.terrain_rounded,
              accent: FlightyColors.amber,
              title: l10n.mapStyleTerrain,
              subtitle: l10n.mapStyleTerrainDesc,
              selected: layers.baseStyle == MapBaseStyle.terrain,
              onTap: () async {
                await controller.setBaseStyle(MapBaseStyle.terrain);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet for toggling keyless RainViewer Global Radar or IEM/NOAA US
/// NEXRAD overlays (M15).
class WeatherLayersSheet extends ConsumerWidget {
  const WeatherLayersSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final layers = ref.watch(mapLayersControllerProvider);
    final controller = ref.read(mapLayersControllerProvider.notifier);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: FlightyColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.thunderstorm_rounded,
                    color: FlightyColors.accent,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.weatherLayersTitle,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: FlightyColors.textPrimary,
                          ),
                        ),
                        Text(
                          l10n.weatherLayersSubtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: FlightyColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (layers.weatherLayer == WeatherRadarLayer.rainViewerGlobal)
                    IconButton(
                      tooltip: l10n.airportStatusRefresh,
                      onPressed: layers.isLoadingRadar
                          ? null
                          : controller.refreshRainViewer,
                      icon: layers.isLoadingRadar
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 20),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _LayerOptionTile(
                key: const ValueKey<String>('weather_layer_off'),
                icon: Icons.layers_clear_rounded,
                accent: FlightyColors.textSecondary,
                title: l10n.weatherLayerOff,
                subtitle: l10n.weatherLayerOffDesc,
                selected: layers.weatherLayer == WeatherRadarLayer.none,
                onTap: () => controller.setWeatherLayer(WeatherRadarLayer.none),
              ),
              const SizedBox(height: 8),
              _LayerOptionTile(
                key: const ValueKey<String>('weather_layer_rainviewer'),
                icon: Icons.public_rounded,
                accent: FlightyColors.accent,
                title: l10n.weatherLayerRainViewer,
                subtitle: l10n.weatherLayerRainViewerDesc,
                selected:
                    layers.weatherLayer == WeatherRadarLayer.rainViewerGlobal,
                onTap: () => controller
                    .setWeatherLayer(WeatherRadarLayer.rainViewerGlobal),
              ),
              const SizedBox(height: 8),
              _LayerOptionTile(
                key: const ValueKey<String>('weather_layer_nexrad'),
                icon: Icons.radar_rounded,
                accent: FlightyColors.green,
                title: l10n.weatherLayerNoaaNexrad,
                subtitle: l10n.weatherLayerNoaaNexradDesc,
                selected:
                    layers.weatherLayer == WeatherRadarLayer.noaaNexradUs,
                onTap: () =>
                    controller.setWeatherLayer(WeatherRadarLayer.noaaNexradUs),
              ),
              const SizedBox(height: 14),
              // Rain / Snow color scale preview
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FlightyColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: FlightyColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _PrecipitationScaleRow(
                      label: l10n.weatherLegendRain,
                      lightLabel: l10n.weatherLegendLight,
                      heavyLabel: l10n.weatherLegendHeavy,
                      colors: const <Color>[
                        Color(0xFF38BDF8),
                        Color(0xFF22C55E),
                        Color(0xFFFACC15),
                        Color(0xFFF97316),
                        Color(0xFFEF4444),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _PrecipitationScaleRow(
                      label: l10n.weatherLegendSnow,
                      lightLabel: l10n.weatherLegendLight,
                      heavyLabel: l10n.weatherLegendHeavy,
                      colors: const <Color>[
                        Color(0xFFBAE6FD),
                        Color(0xFF818CF8),
                        Color(0xFFC084FC),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating frosted-glass Rain/Snow legend pill displayed on the map while a
/// live precipitation radar overlay is active (M15).
class WeatherRadarLegendPill extends StatelessWidget {
  const WeatherRadarLegendPill({
    super.key,
    required this.layer,
    required this.isLoading,
    required this.onDismiss,
  });

  final WeatherRadarLayer layer;
  final bool isLoading;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sourceLabel = layer == WeatherRadarLayer.rainViewerGlobal
        ? 'RAINVIEWER'
        : 'NOAA NEXRAD';

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: FlightyColors.surface.withValues(alpha: 0.84),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: FlightyColors.accent.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (isLoading)
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 1.8),
                )
              else
                Icon(
                  Icons.radar_rounded,
                  size: 13,
                  color: FlightyColors.accent,
                ),
              const SizedBox(width: 6),
              Text(
                sourceLabel,
                style: FlightyTextStyles.monoPill.copyWith(
                  fontSize: 10,
                  color: FlightyColors.accent,
                ),
              ),
              const SizedBox(width: 8),
              _MiniGradientChip(
                label: l10n.weatherLegendRain,
                colors: const <Color>[
                  Color(0xFF38BDF8),
                  Color(0xFF22C55E),
                  Color(0xFFFACC15),
                  Color(0xFFEF4444),
                ],
              ),
              const SizedBox(width: 8),
              _MiniGradientChip(
                label: l10n.weatherLegendSnow,
                colors: const <Color>[
                  Color(0xFFBAE6FD),
                  Color(0xFF818CF8),
                  Color(0xFFC084FC),
                ],
              ),
              const SizedBox(width: 4),
              Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onDismiss,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: FlightyColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniGradientChip extends StatelessWidget {
  const _MiniGradientChip({
    required this.label,
    required this.colors,
  });

  final String label;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: FlightyColors.textSecondary,
          ),
        ),
        const SizedBox(width: 4),
        Container(
          width: 34,
          height: 6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(colors: colors),
          ),
        ),
      ],
    );
  }
}

class _PrecipitationScaleRow extends StatelessWidget {
  const _PrecipitationScaleRow({
    required this.label,
    required this.lightLabel,
    required this.heavyLabel,
    required this.colors,
  });

  final String label;
  final String lightLabel;
  final String heavyLabel;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 54,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: FlightyColors.textPrimary,
            ),
          ),
        ),
        Text(
          lightLabel,
          style: FlightyTextStyles.monoCaption.copyWith(fontSize: 9.5),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(colors: colors),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          heavyLabel,
          style: FlightyTextStyles.monoCaption.copyWith(fontSize: 9.5),
        ),
      ],
    );
  }
}

class _LayerOptionTile extends StatelessWidget {
  const _LayerOptionTile({
    super.key,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? accent.withValues(alpha: 0.14)
          : FlightyColors.surfaceElevated,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : FlightyColors.border,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: FlightyColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: FlightyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, size: 20, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}
