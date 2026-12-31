import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../../core/data/airport_directory.dart';
import '../../core/utils/country_flag.dart';
import '../../domain/models/models.dart';
import '../airports/airport_status_controller.dart';
import '../airports/airports_status_sheet.dart';
import '../flights/state/flights_controller.dart';

/// Instant Quick Search & Jump modal sheet (M18):
/// - Searches flights (route, designator, airline, city, year, aircraft, AND notes)
/// - Searches airports (visited + global IATA directory)
/// - Quick-jump actions for Add Flight, Scan Boarding Pass, Import Notes,
///   Year in Review, and Live Airport Status.
class QuickSearchSheet extends ConsumerStatefulWidget {
  const QuickSearchSheet({
    super.key,
    required this.onSelectFlight,
    required this.onSelectAirport,
    required this.onAddFlight,
    required this.onScanBoardingPass,
    required this.onImportNotes,
    required this.onOpenYearInReview,
    required this.onOpenAirportsStatus,
  });

  final ValueChanged<Flight> onSelectFlight;
  final ValueChanged<String> onSelectAirport;
  final VoidCallback onAddFlight;
  final VoidCallback onScanBoardingPass;
  final VoidCallback onImportNotes;
  final VoidCallback onOpenYearInReview;
  final VoidCallback onOpenAirportsStatus;

  @override
  ConsumerState<QuickSearchSheet> createState() => _QuickSearchSheetState();
}

class _QuickSearchSheetState extends ConsumerState<QuickSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _matchesFlight(Flight flight, String q) {
    final route = '${flight.origin.iataCode}-${flight.destination.iataCode}'
        .toLowerCase();
    final routeSpaced =
        '${flight.origin.iataCode} ${flight.destination.iataCode}'.toLowerCase();
    final notes = (flight.passenger?.notes ?? '').toLowerCase();
    final disruption = (flight.status.disruptionDetails ?? '').toLowerCase();
    final year = '${flight.schedule.scheduledDeparture.toUtc().year}';
    return route.contains(q) ||
        routeSpaced.contains(q) ||
        flight.designator.toLowerCase().contains(q) ||
        (flight.airlineName?.toLowerCase().contains(q) ?? false) ||
        flight.origin.city.toLowerCase().contains(q) ||
        flight.destination.city.toLowerCase().contains(q) ||
        flight.origin.name.toLowerCase().contains(q) ||
        flight.destination.name.toLowerCase().contains(q) ||
        (flight.aircraft?.model.toLowerCase().contains(q) ?? false) ||
        year.contains(q) ||
        notes.contains(q) ||
        disruption.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dashboard = ref.watch(flightsControllerProvider);
    final airportStatus = ref.watch(airportStatusControllerProvider);
    final q = _query.trim().toLowerCase();

    final allFlights = dashboard.flights
        .where((f) => !f.isDeleted)
        .toList(growable: false);

    final matchingFlights = q.isEmpty
        ? allFlights.take(5).toList(growable: false)
        : allFlights
            .where((f) => _matchesFlight(f, q))
            .take(12)
            .toList(growable: false);

    // Build airport candidates (visited + full directory)
    final visitedCodes = <String>{};
    final airportPool = <String, Airport>{...AirportDirectory.byIata};
    for (final f in allFlights) {
      visitedCodes.add(f.origin.iataCode.toUpperCase());
      visitedCodes.add(f.destination.iataCode.toUpperCase());
      if (f.origin.countryCode != 'XX') {
        airportPool.putIfAbsent(f.origin.iataCode.toUpperCase(), () => f.origin);
      }
      if (f.destination.countryCode != 'XX') {
        airportPool.putIfAbsent(
          f.destination.iataCode.toUpperCase(),
          () => f.destination,
        );
      }
    }

