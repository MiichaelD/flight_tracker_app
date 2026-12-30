import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../../data/remote/aviation_weather_service.dart';
import '../flights/state/flights_controller.dart';
import 'flight_intelligence_controller.dart';

/// Bottom sheet for Phase 5 Online Flight Enrichment (M13) & Keyless Aviation
/// Weather / Route Intelligence (M14).
class FlightIntelligenceSheet extends ConsumerStatefulWidget {
  const FlightIntelligenceSheet({super.key});

  @override
  ConsumerState<FlightIntelligenceSheet> createState() =>
      _FlightIntelligenceSheetState();
}

class _FlightIntelligenceSheetState
    extends ConsumerState<FlightIntelligenceSheet> {
  late final TextEditingController _apiKeyController;
  bool _showApiSettings = false;
  bool _syncedFromState = false;

  @override
  void initState() {
    super.initState();
    final intel = ref.read(flightIntelligenceControllerProvider);
    _apiKeyController = TextEditingController(text: intel.apiKey ?? '');
    _syncedFromState = (intel.apiKey ?? '').isNotEmpty;

    final selected = ref.read(flightsControllerProvider).selectedFlight;
    if (selected != null && intel.isWeatherEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(flightIntelligenceControllerProvider.notifier)
            .fetchWeatherForFlight(selected);
      });
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Color _riskColor(WeatherDelayRisk risk) {
    switch (risk) {
      case WeatherDelayRisk.low:
        return FlightyColors.green;
      case WeatherDelayRisk.moderate:
        return FlightyColors.amber;
      case WeatherDelayRisk.high:
        return FlightyColors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final intel = ref.watch(flightIntelligenceControllerProvider);
    final selectedFlight = ref.watch(flightsControllerProvider).selectedFlight;
    final weather = intel.weatherFor(selectedFlight);
    final isLoadingWeather = intel.isLoadingWeatherFor(selectedFlight);

    if (!_syncedFromState &&
        intel.isHydrated &&
        intel.apiKey != null &&
        intel.apiKey!.isNotEmpty &&
        _apiKeyController.text.isEmpty) {
      _apiKeyController.text = intel.apiKey!;
      _syncedFromState = true;
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 14,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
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
                    Icons.radar_rounded,
                    color: FlightyColors.accent,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.intelTitle,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: FlightyColors.textPrimary,
                          ),
                        ),
                        Text(
                          l10n.intelSubtitle,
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
              const SizedBox(height: 14),

              // Opt-in toggle for keyless weather & route intelligence
              Material(
                color: FlightyColors.surfaceElevated,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: FlightyColors.border),
                ),
                child: SwitchListTile(
                  value: intel.isWeatherEnabled,
                  activeThumbColor: FlightyColors.green,
                  onChanged: (bool value) {
                    ref
                        .read(flightIntelligenceControllerProvider.notifier)
                        .setWeatherEnabled(value);
                    if (value && selectedFlight != null) {
                      ref
                          .read(flightIntelligenceControllerProvider.notifier)
                          .fetchWeatherForFlight(selectedFlight);
                    }
                  },
                  title: Text(
                    l10n.intelWeatherToggleTitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: FlightyColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    l10n.intelWeatherToggleSubtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: FlightyColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Selected flight Route Weather & Wind card
              if (selectedFlight != null) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: FlightyColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: FlightyColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            '${selectedFlight.routeLabel} · ${l10n.intelWeatherHeader}',
                            style: FlightyTextStyles.monoCaption,
                          ),
                          const Spacer(),
                          if (isLoadingWeather)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else if (intel.isWeatherEnabled)
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => ref
                                  .read(flightIntelligenceControllerProvider
                                      .notifier)
                                  .fetchWeatherForFlight(
                                    selectedFlight,
                                    forceRefresh: true,
                                  ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                child: Text(
                                  l10n.intelRefresh,
                                  style: FlightyTextStyles.monoCaption.copyWith(
                                    color: FlightyColors.accent,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (!intel.isWeatherEnabled)
                        Text(
                          l10n.intelWeatherDisabledNote,
                          style: TextStyle(
                            fontSize: 12,
                            color: FlightyColors.textSecondary,
                          ),
                        )
                      else if (weather == null)
                        Text(
                          isLoadingWeather
                              ? l10n.intelLoadingWeather
                              : l10n.intelNoWeatherYet,
                          style: TextStyle(
                            fontSize: 12,
                            color: FlightyColors.textSecondary,
                          ),
                        )
                      else ...<Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _AirportWeatherColumn(
                                weather: weather.origin,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _AirportWeatherColumn(
                                weather: weather.destination,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _riskColor(weather.delayRisk)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _riskColor(weather.delayRisk)
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                              child: Text(
                                '${l10n.intelDelayRisk}: ${weather.delayRisk.label.toUpperCase()}',
                                style: FlightyTextStyles.monoCaption.copyWith(
                                  color: _riskColor(weather.delayRisk),
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              weather.windImpactSummary,
                              style: FlightyTextStyles.monoCaption.copyWith(
                                color: FlightyColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          weather.delayReason,
                          style: TextStyle(
                            fontSize: 12,
                            color: FlightyColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // M13 Live Flight Lookup & Enrichment CTA
                FilledButton.icon(
                  onPressed: intel.isEnriching
                      ? null
                      : () async {
                          await ref
                              .read(
                                  flightIntelligenceControllerProvider.notifier)
                              .enrichFlight(selectedFlight);
                        },
                  icon: intel.isEnriching
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(
                    intel.isEnriching
                        ? l10n.intelEnriching
                        : l10n.intelEnrichCta(selectedFlight.designator),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: FlightyColors.accent,
                    foregroundColor: FlightyColors.isDark
                        ? FlightyColors.canvas
                        : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (intel.lastStatusMessage != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    intel.lastStatusMessage!,
                    style: TextStyle(
                      fontSize: 12,
                      color: FlightyColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 10),
              ],

              // Optional AviationStack API Key configuration
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () =>
                    setState(() => _showApiSettings = !_showApiSettings),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        _showApiSettings
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: FlightyColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          l10n.intelAdvancedApiTitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: FlightyColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_showApiSettings) ...<Widget>[
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _apiKeyController,
                        obscureText: true,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: l10n.intelApiKeyLabel,
                          hintText: 'AviationStack API key',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () async {
                        final trimmed = _apiKeyController.text.trim();
                        await ref
                            .read(flightIntelligenceControllerProvider.notifier)
                            .saveEnrichmentConfig(
                              provider:
                                  trimmed.isEmpty ? 'opensky' : 'aviationstack',
                              apiKey: trimmed,
                            );
                      },
                      child: Text(l10n.actionSave),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AirportWeatherColumn extends StatelessWidget {
  const _AirportWeatherColumn({required this.weather});

  final AirportWeather weather;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: FlightyColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FlightyColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                weather.iataCode,
                style: FlightyTextStyles.monoPill.copyWith(
                  color: FlightyColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                weather.flightCategory.code,
                style: FlightyTextStyles.monoCaption.copyWith(
                  color: weather.flightCategory == FlightCategory.vfr
                      ? FlightyColors.green
                      : (weather.flightCategory == FlightCategory.mvfr
                          ? FlightyColors.amber
                          : FlightyColors.red),
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${weather.temperatureC.round()}°C / ${weather.temperatureF.round()}°F',
            style: FlightyTextStyles.monoTelemetry.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 2),
          Text(
            '${weather.conditionLabel} · ${weather.windSpeedKnots.round()} kt',
            style: TextStyle(
              fontSize: 11.5,
              color: FlightyColors.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
