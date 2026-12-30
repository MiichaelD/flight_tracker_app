import 'package:flutter/material.dart';

import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../../../core/utils/country_flag.dart';
import '../../passport/passport_stats_engine.dart';

/// Compact horizontal multi-select airport filter strip for the main flight
/// list, sorted most-frequent → least-frequent with optional country flags.
///
/// Stacks cleanly with [DateSliceBar], route filters, and the list filter tabs.
class AirportFilterBar extends StatelessWidget {
  const AirportFilterBar({
    super.key,
    required this.airports,
    required this.selectedAirports,
    required this.onToggleAirport,
    required this.onClearAirports,
  });

  /// Airports in the current date slice, pre-sorted by visit frequency desc.
  final List<AirportVisitStat> airports;
  final Set<String> selectedAirports;
  final ValueChanged<String> onToggleAirport;
  final VoidCallback onClearAirports;

  @override
  Widget build(BuildContext context) {
    if (airports.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final hasSelection = selectedAirports.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(
              Icons.flight_rounded,
              size: 13,
              color: FlightyColors.accent,
            ),
            const SizedBox(width: 5),
            Text(
              l10n.airportFilterTitle,
              style: FlightyTextStyles.monoCaption,
            ),
            const Spacer(),
            if (hasSelection) ...<Widget>[
              Text(
                l10n.passportSelectedCount(selectedAirports.length),
                style: FlightyTextStyles.monoCaption.copyWith(
                  color: FlightyColors.accent,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: onClearAirports,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    l10n.actionClear.toUpperCase(),
                    style: FlightyTextStyles.monoCaption.copyWith(
                      color: FlightyColors.amber,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 32,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: airports.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (BuildContext context, int index) {
              if (index == 0) {
                return _AirportChip(
                  label: l10n.filterAll,
                  selected: !hasSelection,
                  onTap: onClearAirports,
                );
              }
              final stat = airports[index - 1];
              final code = stat.airport.iataCode.toUpperCase();
              final flag = countryFlagEmoji(stat.airport.countryCode);
              final isSelected = selectedAirports.contains(code);

              return _AirportChip(
                flag: flag,
                label: code,
                count: stat.visitCount,
                selected: isSelected,
                onTap: () => onToggleAirport(code),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AirportChip extends StatelessWidget {
  const _AirportChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.flag = '',
    this.count,
  });

  final String flag;
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? FlightyColors.accentContainer
          : FlightyColors.surfaceElevated,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? FlightyColors.accent : FlightyColors.border,
              width: selected ? 1.3 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (flag.isNotEmpty) ...<Widget>[
                Text(flag, style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: FlightyTextStyles.monoPill.copyWith(
                  fontSize: 11,
                  color: selected
                      ? FlightyColors.accent
                      : FlightyColors.textPrimary,
                ),
              ),
              if (count != null) ...<Widget>[
                const SizedBox(width: 4),
                Text(
                  '$count',
                  style: FlightyTextStyles.monoCaption.copyWith(
                    fontSize: 10,
                    color: selected
                        ? FlightyColors.accent
                        : FlightyColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