    final matchingAirports = q.isEmpty
        ? const <Airport>[]
        : (airportPool.values.where((Airport a) {
            return a.iataCode.toLowerCase().contains(q) ||
                a.city.toLowerCase().contains(q) ||
                a.name.toLowerCase().contains(q) ||
                a.countryCode.toLowerCase().contains(q) ||
                (a.icaoCode?.toLowerCase().contains(q) ?? false);
          }).toList()
            ..sort((a, b) {
              final exactA = a.iataCode.toLowerCase() == q ? 1 : 0;
              final exactB = b.iataCode.toLowerCase() == q ? 1 : 0;
              if (exactA != exactB) return exactB.compareTo(exactA);
              final visA = visitedCodes.contains(a.iataCode.toUpperCase()) ? 1 : 0;
              final visB = visitedCodes.contains(b.iataCode.toUpperCase()) ? 1 : 0;
              if (visA != visB) return visB.compareTo(visA);
              return a.iataCode.compareTo(b.iataCode);
            }))
            .take(8)
            .toList(growable: false);

    final quickActions = <_QuickJumpAction>[
      _QuickJumpAction(
        key: const ValueKey<String>('quick_jump_add_flight'),
        icon: Icons.add_circle_outline_rounded,
        label: l10n.quickJumpAddFlight,
        color: FlightyColors.accent,
        onTap: () {
          Navigator.of(context).pop();
          widget.onAddFlight();
        },
      ),
      _QuickJumpAction(
        key: const ValueKey<String>('quick_jump_scan_pass'),
        icon: Icons.qr_code_scanner_rounded,
        label: l10n.quickJumpScanPass,
        color: FlightyColors.green,
        onTap: () {
          Navigator.of(context).pop();
          widget.onScanBoardingPass();
        },
      ),
      _QuickJumpAction(
        key: const ValueKey<String>('quick_jump_import'),
        icon: Icons.upload_file_rounded,
        label: l10n.quickJumpImportNotes,
        color: FlightyColors.accent,
        onTap: () {
          Navigator.of(context).pop();
          widget.onImportNotes();
        },
      ),
      if (dashboard.hasFlights)
        _QuickJumpAction(
          key: const ValueKey<String>('quick_jump_year_in_review'),
          icon: Icons.auto_awesome_rounded,
          label: l10n.quickJumpYearInReview,
          color: FlightyColors.amber,
          onTap: () {
            Navigator.of(context).pop();
            widget.onOpenYearInReview();
          },
        ),
      _QuickJumpAction(
        key: const ValueKey<String>('quick_jump_airports'),
        icon: Icons.cell_tower_rounded,
        label: l10n.quickJumpAirportStatus,
        color: FlightyColors.green,
        onTap: () {
          Navigator.of(context).pop();
          widget.onOpenAirportsStatus();
        },
      ),
    ];

    final filteredActions = q.isEmpty
        ? quickActions
        : quickActions
            .where((a) => a.label.toLowerCase().contains(q))
            .toList(growable: false);

