import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../state/flights_controller.dart';

/// Compact Flighty-style date-range slicer bar supporting 1-tap presets
/// (`All Time`, `YTD`, `Last 12M`, per-year chips) and custom date range picker.
class DateSliceBar extends StatelessWidget {
  const DateSliceBar({
    super.key,
    required this.dashboard,
    required this.onClear,
    required this.onSelectYtd,
    required this.onSelectLast12Months,
    required this.onSelectYear,
    required this.onSelectCustomRange,
  });

  final FlightsDashboardState dashboard;
  final VoidCallback onClear;
  final VoidCallback onSelectYtd;
  final VoidCallback onSelectLast12Months;
  final ValueChanged<int> onSelectYear;
  final void Function(DateTime start, DateTime end) onSelectCustomRange;

  Future<void> _openCustomRangePicker(BuildContext context) async {
    final now = dashboard.nowUtc.toUtc();
    final earliestYear = dashboard.availableYears.isNotEmpty
        ? dashboard.availableYears.last
        : 2000;
    final firstDate = DateTime(earliestYear < 1995 ? earliestYear : 1995, 1, 1);
    final lastDate = DateTime(now.year + 5, 12, 31);

    final initialStart = dashboard.dateRangeStartUtc ??
        DateTime.utc(now.year, 1, 1);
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
          data: FlightyTheme.dark(),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked == null) return;
    onSelectCustomRange(
      DateTime.utc(picked.start.year, picked.start.month, picked.start.day),
      DateTime.utc(picked.end.year, picked.end.month, picked.end.day),
    );
  }

  String _rangeSummaryLabel(BuildContext context) {
    final l10n = context.l10n;
    if (!dashboard.hasDateFilter) return l10n.dateSliceAllTimeUpper;
    final fmt = DateFormat('MMM d, yyyy', l10n.localeName);
    final start = dashboard.dateRangeStartUtc;
    final end = dashboard.dateRangeEndUtc;
    if (start != null && end != null) {
      return '${fmt.format(start).toUpperCase()} → ${fmt.format(end).toUpperCase()}';
    }
    if (start != null) {
      return l10n.dateSliceFrom(fmt.format(start).toUpperCase());
    }
    return l10n.dateSliceTo(fmt.format(end!).toUpperCase());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currentYear = dashboard.nowUtc.toUtc().year;
    final ytdLabel = l10n.dateSliceYtd(currentYear);
    final activeLabel = dashboard.dateSliceLabel;
    final isCustomActive = dashboard.hasDateFilter &&
        activeLabel != '$currentYear YTD' &&
        activeLabel != ytdLabel &&
        activeLabel != 'Last 12M' &&
        !dashboard.availableYears.any((y) => activeLabel == '$y');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(
              Icons.date_range_rounded,
              size: 13,
              color: FlightyColors.accent,
            ),
            const SizedBox(width: 5),
            Text(
              l10n.dateSliceTitle,
              style: FlightyTextStyles.monoCaption,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _rangeSummaryLabel(context),
                style: FlightyTextStyles.monoCaption.copyWith(
                  color: dashboard.hasDateFilter
                      ? FlightyColors.accent
                      : FlightyColors.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
              ),
            ),
            if (dashboard.hasDateFilter) ...<Widget>[
              const SizedBox(width: 6),
              InkWell(
                onTap: onClear,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    l10n.dateSliceReset,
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
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              _SliceChip(
                label: l10n.dateSliceAllTime,
                selected: !dashboard.hasDateFilter,
                onTap: onClear,
              ),
              const SizedBox(width: 6),
              _SliceChip(
                label: ytdLabel,
                selected:
                    activeLabel == '$currentYear YTD' || activeLabel == ytdLabel,
                onTap: onSelectYtd,
              ),
              const SizedBox(width: 6),
              _SliceChip(
                label: l10n.dateSliceLast12M,
                selected: activeLabel == 'Last 12M',
                onTap: onSelectLast12Months,
              ),
              const SizedBox(width: 6),
              _SliceChip(
                label: isCustomActive
                    ? l10n.dateSliceCustomActive
                    : l10n.dateSliceCustom,
                selected: isCustomActive,
                icon: Icons.calendar_month_rounded,
                onTap: () => _openCustomRangePicker(context),
              ),
              if (dashboard.availableYears.isNotEmpty) ...<Widget>[
                const SizedBox(width: 6),
                for (final year in dashboard.availableYears) ...<Widget>[
                  _SliceChip(
                    label: '$year',
                    selected: activeLabel == '$year',
                    onTap: () => onSelectYear(year),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SliceChip extends StatelessWidget {
  const _SliceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? FlightyColors.accentContainer
              : FlightyColors.surfaceElevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? FlightyColors.accent : FlightyColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: 13,
                color: selected
                    ? FlightyColors.accent
                    : FlightyColors.textSecondary,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: FlightyTextStyles.monoPill.copyWith(
                fontSize: 11,
                color: selected
                    ? FlightyColors.accent
                    : FlightyColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
