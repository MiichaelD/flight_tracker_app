import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../../core/utils/clipboard_helper.dart';
import '../../core/utils/country_flag.dart';
import '../flights/state/flights_controller.dart';
import 'passport_stats_engine.dart';

final passportStatsEngineProvider = Provider<PassportStatsEngine>((ref) {
  return const PassportStatsEngine();
});

/// Reactive [PassportStats] computed from the currently date-sliced flights
/// (so tapping airport stamps or route cards keeps all stamps in the active
/// timeframe visible for multi-select stacking!).
final passportStatsProvider = Provider<PassportStats>((ref) {
  final dashboard = ref.watch(flightsControllerProvider);
  final engine = ref.watch(passportStatsEngineProvider);
  return engine.compute(dashboard.dateFilteredFlights);
});

/// Flighty-inspired Passport & Travel Stats Logbook bottom sheet (M12)
/// with stackable multi-airport, route, and timeframe filtering.
///
/// Set [isEmbedded] to `true` when rendering inline inside the M18 bottom-nav
/// Passport tab.
class PassportSheet extends ConsumerWidget {
  const PassportSheet({
    super.key,
    this.isEmbedded = false,
    this.scrollController,
    this.bottomPadding = 20.0,
    this.onViewMatchingFlights,
    this.onOpenYearInReview,
  });

  final bool isEmbedded;
  final ScrollController? scrollController;
  final double bottomPadding;
  final VoidCallback? onViewMatchingFlights;
  final VoidCallback? onOpenYearInReview;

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

  String _buildSummaryText(
    BuildContext context,
    PassportStats stats,
    String scopeLabel,
  ) {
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
    return lines.join('\n');
  }

