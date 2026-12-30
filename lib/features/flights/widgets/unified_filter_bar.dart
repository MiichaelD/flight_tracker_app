import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../../../core/utils/country_flag.dart';
import '../../passport/passport_sheet.dart';
import '../../passport/passport_stats_engine.dart';
import '../state/flights_controller.dart';

/// Single unified horizontal filter bar combining:
/// - **Time** chip (opens multi-select [TimeFilterDialog] with years, presets & custom range)
/// - **Airports** chip (opens searchable, frequency-sorted multi-select [AirportFilterDialog])
/// - Removable inline **Route** chips (when active from Passport)
/// - Status pills (**All** / **Upcoming** / **Logbook**)
/// - **Clear All** chip whenever any filter is active.
class UnifiedFilterBar extends ConsumerWidget {
  const UnifiedFilterBar({super.key});

  String _airportChipLabel(
    BuildContext context,
    Set<String> selectedAirports,
    List<AirportVisitStat> stats,
  ) {
    final l10n = context.l10n;
    if (selectedAirports.isEmpty) return l10n.filterAirports;
    final sorted = selectedAirports.toList()..sort();
    if (sorted.length == 1) {
      final code = sorted.first;
      String flag = '';
      for (final s in stats) {
        if (s.airport.iataCode.toUpperCase() == code) {
          flag = countryFlagEmoji(s.airport.countryCode);
          break;
        }
      }
      return flag.isNotEmpty ? '$flag $code' : code;
    }
    if (sorted.length == 2) {
      return '${sorted[0]}, ${sorted[1]}';
    }
    return l10n.filterAirportsCount(sorted.length);
  }

  String _statusFilterLabel(BuildContext context, FlightListFilter filter) {
    final l10n = context.l10n;
    switch (filter) {
      case FlightListFilter.all:
        return l10n.filterAll;
      case FlightListFilter.upcoming:
        return l10n.filterUpcoming;
      case FlightListFilter.passport:
        return l10n.filterLogbook;
    }
  }