    final hasNoResults = q.isNotEmpty &&
        matchingFlights.isEmpty &&
        matchingAirports.isEmpty &&
        filteredActions.isEmpty;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(context).viewInsets.bottom + 18,
          ),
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
                    Icons.search_rounded,
                    color: FlightyColors.accent,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.quickSearchTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: FlightyColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.actionDone,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey<String>('quick_search_input'),
                controller: _controller,
                autofocus: true,
                onChanged: (String v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: l10n.quickSearchHint,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: FlightyColors.textMuted,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (filteredActions.isNotEmpty) ...<Widget>[
                        Text(
                          l10n.quickSearchJumpHeader,
                          style: FlightyTextStyles.monoCaption,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final action in filteredActions)
                              Material(
                                key: action.key,
                                color: FlightyColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(12),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: action.onTap,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: FlightyColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Icon(
                                          action.icon,
                                          size: 16,
                                          color: action.color,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          action.label,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: FlightyColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (matchingFlights.isNotEmpty) ...<Widget>[
                        Text(
                          '${l10n.quickSearchFlightsHeader} (${matchingFlights.length})',
                          style: FlightyTextStyles.monoCaption,
                        ),
                        const SizedBox(height: 8),
                        for (final flight in matchingFlights) ...<Widget>[
                          _QuickSearchFlightRow(
                            flight: flight,
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onSelectFlight(flight);
                            },
                          ),
                          const SizedBox(height: 6),
                        ],
                        const SizedBox(height: 10),
                      ],
                      if (matchingAirports.isNotEmpty) ...<Widget>[
                        Text(
                          '${l10n.quickSearchAirportsHeader} (${matchingAirports.length})',
                          style: FlightyTextStyles.monoCaption,
                        ),
                        const SizedBox(height: 8),
                        for (final airport in matchingAirports) ...<Widget>[
                          _QuickSearchAirportRow(
                            airport: airport,
                            isFavorite: airportStatus.favoriteAirports
                                .contains(airport.iataCode.toUpperCase()),
                            statusColor: airportStatus.statusByIata
                                        .containsKey(
                                      airport.iataCode.toUpperCase(),
                                    )
                                ? airportStatusColor(
                                    airportStatus
                                        .statusByIata[
                                            airport.iataCode.toUpperCase()]
                                        ?.level,
                                  )
                                : null,
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onSelectAirport(airport.iataCode);
                            },
                          ),
                          const SizedBox(height: 6),
                        ],
                      ],
                      if (hasNoResults)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: FlightyColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: FlightyColors.border),
                          ),
                          child: Text(
                            l10n.quickSearchNoResults,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: FlightyColors.textSecondary,
                            ),
                          ),
                        ),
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

class _QuickJumpAction {
  const _QuickJumpAction({
    this.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final Key? key;
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
}

class _QuickSearchFlightRow extends StatelessWidget {
  const _QuickSearchFlightRow({
    required this.flight,
    required this.onTap,
  });

  final Flight flight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MMM d, yyyy').format(
      flight.schedule.scheduledDeparture.toUtc(),
    );
    final note = flight.passenger?.notes ?? flight.status.disruptionDetails;

    return Material(
      color: FlightyColors.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: FlightyColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    flight.routeLabel,
                    style: FlightyTextStyles.iataCodeCompact.copyWith(
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    flight.designator,
                    style: FlightyTextStyles.monoCaption.copyWith(
                      color: FlightyColors.accent,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    dateStr,
                    style: FlightyTextStyles.monoCaption,
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${flight.origin.city} → ${flight.destination.city}',
                style: TextStyle(
                  fontSize: 12,
                  color: FlightyColors.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              if (note != null && note.isNotEmpty) ...<Widget>[
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 11,
                      color: FlightyColors.amber,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        note,
                        style: TextStyle(
                          fontSize: 11,
                          color: FlightyColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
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

class _QuickSearchAirportRow extends StatelessWidget {
  const _QuickSearchAirportRow({
    required this.airport,
    required this.isFavorite,
    required this.statusColor,
    required this.onTap,
  });

  final Airport airport;
  final bool isFavorite;
  final Color? statusColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final flag = countryFlagEmoji(airport.countryCode);
    return Material(
      color: FlightyColors.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: FlightyColors.borderSubtle),
          ),
          child: Row(
            children: <Widget>[
              if (flag.isNotEmpty) ...<Widget>[
                Text(flag, style: const TextStyle(fontSize: 15)),
                const SizedBox(width: 8),
              ],
              Text(
                airport.iataCode.toUpperCase(),
                style: FlightyTextStyles.iataCodeCompact.copyWith(fontSize: 15),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      airport.city,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: FlightyColors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      airport.name,
                      style: TextStyle(
                        fontSize: 11,
                        color: FlightyColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (statusColor != null) ...<Widget>[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              if (isFavorite)
                Icon(Icons.star_rounded, size: 16, color: FlightyColors.amber),
            ],
          ),
        ),
      ),
    );
  }
}