  Future<void> _openShareSummaryDialog(
    BuildContext context,
    PassportStats stats,
    String scopeLabel,
  ) async {
    final l10n = context.l10n;
    final summary = _buildSummaryText(context, stats, scopeLabel);

    final copied = await ClipboardHelper.copyText(summary);

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        var didCopy = copied;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDialogState) {
            return AlertDialog(
              backgroundColor: FlightyColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: FlightyColors.border),
              ),
              title: Row(
                children: <Widget>[
                  Icon(
                    Icons.ios_share_rounded,
                    size: 20,
                    color: FlightyColors.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.passportCopySummary,
                      style: const TextStyle(fontSize: 17),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: FlightyColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: FlightyColors.border),
                    ),
                    child: SelectableText(
                      summary,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.45,
                        color: FlightyColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Icon(
                        didCopy
                            ? Icons.check_circle_rounded
                            : Icons.info_outline_rounded,
                        size: 15,
                        color: didCopy
                            ? FlightyColors.green
                            : FlightyColors.amber,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          didCopy
                              ? l10n.passportCopiedSnack
                              : l10n.passportManualCopyHint,
                          style: TextStyle(
                            fontSize: 12,
                            color: didCopy
                                ? FlightyColors.green
                                : FlightyColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton.icon(
                  onPressed: () async {
                    final ok = await ClipboardHelper.copyText(summary);
                    setDialogState(() => didCopy = ok);
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text(l10n.actionCopy),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.actionDone),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dashboard = ref.watch(flightsControllerProvider);
    final controller = ref.read(flightsControllerProvider.notifier);
    final stats = ref.watch(passportStatsProvider);
    final scopeLabel = dashboard.effectiveTimeLabel ?? l10n.dateSliceAllTime;

    final longestRouteKey = stats.longestFlight == null
        ? null
        : FlightsDashboardState.canonicalRouteKey(
            stats.longestFlight!.origin.iataCode,
            stats.longestFlight!.destination.iataCode,
          );
    final shortestRouteKey = stats.shortestFlight == null
        ? null
        : FlightsDashboardState.canonicalRouteKey(
            stats.shortestFlight!.origin.iataCode,
            stats.shortestFlight!.destination.iataCode,
          );
    final topRouteKey = stats.topRoute == null
        ? null
        : FlightsDashboardState.canonicalRouteKey(
            stats.topRoute!.iataA,
            stats.topRoute!.iataB,
          );

    final matchingCount = dashboard.scopedFlights.length;

    final body = Padding(
      padding: EdgeInsets.fromLTRB(
        isEmbedded ? 16 : 20,
        isEmbedded ? 12 : 14,
        isEmbedded ? 16 : 20,
        isEmbedded ? bottomPadding : 20,
      ),
      child: Column(
        mainAxisSize: isEmbedded ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!isEmbedded) ...<Widget>[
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
          ],

          // Header
          Row(
            children: <Widget>[
              Icon(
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
                      style: TextStyle(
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
              if (!stats.isEmpty && onOpenYearInReview != null)
                IconButton(
                  tooltip: l10n.yearInReviewBannerAction,
                  onPressed: onOpenYearInReview,
                  icon: Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: FlightyColors.amber,
                  ),
                ),
              if (!stats.isEmpty)
                IconButton(
                  tooltip: l10n.passportCopySummary,
                  onPressed: () =>
                      _openShareSummaryDialog(context, stats, scopeLabel),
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
                  Icon(
                    Icons.public_rounded,
                    size: 36,
                    color: FlightyColors.textMuted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.passportEmptyTitle,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: FlightyColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.passportEmptyBody,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: FlightyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else ...<Widget>[
            Flexible(
              fit: isEmbedded ? FlexFit.tight : FlexFit.loose,
              child: SingleChildScrollView(
                controller: scrollController,
                physics: const BouncingScrollPhysics(
                  decelerationRate: ScrollDecelerationRate.normal,
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // Embossed Flighty Passport Cover Summary Card
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: FlightyColors.isDark
                                  ? const <Color>[
                                      Color(0xFF132238),
                                      Color(0xFF0E1726),
                                    ]
                                  : const <Color>[
                                      Color(0xFFEEF5FD),
                                      Color(0xFFE2ECF8),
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
                                  Expanded(
                                    child: Text(
                                      l10n.passportEyebrow,
                                      style: FlightyTextStyles.monoCaption
                                          .copyWith(
                                        color: FlightyColors.amber,
                                        letterSpacing: 1.2,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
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
                                  Flexible(
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Text(
                                        'MI (${_formatInt(stats.totalKilometers.round())} KM)',
                                        style: FlightyTextStyles.monoCaption
                                            .copyWith(
                                          color: FlightyColors.textSecondary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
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
                                      AlwaysStoppedAnimation<Color>(
                                    FlightyColors.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Tap-to-filter guidance
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.filter_alt_outlined,
                              size: 13,
                              color: FlightyColors.accent,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                l10n.passportTapToFilterHint,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: FlightyColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Tappable Highlights grid (stackable route & hub filters!)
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
                                isSelected: longestRouteKey != null &&
                                    dashboard.selectedRoutes
                                        .contains(longestRouteKey),
                                onTap: () => controller.toggleRouteFilter(
                                  stats.longestFlight!.origin.iataCode,
                                  stats.longestFlight!.destination.iataCode,
                                  focusFlightId: stats.longestFlight!.id,
                                ),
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
                                isSelected: shortestRouteKey != null &&
                                    dashboard.selectedRoutes
                                        .contains(shortestRouteKey),
                                onTap: () => controller.toggleRouteFilter(
                                  stats.shortestFlight!.origin.iataCode,
                                  stats.shortestFlight!.destination.iataCode,
                                  focusFlightId: stats.shortestFlight!.id,
                                ),
                              ),
                            if (stats.topRoute != null)
                              _HighlightChip(
                                title: l10n.passportTopRoute,
                                value: stats.topRoute!.label,
                                detail: '${stats.topRoute!.flightCount}×',
                                accent: FlightyColors.amber,
                                isSelected: topRouteKey != null &&
                                    dashboard.selectedRoutes
                                        .contains(topRouteKey),
                                onTap: () => controller.toggleRouteFilter(
                                  stats.topRoute!.iataA,
                                  stats.topRoute!.iataB,
                                ),
                              ),
                            if (stats.topAirport != null)
                              _HighlightChip(
                                title: l10n.passportTopAirport,
                                value: stats.topAirport!.airport.iataCode,
                                detail:
                                    '${stats.topAirport!.visitCount}× · ${stats.topAirport!.airport.city}',
                                accent: FlightyColors.accent,
                                isSelected: dashboard.selectedAirports.contains(
                                  stats.topAirport!.airport.iataCode
                                      .toUpperCase(),
                                ),
                                onTap: () => controller.toggleAirportFilter(
                                  stats.topAirport!.airport.iataCode,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Yearly mileage breakdown (tapping a year stacks timeframe!)
                        if (stats.yearlyStats.isNotEmpty) ...<Widget>[
                          Text(
                            l10n.passportYearlyMiles.toUpperCase(),
                            style: FlightyTextStyles.monoCaption,
                          ),
                          const SizedBox(height: 8),
                          _YearlyBarsCard(
                            yearlyStats: stats.yearlyStats,
                            activeDateSliceLabel: dashboard.dateSliceLabel,
                            selectedYears: dashboard.selectedYears,
                            formatInt: _formatInt,
                            onTapYear: (int year) {
                              if (dashboard.dateSliceLabel == '$year' &&
                                  !dashboard.selectedYears.contains(year)) {
                                controller.clearCustomDateRangeOnly();
                              } else {
                                controller.toggleYearFilter(year);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Tappable Multi-Select Airport Stamp Badges
                        Row(
                          children: <Widget>[
                            Text(
                              '${l10n.passportAirportStamps.toUpperCase()} (${stats.uniqueAirportCount})',
                              style: FlightyTextStyles.monoCaption,
                            ),
                            const Spacer(),
                            if (dashboard.selectedAirports.isNotEmpty)
                              Text(
                                l10n.passportSelectedCount(
                                  dashboard.selectedAirports.length,
                                ),
                                style: FlightyTextStyles.monoCaption.copyWith(
                                  color: FlightyColors.accent,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            for (final stat in stats.topAirports.take(36))
                              _AirportStampBadge(
                                stat: stat,
                                isSelected: dashboard.selectedAirports.contains(
                                  stat.airport.iataCode.toUpperCase(),
                                ),
                                onTap: () => controller.toggleAirportFilter(
                                  stat.airport.iataCode,
                                ),
                              ),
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
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                // Sticky stacked filter bar when airport/route filters are active
                if (dashboard.hasSpatialFilter) ...<Widget>[
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      OutlinedButton(
                        onPressed: controller.clearSpatialFilters,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: FlightyColors.amber,
                          side: BorderSide(
                            color: FlightyColors.amber.withValues(alpha: 0.5),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        child: Text(l10n.actionClear),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            if (onViewMatchingFlights != null) {
                              onViewMatchingFlights!();
                            } else {
                              Navigator.of(context).pop();
                            }
                          },
                          icon: const Icon(Icons.filter_list_rounded, size: 18),
                          label: Text(
                            l10n.passportViewMatchingFlights(matchingCount),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: FlightyColors.accent,
                            foregroundColor: FlightyColors.canvas,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            textStyle:
                                const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        );

    if (isEmbedded) {
      return body;
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        child: body,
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
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String value;
  final String detail;
  final Color accent;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? accent.withValues(alpha: 0.16)
          : FlightyColors.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? accent : FlightyColors.border,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title.toUpperCase(),
                    style: FlightyTextStyles.monoCaption.copyWith(
                      fontSize: 10,
                      color: isSelected ? accent : FlightyColors.textMuted,
                    ),
                  ),
                  if (isSelected) ...<Widget>[
                    const SizedBox(width: 5),
                    Icon(Icons.check_circle_rounded, size: 12, color: accent),
                  ],
                ],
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
                    style: TextStyle(
                      fontSize: 11,
                      color: FlightyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AirportStampBadge extends StatelessWidget {
  const _AirportStampBadge({
    required this.stat,
    required this.isSelected,
    required this.onTap,
  });

  final AirportVisitStat stat;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final flag = countryFlagEmoji(stat.airport.countryCode);
    final country =
        stat.airport.countryCode == 'XX' ? '' : ' · ${stat.airport.countryCode}';
    return Material(
      color: isSelected
          ? FlightyColors.accentContainer
          : FlightyColors.surfaceElevated,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? FlightyColors.accent : FlightyColors.border,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (isSelected) ...<Widget>[
                Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: FlightyColors.accent,
                ),
                const SizedBox(width: 4),
              ],
              if (flag.isNotEmpty) ...<Widget>[
                Text(flag, style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 4),
              ],
              Text(
                stat.airport.iataCode,
                style: FlightyTextStyles.monoPill.copyWith(
                  color: isSelected
                      ? FlightyColors.accent
                      : FlightyColors.textPrimary,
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
                  color: isSelected
                      ? FlightyColors.accent.withValues(alpha: 0.25)
                      : FlightyColors.accentContainer,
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
        ),
      ),
    );
  }
}

class _YearlyBarsCard extends StatelessWidget {
  const _YearlyBarsCard({
    required this.yearlyStats,
    required this.activeDateSliceLabel,
    required this.selectedYears,
    required this.formatInt,
    required this.onTapYear,
  });

  final List<YearTravelStat> yearlyStats;
  final String? activeDateSliceLabel;
  final Set<int> selectedYears;
  final String Function(int) formatInt;
  final ValueChanged<int> onTapYear;

  @override
  Widget build(BuildContext context) {
    final maxMiles = yearlyStats.fold<double>(
      1.0,
      (m, s) => s.totalMiles > m ? s.totalMiles : m,
    );

    return Material(
      color: FlightyColors.surfaceElevated,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: FlightyColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: <Widget>[
            for (final stat in yearlyStats) ...<Widget>[
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onTapYear(stat.year),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 44,
                        child: Text(
                          '${stat.year}',
                          style: FlightyTextStyles.monoPill.copyWith(
                            color: (selectedYears.contains(stat.year) ||
                                    activeDateSliceLabel == '${stat.year}')
                                ? FlightyColors.accent
                                : FlightyColors.textPrimary,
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
                            valueColor: AlwaysStoppedAnimation<Color>(
                              (selectedYears.contains(stat.year) ||
                                      activeDateSliceLabel == '${stat.year}')
                                  ? FlightyColors.accent
                                  : FlightyColors.amber,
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
                ),
              ),
              if (stat != yearlyStats.last) const SizedBox(height: 2),
            ],
          ],
        ),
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
                    style: TextStyle(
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