  Future<void> _openTimeDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => const TimeFilterDialog(),
    );
  }

  Future<void> _openAirportDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => const AirportFilterDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dashboard = ref.watch(flightsControllerProvider);
    final controller = ref.read(flightsControllerProvider.notifier);
    final airportStats = ref.watch(passportStatsProvider).topAirports;

    final timeLabel = dashboard.effectiveTimeLabel ?? l10n.filterTime;
    final airportLabel =
        _airportChipLabel(context, dashboard.selectedAirports, airportStats);
    final hasAnyResettableFilter =
        dashboard.hasAnyFilter || dashboard.filter != FlightListFilter.all;
    final sortedRoutes = dashboard.selectedRoutes.toList()..sort();

    return SizedBox(
      height: 36,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
          // 1) Time filter chip -> opens multi-select TimeFilterDialog
          _FilterBarChip(
            key: const ValueKey<String>('unified_filter_time_chip'),
            icon: Icons.date_range_rounded,
            label: timeLabel,
            selected: dashboard.hasDateFilter,
            showDropdown: true,
            onTap: () => _openTimeDialog(context),
          ),
          const SizedBox(width: 6),

          // 2) Airports filter chip -> opens searchable multi-select AirportFilterDialog
          _FilterBarChip(
            key: const ValueKey<String>('unified_filter_airport_chip'),
            icon: Icons.flight_rounded,
            label: airportLabel,
            selected: dashboard.selectedAirports.isNotEmpty,
            showDropdown: true,
            onTap: () => _openAirportDialog(context),
          ),

          // 3) Inline removable Route chips (stacked from Passport highlights)
          for (final routeKey in sortedRoutes) ...<Widget>[
            const SizedBox(width: 6),
            _FilterBarChip(
              icon: Icons.swap_horiz_rounded,
              label: FlightsDashboardState.formatRouteKey(routeKey),
              selected: true,
              accentColor: FlightyColors.green,
              trailingIcon: Icons.close_rounded,
              onTap: () {
                final parts = routeKey.split('-');
                if (parts.length == 2) {
                  controller.toggleRouteFilter(parts[0], parts[1]);
                }
              },
            ),
          ],

          // Subtle vertical separator between dialog filters and status tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Container(
              width: 1,
              height: 18,
              color: FlightyColors.border,
            ),
          ),

          // 4) Status pills (All / Upcoming / Logbook) merged into the same bar
          for (final status in FlightListFilter.values) ...<Widget>[
            _FilterBarChip(
              label: _statusFilterLabel(context, status),
              selected: dashboard.filter == status,
              solidSelected: true,
              onTap: () => controller.setFilter(status),
            ),
            const SizedBox(width: 6),
          ],

          // 5) One-tap Clear All chip whenever any filter is active
          if (hasAnyResettableFilter)
            _FilterBarChip(
              key: const ValueKey<String>('unified_filter_clear_all_chip'),
              icon: Icons.close_rounded,
              label: l10n.actionClearAll,
              selected: true,
              accentColor: FlightyColors.amber,
              onTap: () => controller.clearAllFilters(resetListFilter: true),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterBarChip extends StatelessWidget {
  const _FilterBarChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.trailingIcon,
    this.showDropdown = false,
    this.solidSelected = false,
    this.accentColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool showDropdown;
  final bool solidSelected;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final activeAccent = accentColor ?? FlightyColors.accent;
    final Color bgColor;
    final Color fgColor;
    final Color borderColor;

    if (selected && solidSelected) {
      bgColor = activeAccent;
      fgColor = FlightyColors.canvas;
      borderColor = activeAccent;
    } else if (selected) {
      bgColor = activeAccent.withValues(alpha: 0.16);
      fgColor = activeAccent;
      borderColor = activeAccent.withValues(alpha: 0.75);
    } else {
      bgColor = FlightyColors.surfaceElevated;
      fgColor = FlightyColors.textSecondary;
      borderColor = FlightyColors.border;
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: borderColor,
              width: selected ? 1.25 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 14, color: fgColor),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: FlightyTextStyles.monoPill.copyWith(
                  fontSize: 11.5,
                  color: fgColor,
                ),
              ),
              if (trailingIcon != null) ...<Widget>[
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 14, color: fgColor),
              ] else if (showDropdown) ...<Widget>[
                const SizedBox(width: 2),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: fgColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Multi-select Time Filter Dialog supporting:
/// - Quick presets (`YTD`, `Last 12M`)
/// - Custom date range picker (`showDateRangePicker`)
/// - Multi-select departure year checklist with per-year flight counts
/// - **Clear All** & **Done** actions.
class TimeFilterDialog extends ConsumerWidget {
  const TimeFilterDialog({super.key});

  Future<void> _pickCustomRange(
    BuildContext context,
    FlightsDashboardState dashboard,
    FlightsController controller,
  ) async {
    final now = dashboard.nowUtc.toUtc();
    final earliestYear = dashboard.availableYears.isNotEmpty
        ? dashboard.availableYears.last
        : 2000;
    final firstDate = DateTime(earliestYear < 1995 ? earliestYear : 1995, 1, 1);
    final lastDate = DateTime(now.year + 5, 12, 31);

    final initialStart =
        dashboard.dateRangeStartUtc ?? DateTime.utc(now.year, 1, 1);
    final initialEnd = dashboard.dateRangeEndUtc ?? now;

    final l10n = context.l10n;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: DateTimeRange(
        start: initialStart.isBefore(firstDate) ? firstDate : initialStart,
        end: initialEnd.isAfter(lastDate) ? lastDate : initialEnd,
      ),
      helpText: l10n.dateSlicePickerHelp,
      saveText: l10n.dateSlicePickerSave,
      builder: (BuildContext ctx, Widget? child) {
        return Theme(
          data: Theme.of(context),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked == null) return;
    final fmt = DateFormat('MMM d, yy', l10n.localeName);
    final start =
        DateTime.utc(picked.start.year, picked.start.month, picked.start.day);
    final end =
        DateTime.utc(picked.end.year, picked.end.month, picked.end.day);
    controller.setDateRange(
      startUtc: start,
      endUtc: end,
      label: '${fmt.format(start)}–${fmt.format(end)}',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dashboard = ref.watch(flightsControllerProvider);
    final controller = ref.read(flightsControllerProvider.notifier);

    final currentYear = dashboard.nowUtc.toUtc().year;
    final ytdLabel = l10n.dateSliceYtd(currentYear);
    final activeRangeLabel = dashboard.dateSliceLabel;
    final isYtdActive =
        activeRangeLabel == '$currentYear YTD' || activeRangeLabel == ytdLabel;
    final isLast12MActive = activeRangeLabel == 'Last 12M';
    final isCustomRangeActive = dashboard.hasCustomDateRange &&
        !isYtdActive &&
        !isLast12MActive &&
        !dashboard.availableYears.any((y) => activeRangeLabel == '$y');

    // Compute per-year flight counts across all non-deleted flights.
    final countsByYear = <int, int>{};
    for (final f in dashboard.flights) {
      if (f.isDeleted) continue;
      final yr = f.schedule.scheduledDeparture.toUtc().year;
      countsByYear[yr] = (countsByYear[yr] ?? 0) + 1;
    }
    final years = dashboard.availableYears;
    final fmt = DateFormat('MMM d, yyyy', l10n.localeName);

    return Dialog(
      backgroundColor: FlightyColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: FlightyColors.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: MediaQuery.of(context).size.height * 0.76,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Header
              Row(
                children: <Widget>[
                  Icon(
                    Icons.date_range_rounded,
                    color: FlightyColors.accent,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.timeFilterDialogTitle,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: FlightyColors.textPrimary,
                      ),
                    ),
                  ),
                  if (dashboard.hasDateFilter)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: FlightyColors.accentContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${dashboard.dateFilteredFlights.length}',
                        style: FlightyTextStyles.monoPill.copyWith(
                          fontSize: 11,
                          color: FlightyColors.accent,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Quick presets & custom range picker
              Text(
                l10n.timeFilterPresetsHeader,
                style: FlightyTextStyles.monoCaption,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _FilterBarChip(
                    label: ytdLabel,
                    selected: isYtdActive,
                    onTap: () {
                      if (isYtdActive) {
                        controller.clearCustomDateRangeOnly();
                      } else {
                        controller.setYearToDate();
                      }
                    },
                  ),
                  _FilterBarChip(
                    label: l10n.dateSliceLast12M,
                    selected: isLast12MActive,
                    onTap: () {
                      if (isLast12MActive) {
                        controller.clearCustomDateRangeOnly();
                      } else {
                        controller.setLast12Months();
                      }
                    },
                  ),
                  _FilterBarChip(
                    key: const ValueKey<String>('time_dialog_custom_range'),
                    icon: Icons.calendar_month_rounded,
                    label: isCustomRangeActive
                        ? (activeRangeLabel ?? l10n.dateSliceCustomActive)
                        : l10n.timeFilterCustomRangeButton,
                    selected: isCustomRangeActive,
                    onTap: () => _pickCustomRange(context, dashboard, controller),
                  ),
                ],
              ),

              if (dashboard.hasCustomDateRange &&
                  dashboard.dateRangeStartUtc != null &&
                  dashboard.dateRangeEndUtc != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: FlightyColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: FlightyColors.accent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.event_available_rounded,
                        size: 14,
                        color: FlightyColors.accent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${fmt.format(dashboard.dateRangeStartUtc!)} → ${fmt.format(dashboard.dateRangeEndUtc!)}',
                          style: FlightyTextStyles.monoCaption.copyWith(
                            color: FlightyColors.textPrimary,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      InkWell(
                        onTap: controller.clearCustomDateRangeOnly,
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.close_rounded,
                            size: 15,
                            color: FlightyColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Multi-select Years list
              if (years.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Text(
                      l10n.timeFilterYearsHeader,
                      style: FlightyTextStyles.monoCaption,
                    ),
                    const Spacer(),
                    if (dashboard.selectedYears.isNotEmpty)
                      Text(
                        l10n.passportSelectedCount(
                          dashboard.selectedYears.length,
                        ),
                        style: FlightyTextStyles.monoCaption.copyWith(
                          color: FlightyColors.accent,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: years.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (BuildContext context, int index) {
                      final year = years[index];
                      final isSelected =
                          dashboard.selectedYears.contains(year) ||
                              dashboard.dateSliceLabel == '$year';
                      final count = countsByYear[year] ?? 0;

                      return Material(
                        color: isSelected
                            ? FlightyColors.accentContainer
                            : FlightyColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            if (dashboard.dateSliceLabel == '$year' &&
                                !dashboard.selectedYears.contains(year)) {
                              controller.clearCustomDateRangeOnly();
                            } else {
                              controller.toggleYearFilter(year);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? FlightyColors.accent
                                    : FlightyColors.borderSubtle,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  isSelected
                                      ? Icons.check_box_rounded
                                      : Icons.check_box_outline_blank_rounded,
                                  size: 19,
                                  color: isSelected
                                      ? FlightyColors.accent
                                      : FlightyColors.textMuted,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '$year',
                                  style: FlightyTextStyles.monoPill.copyWith(
                                    fontSize: 13.5,
                                    color: isSelected
                                        ? FlightyColors.accent
                                        : FlightyColors.textPrimary,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  l10n.timeFilterYearFlightsCount(count),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: FlightyColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),

              // Footer Actions: Clear All + Done
              Row(
                children: <Widget>[
                  TextButton(
                    key: const ValueKey<String>('time_dialog_clear_all'),
                    onPressed: dashboard.hasDateFilter
                        ? controller.clearDateRange
                        : null,
                    style: TextButton.styleFrom(
                      foregroundColor: FlightyColors.amber,
                    ),
                    child: Text(l10n.actionClearAll),
                  ),
                  const Spacer(),
                  FilledButton(
                    key: const ValueKey<String>('time_dialog_done'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.actionDone),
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

/// Searchable, scrollable, multi-select Airport Filter Dialog sorted by visit
/// frequency (most-frequent → least-frequent) with country flags and Clear All.
class AirportFilterDialog extends ConsumerStatefulWidget {
  const AirportFilterDialog({super.key});

  @override
  ConsumerState<AirportFilterDialog> createState() =>
      _AirportFilterDialogState();
}

class _AirportFilterDialogState extends ConsumerState<AirportFilterDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dashboard = ref.watch(flightsControllerProvider);
    final controller = ref.read(flightsControllerProvider.notifier);
    final allAirports = ref.watch(passportStatsProvider).topAirports;
    final selectedAirports = dashboard.selectedAirports;

    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? allAirports
        : allAirports.where((AirportVisitStat stat) {
            final a = stat.airport;
            return a.iataCode.toLowerCase().contains(q) ||
                a.city.toLowerCase().contains(q) ||
                a.name.toLowerCase().contains(q) ||
                a.countryCode.toLowerCase().contains(q);
          }).toList(growable: false);

    final sortedSelected = selectedAirports.toList()..sort();

    return Dialog(
      backgroundColor: FlightyColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: FlightyColors.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Header
              Row(
                children: <Widget>[
                  Icon(
                    Icons.flight_rounded,
                    color: FlightyColors.accent,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.airportFilterDialogTitle,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: FlightyColors.textPrimary,
                      ),
                    ),
                  ),
                  if (selectedAirports.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: FlightyColors.accentContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        l10n.passportSelectedCount(selectedAirports.length),
                        style: FlightyTextStyles.monoCaption.copyWith(
                          color: FlightyColors.accent,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Search input
              TextField(
                key: const ValueKey<String>('airport_dialog_search'),
                controller: _searchController,
                onChanged: (String value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: l10n.airportFilterSearchHint,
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

              // Quick-remove selected airport pills when searching/selecting
              if (sortedSelected.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final code in sortedSelected)
                      _FilterBarChip(
                        label: code,
                        selected: true,
                        trailingIcon: Icons.close_rounded,
                        onTap: () => controller.toggleAirportFilter(code),
                      ),
                  ],
                ),
              ],

              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Text(
                    key: const ValueKey<String>('airport_dialog_count_label'),
                    q.isEmpty
                        ? l10n.airportFilterCountAll(allAirports.length)
                        : l10n.airportFilterCountFiltered(
                            filtered.length,
                            allAirports.length,
                          ),
                    style: FlightyTextStyles.monoCaption.copyWith(
                      color: q.isNotEmpty
                          ? FlightyColors.accent
                          : FlightyColors.textSecondary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Scrollable frequency-sorted airport list
              Flexible(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Text(
                            l10n.airportFilterNoMatches,
                            style: TextStyle(
                              fontSize: 13,
                              color: FlightyColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (BuildContext context, int index) {
                          final stat = filtered[index];
                          final code = stat.airport.iataCode.toUpperCase();
                          final flag =
                              countryFlagEmoji(stat.airport.countryCode);
                          final isSelected = selectedAirports.contains(code);
                          final countrySuffix =
                              stat.airport.countryCode == 'XX'
                                  ? ''
                                  : ' · ${stat.airport.countryCode}';

                          return Material(
                            color: isSelected
                                ? FlightyColors.accentContainer
                                : FlightyColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => controller.toggleAirportFilter(code),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? FlightyColors.accent
                                        : FlightyColors.borderSubtle,
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      isSelected
                                          ? Icons.check_box_rounded
                                          : Icons
                                              .check_box_outline_blank_rounded,
                                      size: 19,
                                      color: isSelected
                                          ? FlightyColors.accent
                                          : FlightyColors.textMuted,
                                    ),
                                    const SizedBox(width: 10),
                                    if (flag.isNotEmpty) ...<Widget>[
                                      Text(
                                        flag,
                                        style: const TextStyle(fontSize: 15),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Text(
                                      code,
                                      style:
                                          FlightyTextStyles.monoPill.copyWith(
                                        fontSize: 13,
                                        color: isSelected
                                            ? FlightyColors.accent
                                            : FlightyColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${stat.airport.city}$countrySuffix',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: FlightyColors.textSecondary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? FlightyColors.accent
                                                .withValues(alpha: 0.22)
                                            : FlightyColors.canvas
                                                .withValues(alpha: 0.6),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '×${stat.visitCount}',
                                        style: FlightyTextStyles.monoCaption
                                            .copyWith(
                                          fontSize: 10.5,
                                          color: isSelected
                                              ? FlightyColors.accent
                                              : FlightyColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),

              // Footer Actions: Clear All + Done
              Row(
                children: <Widget>[
                  TextButton(
                    key: const ValueKey<String>('airport_dialog_clear_all'),
                    onPressed: selectedAirports.isNotEmpty
                        ? controller.clearAirportFilters
                        : null,
                    style: TextButton.styleFrom(
                      foregroundColor: FlightyColors.amber,
                    ),
                    child: Text(l10n.actionClearAll),
                  ),
                  const Spacer(),
                  FilledButton(
                    key: const ValueKey<String>('airport_dialog_done'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.actionDone),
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
