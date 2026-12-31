import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../../core/data/airport_directory.dart';
import '../../core/utils/country_flag.dart';
import '../../data/remote/airport_status_service.dart';
import '../../domain/models/airport.dart';
import '../flights/state/flights_controller.dart';
import 'airport_status_controller.dart';

/// Color helper for M16 live Green / Amber / Red airport operational status.
Color airportStatusColor(AirportStatusLevel? level) {
  switch (level) {
    case AirportStatusLevel.normal:
      return FlightyColors.green;
    case AirportStatusLevel.delays:
      return FlightyColors.amber;
    case AirportStatusLevel.disrupted:
      return FlightyColors.red;
    case null:
      return FlightyColors.textMuted;
  }
}

/// Modal bottom sheet wrapper around [AirportsStatusView] (used by Control Tower
/// quick modal actions or standalone callers).
class AirportsStatusSheet extends StatelessWidget {
  const AirportsStatusSheet({
    super.key,
    this.onFilterAirport,
  });

  final ValueChanged<String>? onFilterAirport;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              const SizedBox(height: 12),
              Flexible(
                child: AirportsStatusView(
                  onFilterAirport: (String iata) {
                    onFilterAirport?.call(iata);
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full M16 Control Tower / Airports Status view with:
/// - Persisted Favorite Airports (`★` / `☆`)
/// - Region filter chips (All, Favorites, North America, Latin America, Europe, Asia-Pacific)
/// - Live FAA NAS Ground Delay/Stop feed + keyless Open-Meteo delay risk fallback
/// - Map Status Dots toggle and Refresh action.
class AirportsStatusView extends ConsumerStatefulWidget {
  const AirportsStatusView({
    super.key,
    this.scrollController,
    this.bottomPadding = 20.0,
    this.onFilterAirport,
    this.autoRefreshOnInit = true,
  });

  final ScrollController? scrollController;
  final double bottomPadding;
  final ValueChanged<String>? onFilterAirport;
  final bool autoRefreshOnInit;

  @override
  ConsumerState<AirportsStatusView> createState() => _AirportsStatusViewState();
}

class _AirportsStatusViewState extends ConsumerState<AirportsStatusView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  AirportRegion _selectedRegion = AirportRegion.all;

  @override
  void initState() {
    super.initState();
    if (widget.autoRefreshOnInit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final current = ref.read(airportStatusControllerProvider);
        if (current.statusByIata.isEmpty && !current.isLoading) {
          ref.read(airportStatusControllerProvider.notifier).refreshStatuses();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _regionLabel(BuildContext context, AirportRegion region) {
    final l10n = context.l10n;
    switch (region) {
      case AirportRegion.all:
        return l10n.airportsRegionAll;
      case AirportRegion.favorites:
        return '★ ${l10n.airportsRegionFavorites}';
      case AirportRegion.northAmerica:
        return l10n.airportsRegionNorthAmerica;
      case AirportRegion.latinAmerica:
        return l10n.airportsRegionLatinAmerica;
      case AirportRegion.europe:
        return l10n.airportsRegionEurope;
      case AirportRegion.asiaPacific:
        return l10n.airportsRegionAsiaPacific;
    }
  }

  List<Airport> _buildAirportCatalog(
    FlightsDashboardState dashboard,
    AirportStatusState statusState,
  ) {
    final byCode = <String, Airport>{...AirportDirectory.byIata};
    for (final f in dashboard.flights) {
      if (f.isDeleted) continue;
      if (f.origin.countryCode != 'XX') {
        byCode.putIfAbsent(f.origin.iataCode.toUpperCase(), () => f.origin);
      }
      if (f.destination.countryCode != 'XX') {
        byCode.putIfAbsent(
          f.destination.iataCode.toUpperCase(),
          () => f.destination,
        );
      }
    }

    final q = _query.trim().toLowerCase();
    final filtered = byCode.values.where((Airport airport) {
      final code = airport.iataCode.toUpperCase();
      if (_selectedRegion == AirportRegion.favorites) {
        if (!statusState.favoriteAirports.contains(code)) return false;
      } else if (_selectedRegion != AirportRegion.all) {
        if (AirportRegion.classify(airport) != _selectedRegion) return false;
      }

      if (q.isEmpty) return true;
      return code.toLowerCase().contains(q) ||
          airport.city.toLowerCase().contains(q) ||
          airport.name.toLowerCase().contains(q) ||
          airport.countryCode.toLowerCase().contains(q) ||
          (airport.icaoCode?.toLowerCase().contains(q) ?? false);
    }).toList();

    final visitedCodes = <String>{};
    for (final f in dashboard.flights) {
      if (f.isDeleted) continue;
      visitedCodes.add(f.origin.iataCode.toUpperCase());
      visitedCodes.add(f.destination.iataCode.toUpperCase());
    }

    filtered.sort((Airport a, Airport b) {
      final codeA = a.iataCode.toUpperCase();
      final codeB = b.iataCode.toUpperCase();

      // 1. Favorites first
      final favA = statusState.favoriteAirports.contains(codeA) ? 1 : 0;
      final favB = statusState.favoriteAirports.contains(codeB) ? 1 : 0;
      if (favA != favB) return favB.compareTo(favA);

      // 2. Active status severity (Red -> Amber -> Green -> Unknown)
      final rankA = statusState.statusByIata[codeA]?.level.severityRank ?? 0;
      final rankB = statusState.statusByIata[codeB]?.level.severityRank ?? 0;
      if (rankA != rankB) return rankB.compareTo(rankA);

      // 3. Visited airports next
      final visA = visitedCodes.contains(codeA) ? 1 : 0;
      final visB = visitedCodes.contains(codeB) ? 1 : 0;
      if (visA != visB) return visB.compareTo(visA);

      return codeA.compareTo(codeB);
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dashboard = ref.watch(flightsControllerProvider);
    final statusState = ref.watch(airportStatusControllerProvider);
    final statusController = ref.read(airportStatusControllerProvider.notifier);

    final airports = _buildAirportCatalog(dashboard, statusState);
    final visitedCodes = <String>{};
    for (final f in dashboard.flights) {
      if (f.isDeleted) continue;
      visitedCodes.add(f.origin.iataCode.toUpperCase());
      visitedCodes.add(f.destination.iataCode.toUpperCase());
    }

    return CustomScrollView(
      controller: widget.scrollController,
      physics: const BouncingScrollPhysics(
        decelerationRate: ScrollDecelerationRate.normal,
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Header Row
                Row(
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: FlightyColors.accentContainer,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: FlightyColors.accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Icon(
                        Icons.cell_tower_rounded,
                        size: 20,
                        color: FlightyColors.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.airportsSheetTitle,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: FlightyColors.textPrimary,
                            ),
                          ),
                          Text(
                            l10n.airportsSheetSubtitle,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: FlightyColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('airports_refresh_button'),
                      tooltip: l10n.airportStatusRefresh,
                      onPressed: statusState.isLoading
                          ? null
                          : () => statusController.refreshStatuses(
                                forceRefresh: true,
                              ),
                      icon: statusState.isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Live status counts + Map Dots toggle
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    _StatusSummaryBadge(
                      color: FlightyColors.green,
                      label:
                          '${statusState.normalCount} ${l10n.airportStatusNormal}',
                    ),
                    _StatusSummaryBadge(
                      color: FlightyColors.amber,
                      label:
                          '${statusState.delaysCount} ${l10n.airportStatusDelays}',
                    ),
                    _StatusSummaryBadge(
                      color: FlightyColors.red,
                      label: '${statusState.disruptedCount}',
                    ),
                    Material(
                      color: statusState.showStatusDotsOnMap
                          ? FlightyColors.accentContainer
                          : FlightyColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(999),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const ValueKey<String>('airports_map_dots_toggle'),
                        onTap: statusController.toggleShowStatusDotsOnMap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: statusState.showStatusDotsOnMap
                                  ? FlightyColors.accent
                                  : FlightyColors.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                statusState.showStatusDotsOnMap
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                                size: 13,
                                color: statusState.showStatusDotsOnMap
                                    ? FlightyColors.accent
                                    : FlightyColors.textMuted,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                l10n.airportStatusMapDots,
                                style: FlightyTextStyles.monoPill.copyWith(
                                  fontSize: 10.5,
                                  color: statusState.showStatusDotsOnMap
                                      ? FlightyColors.accent
                                      : FlightyColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Search input
                TextField(
                  key: const ValueKey<String>('airports_status_search'),
                  controller: _searchController,
                  onChanged: (String v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: l10n.airportsSearchHint,
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: FlightyColors.textMuted,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Region filter chips
                SizedBox(
                  height: 34,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (final region in AirportRegion.values) ...<Widget>[
                          _RegionChip(
                            key: ValueKey<String>('airport_region_${region.name}'),
                            label: _regionLabel(context, region),
                            selected: _selectedRegion == region,
                            accent: region == AirportRegion.favorites
                                ? FlightyColors.amber
                                : FlightyColors.accent,
                            onTap: () => setState(() => _selectedRegion = region),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        if (airports.isEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, widget.bottomPadding),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: FlightyColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: FlightyColors.border),
                ),
                child: Text(
                  _selectedRegion == AirportRegion.favorites
                      ? l10n.airportStatusEmptyFavorites
                      : l10n.airportFilterNoMatches,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: FlightyColors.textSecondary,
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, widget.bottomPadding),
            sliver: SliverList.builder(
              itemCount: airports.length,
              itemBuilder: (BuildContext context, int index) {
                final airport = airports[index];
                final code = airport.iataCode.toUpperCase();
                final status = statusState.statusByIata[code];
                final isFavorite = statusState.favoriteAirports.contains(code);
                final isVisited = visitedCodes.contains(code);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _AirportStatusTile(
                    airport: airport,
                    status: status,
                    isFavorite: isFavorite,
                    isVisited: isVisited,
                    onToggleFavorite: () async {
                      final added = await statusController.toggleFavorite(code);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            content: Text(
                              added
                                  ? l10n.airportStatusFavoriteAdded(code)
                                  : l10n.airportStatusFavoriteRemoved(code),
                            ),
                          ),
                        );
                      if (added && !statusState.statusByIata.containsKey(code)) {
                        statusController.refreshStatuses(
                          extraAirports: <Airport>[airport],
                        );
                      }
                    },
                    onTap: () {
                      if (isVisited && widget.onFilterAirport != null) {
                        widget.onFilterAirport!(code);
                      } else {
                        statusController.refreshStatuses(
                          extraAirports: <Airport>[airport],
                          forceRefresh: true,
                        );
                      }
                    },
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _StatusSummaryBadge extends StatelessWidget {
  const _StatusSummaryBadge({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: FlightyTextStyles.monoPill.copyWith(
              fontSize: 10.5,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _RegionChip extends StatelessWidget {
  const _RegionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? accent.withValues(alpha: 0.18)
          : FlightyColors.surfaceElevated,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? accent : FlightyColors.border,
              width: selected ? 1.3 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: FlightyTextStyles.monoPill.copyWith(
              fontSize: 11,
              color: selected ? accent : FlightyColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _AirportStatusTile extends StatelessWidget {
  const _AirportStatusTile({
    required this.airport,
    required this.status,
    required this.isFavorite,
    required this.isVisited,
    required this.onToggleFavorite,
    required this.onTap,
  });

  final Airport airport;
  final AirportStatusInfo? status;
  final bool isFavorite;
  final bool isVisited;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final code = airport.iataCode.toUpperCase();
    final flag = countryFlagEmoji(airport.countryCode);
    final dotColor = airportStatusColor(status?.level);

    final sourceLabel = status == null
        ? null
        : (status!.source == AirportStatusSource.faaNas
            ? l10n.airportStatusSourceFaa
            : l10n.airportStatusSourceOpenMeteo);

    return Material(
      color: FlightyColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: status?.level == AirportStatusLevel.disrupted
                  ? FlightyColors.red.withValues(alpha: 0.55)
                  : status?.level == AirportStatusLevel.delays
                      ? FlightyColors.amber.withValues(alpha: 0.45)
                      : FlightyColors.borderSubtle,
            ),
          ),
          child: Row(
            children: <Widget>[
              // Live Green/Amber/Red dot
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: status != null ? dotColor : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: dotColor,
                    width: status != null ? 0 : 1.5,
                  ),
                  boxShadow: status != null
                      ? <BoxShadow>[
                          BoxShadow(
                            color: dotColor.withValues(alpha: 0.5),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        if (flag.isNotEmpty) ...<Widget>[
                          Text(flag, style: const TextStyle(fontSize: 14)),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          code,
                          style: FlightyTextStyles.iataCodeCompact.copyWith(
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            airport.city,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: FlightyColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (sourceLabel != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: dotColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              sourceLabel,
                              style: FlightyTextStyles.monoCaption.copyWith(
                                fontSize: 9,
                                color: dotColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      status != null
                          ? '${status!.headline} · ${status!.detail}'
                          : '${airport.name} · ${l10n.airportStatusUnknown}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: status != null
                            ? (status!.level == AirportStatusLevel.normal
                                ? FlightyColors.textSecondary
                                : dotColor)
                            : FlightyColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey<String>('favorite_airport_$code'),
                tooltip: isFavorite
                    ? l10n.airportStatusFavoriteRemoved(code)
                    : l10n.airportStatusFavoriteAdded(code),
                visualDensity: VisualDensity.compact,
                onPressed: onToggleFavorite,
                icon: Icon(
                  isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 20,
                  color: isFavorite ? FlightyColors.amber : FlightyColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
