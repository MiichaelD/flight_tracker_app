import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../flights/state/flights_controller.dart';
import 'passport_stats_engine.dart';

final passportStatsEngineProvider = Provider<PassportStatsEngine>((ref) {
  return const PassportStatsEngine();
});

/// Reactive [PassportStats] computed from the currently sliced flights.
final passportStatsProvider = Provider<PassportStats>((ref) {
  final dashboard = ref.watch(flightsControllerProvider);
  final engine = ref.watch(passportStatsEngineProvider);
  return engine.compute(dashboard.dateFilteredFlights);
});

/// Flighty-inspired Passport & Travel Stats Logbook bottom sheet (M12).
class PassportSheet extends ConsumerWidget {
  const PassportSheet({super.key});

  String _formatInt(int value) {
    final raw = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final rem = raw.length - i;
      if (i > 0 && rem % 3 == 0) buf.write(',');
      buf.write(raw[i]);
    }
    return buf.toString();
  }

  String _formatHours(Duration duration) {
    final hours = duration.inHours;
    final mins = duration.inMinutes % 60;
    if (hours == 0) return '${mins}m';
    return '${_formatInt(hours)}h ${mins}m';
  }

  Future<void> _copySummary(
    BuildContext context,
    PassportStats stats,
    String scopeLabel,
  ) async {
    final l10n = context.l10n;
    final lines = <String>[
      '✈️ ${l10n.passportTitle} ($scopeLabel)',
      '• ${l10n.passportFlights}: ${stats.totalFlights}',
      '• ${l10n.passportDistance}: ${_formatInt(stats.totalMiles.round())} mi (${_formatInt(stats.totalKilometers.round())} km)',
      '• ${l10n.passportFlightTime}: ${_formatHours(stats.totalDuration)}',
      '• ${l10n.passportAirports}: ${stats.uniqueAirportCount} | ${l10n.passportCountries}: ${stats.uniqueCountryCount}',
      '• ${l10n.passportEarthLaps}: ${stats.earthCircumnavigations.toStringAsFixed(2)}× | ${l10n.passportToMoon}: ${stats.moonProgressPercent.toStringAsFixed(1)}%',
      if (stats.topRoute != null)
        '• ${l10n.passportTopRoute}: ${stats.topRoute!.label} (${stats.topRoute!.flightCount}×)',
      if (stats.longestFlight != null)
        '• ${l10n.passportLongestFlight}: ${stats.longestFlight!.routeLabel} (${_formatInt((stats.longestFlight!.distanceMiles ?? 0).round())} mi)',
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(l10n.passportCopiedSnack)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dashboard = ref.watch(flightsControllerProvider);
    final stats = ref.watch(passportStatsProvider);
    final scopeLabel = dashboard.dateSliceLabel ?? l10n.dateSliceAllTime;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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

              // Header
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.menu_book_rounded,
                    color: FlightyColors.amber,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.passportTitle,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: FlightyColors.textPrimary,
                          ),
                        ),
                        Text(
                          scopeLabel.toUpperCase(),
                          style: FlightyTextStyles.monoCaption.copyWith(
                            color: FlightyColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!stats.isEmpty)
                    IconButton(
                      tooltip: l10n.passportCopySummary,
                      onPressed: () =>
                          _copySummary(context, stats, scopeLabel),
                      icon: const Icon(Icons.ios_share_rounded, size: 20),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              if (stats.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: FlightyColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: FlightyColors.border),
                  ),
                  child: Column(
                    children: <Widget>[
                      const Icon(
                        Icons.public_rounded,
                        size: 36,
                        color: FlightyColors.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.passportEmptyTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: FlightyColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.passportEmptyBody,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: FlightyColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // Embossed Flighty Passport Cover Summary Card
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                Color(0xFF132238),
                                Color(0xFF0E1726),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: FlightyColors.amber.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Text(
                                    l10n.passportEyebrow,
                                    style: FlightyTextStyles.monoCaption
                                        .copyWith(
                                      color: FlightyColors.amber,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${stats.earthCircumnavigations.toStringAsFixed(2)}× 🌍',
                                    style: FlightyTextStyles.monoPill.copyWith(
                                      color: FlightyColors.amber,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: <Widget>[
                                  Text(
                                    _formatInt(stats.totalMiles.round()),
                                    style: FlightyTextStyles.iataCode.copyWith(
                                      fontSize: 34,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      'MI  (${_formatInt(stats.totalKilometers.round())} KM)',
                                      style: FlightyTextStyles.monoCaption
                                          .copyWith(
                                        color: FlightyColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 12),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _KpiTile(
                                      label: l10n.passportFlights.toUpperCase(),
                                      value: '${stats.totalFlights}',
                                    ),
                                  ),
                                  Expanded(
                                    child: _KpiTile(
                                      label:
                                          l10n.passportAirports.toUpperCase(),
                                      value: '${stats.uniqueAirportCount}',
                                    ),
                                  ),
                                  Expanded(
                                    child: _KpiTile(
                                      label:
                                          l10n.passportCountries.toUpperCase(),
                                      value: '${stats.uniqueCountryCount}',
                                    ),
                                  ),
                                  Expanded(
                                    child: _KpiTile(
                                      label: l10n.passportFlightTime
                                          .toUpperCase(),
                                      value: _formatHours(stats.totalDuration),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              // Moon progress bar
                              Row(
                                children: <Widget>[
                                  Text(
                                    l10n.passportToMoon.toUpperCase(),
                                    style: FlightyTextStyles.monoCaption,
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${stats.moonProgressPercent.toStringAsFixed(1)}%',
                                    style: FlightyTextStyles.monoCaption
                                        .copyWith(color: FlightyColors.accent),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: (stats.moonProgressPercent / 100.0)
                                      .clamp(0.0, 1.0),
                                  minHeight: 5,
                                  backgroundColor: FlightyColors.border,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    FlightyColors.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Highlights grid
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            if (stats.longestFlight != null)
                              _HighlightChip(
                                title: l10n.passportLongestFlight,
                                value: stats.longestFlight!.routeLabel,
                                detail:
                                    '${_formatInt((stats.longestFlight!.distanceMiles ?? 0).round())} mi',
                                accent: FlightyColors.green,
                              ),
                            if (stats.shortestFlight != null &&
                                stats.shortestFlight!.id !=
                                    stats.longestFlight?.id)
                              _HighlightChip(
                                title: l10n.passportShortestFlight,
                                value: stats.shortestFlight!.routeLabel,
                                detail:
                                    '${_formatInt((stats.shortestFlight!.distanceMiles ?? 0).round())} mi',
                                accent: FlightyColors.accent,
                              ),
                            if (stats.topRoute != null)
                              _HighlightChip(
                                title: l10n.passportTopRoute,
                                value: stats.topRoute!.label,
                                detail: '${stats.topRoute!.flightCount}×',
                                accent: FlightyColors.amber,
                              ),
                            if (stats.topAirport != null)
                              _HighlightChip(
                                title: l10n.passportTopAirport,
                                value: stats.topAirport!.airport.iataCode,
                                detail:
                                    '${stats.topAirport!.visitCount}× · ${stats.topAirport!.airport.city}',
                                accent: FlightyColors.accent,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Yearly mileage breakdown
                        if (stats.yearlyStats.isNotEmpty) ...<Widget>[
                          Text(
                            l10n.passportYearlyMiles.toUpperCase(),
                            style: FlightyTextStyles.monoCaption,
                          ),
                          const SizedBox(height: 8),
                          _YearlyBarsCard(
                            yearlyStats: stats.yearlyStats,
                            formatInt: _formatInt,
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Airport Stamp Badges
                        Text(
                          '${l10n.passportAirportStamps.toUpperCase()} (${stats.uniqueAirportCount})',
                          style: FlightyTextStyles.monoCaption,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            for (final stat in stats.topAirports.take(24))
                              _AirportStampBadge(stat: stat),
                          ],
                        ),

                        // Airlines breakdown
                        if (stats.airlines.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 16),
                          Text(
                            l10n.passportAirlines.toUpperCase(),
                            style: FlightyTextStyles.monoCaption,
                          ),
                          const SizedBox(height: 8),
                          _BreakdownCard(
                            items: stats.airlines.take(8).toList(),
                            barColor: FlightyColors.green,
                          ),
                        ],

                        // Aircraft types breakdown
                        if (stats.aircraftTypes.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 16),
                          Text(
                            l10n.passportAircraftTypes.toUpperCase(),
                            style: FlightyTextStyles.monoCaption,
                          ),
                          const SizedBox(height: 8),
                          _BreakdownCard(
                            items: stats.aircraftTypes.take(8).toList(),
                            barColor: FlightyColors.accent,
                          ),
                        ],
                        const SizedBox(height: 8),
                      ],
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

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: FlightyTextStyles.monoCaption.copyWith(fontSize: 9.5),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: FlightyTextStyles.monoTelemetry.copyWith(fontSize: 15),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _HighlightChip extends StatelessWidget {
  const _HighlightChip({
    required this.title,
    required this.value,
    required this.detail,
    required this.accent,
  });

  final String title;
  final String value;
  final String detail;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: FlightyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FlightyColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title.toUpperCase(),
            style: FlightyTextStyles.monoCaption.copyWith(fontSize: 10),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                value,
                style: FlightyTextStyles.monoTelemetry.copyWith(
                  fontSize: 14,
                  color: accent,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                detail,
                style: const TextStyle(
                  fontSize: 11,
                  color: FlightyColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AirportStampBadge extends StatelessWidget {
  const _AirportStampBadge({required this.stat});

  final AirportVisitStat stat;

  @override
  Widget build(BuildContext context) {
    final country =
        stat.airport.countryCode == 'XX' ? '' : ' · ${stat.airport.countryCode}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: FlightyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: FlightyColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            stat.airport.iataCode,
            style: FlightyTextStyles.monoPill.copyWith(
              color: FlightyColors.textPrimary,
              fontSize: 12,
            ),
          ),
          Text(
            country,
            style: FlightyTextStyles.monoCaption.copyWith(fontSize: 10),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: FlightyColors.accentContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '×${stat.visitCount}',
              style: FlightyTextStyles.monoCaption.copyWith(
                color: FlightyColors.accent,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _YearlyBarsCard extends StatelessWidget {
  const _YearlyBarsCard({
    required this.yearlyStats,
    required this.formatInt,
  });

  final List<YearTravelStat> yearlyStats;
  final String Function(int) formatInt;

  @override
  Widget build(BuildContext context) {
    final maxMiles = yearlyStats.fold<double>(
      1.0,
      (m, s) => s.totalMiles > m ? s.totalMiles : m,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FlightyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FlightyColors.border),
      ),
      child: Column(
        children: <Widget>[
          for (final stat in yearlyStats) ...<Widget>[
            Row(
              children: <Widget>[
                SizedBox(
                  width: 44,
                  child: Text(
                    '${stat.year}',
                    style: FlightyTextStyles.monoPill.copyWith(
                      color: FlightyColors.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (stat.totalMiles / maxMiles).clamp(0.05, 1.0),
                      minHeight: 8,
                      backgroundColor: FlightyColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        FlightyColors.amber,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 96,
                  child: Text(
                    '${formatInt(stat.totalMiles.round())} mi · ${stat.flightCount}',
                    textAlign: TextAlign.right,
                    style: FlightyTextStyles.monoCaption.copyWith(
                      color: FlightyColors.textSecondary,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
            if (stat != yearlyStats.last) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.items,
    required this.barColor,
  });

  final List<CategoryBreakdownStat> items;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FlightyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FlightyColors.border),
      ),
      child: Column(
        children: <Widget>[
          for (final item in items) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    item.label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: FlightyColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${item.count} (${(item.share * 100).round()}%)',
                  style: FlightyTextStyles.monoCaption.copyWith(
                    color: FlightyColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: item.share.clamp(0.04, 1.0),
                minHeight: 5,
                backgroundColor: FlightyColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
            if (item != items.last) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
