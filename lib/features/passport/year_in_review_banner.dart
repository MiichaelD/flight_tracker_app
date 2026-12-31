import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';
import '../../data/local/flight_local_repository.dart';
import '../../data/local/local_database_providers.dart';
import '../flights/state/flights_controller.dart';
import 'passport_stats_engine.dart';

/// Persists whether the M17 Year-in-Review dashboard banner is collapsed.
class YearInReviewBannerController extends Notifier<bool> {
  bool _disposed = false;
  bool _userChanged = false;

  @override
  bool build() {
    _disposed = false;
    _userChanged = false;
    ref.onDispose(() {
      _disposed = true;
    });
    unawaited(_hydrate());
    return false;
  }

  FlightLocalRepository? _tryReadRepo() {
    try {
      return ref.read(flightLocalRepositoryProvider);
    } catch (_) {
      return null;
    }
  }

  Future<void> _hydrate() async {
    try {
      final repo = _tryReadRepo();
      if (repo == null) return;
      final collapsed = await repo.getYearInReviewBannerCollapsed();
      if (_disposed || _userChanged) return;
      state = collapsed;
    } catch (_) {}
  }

  Future<void> toggleCollapsed() async {
    _userChanged = true;
    final next = !state;
    state = next;
    final repo = _tryReadRepo();
    if (repo != null) {
      try {
        await repo.setYearInReviewBannerCollapsed(next);
      } catch (_) {}
    }
  }
}

final yearInReviewBannerCollapsedProvider =
    NotifierProvider<YearInReviewBannerController, bool>(
  YearInReviewBannerController.new,
);

/// Collapsible Flighty-style `"Your {year} Passport · View Year in Review >"`
/// banner card displayed on the dashboard (M17).
class YearInReviewBanner extends ConsumerWidget {
  const YearInReviewBanner({
    super.key,
    required this.onOpenYearInReview,
  });

  final ValueChanged<int> onOpenYearInReview;

  String _formatMiles(double miles) {
    final rounded = miles.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < rounded.length; i++) {
      final rem = rounded.length - i;
      if (i > 0 && rem % 3 == 0) buf.write(',');
      buf.write(rounded[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dashboard = ref.watch(flightsControllerProvider);
    final isCollapsed = ref.watch(yearInReviewBannerCollapsedProvider);
    final bannerController =
        ref.read(yearInReviewBannerCollapsedProvider.notifier);

    if (!dashboard.hasFlights) return const SizedBox.shrink();

    final years = dashboard.availableYears;
    final targetYear =
        years.isNotEmpty ? years.first : dashboard.nowUtc.toUtc().year;

    final yearFlights = dashboard.flights
        .where(
          (f) =>
              !f.isDeleted &&
              f.schedule.scheduledDeparture.toUtc().year == targetYear,
        )
        .toList(growable: false);
    final stats = const PassportStatsEngine().compute(yearFlights);

    final gold = FlightyColors.isDark
        ? const Color(0xFFE5B95C)
        : const Color(0xFFB45309);
    final gradientColors = FlightyColors.isDark
        ? const <Color>[Color(0xFF14233D), Color(0xFF0E1728)]
        : const <Color>[Color(0xFFFFF8E8), Color(0xFFF3E7C9)];

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: isCollapsed
          ? _CollapsedYearInReviewPill(
              year: targetYear,
              gold: gold,
              onOpen: () => onOpenYearInReview(targetYear),
              onExpand: bannerController.toggleCollapsed,
            )
          : Material(
              key: const ValueKey<String>('year_in_review_banner_expanded'),
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradientColors,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: gold.withValues(alpha: 0.45)),
                ),
                child: InkWell(
                  onTap: () => onOpenYearInReview(targetYear),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: gold.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            size: 20,
                            color: gold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '${l10n.yearInReviewBannerTitle(targetYear)} · ${l10n.yearInReviewBannerAction} ›',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: FlightyColors.textPrimary,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${stats.totalFlights} ${l10n.passportFlights.toLowerCase()} · ${_formatMiles(stats.totalMiles)} mi · ${stats.uniqueAirportCount} ${l10n.passportAirports.toLowerCase()}',
                                style: FlightyTextStyles.monoCaption.copyWith(
                                  color: gold,
                                  fontSize: 10.5,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const ValueKey<String>(
                            'year_in_review_collapse_btn',
                          ),
                          tooltip: l10n.yearInReviewCollapseTooltip,
                          visualDensity: VisualDensity.compact,
                          onPressed: bannerController.toggleCollapsed,
                          icon: Icon(
                            Icons.keyboard_arrow_up_rounded,
                            size: 20,
                            color: FlightyColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _CollapsedYearInReviewPill extends StatelessWidget {
  const _CollapsedYearInReviewPill({
    required this.year,
    required this.gold,
    required this.onOpen,
    required this.onExpand,
  });

  final int year;
  final Color gold;
  final VoidCallback onOpen;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      key: const ValueKey<String>('year_in_review_banner_collapsed'),
      color: FlightyColors.surface,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: gold.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 7, 6, 7),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.auto_awesome_rounded, size: 14, color: gold),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${l10n.yearInReviewBannerTitle(year)} · ${l10n.yearInReviewBannerAction} ›',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: FlightyColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              key: const ValueKey<String>('year_in_review_expand_btn'),
              tooltip: l10n.yearInReviewExpandTooltip,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              constraints: const BoxConstraints(minWidth: 32, minHeight: 30),
              onPressed: onExpand,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: FlightyColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
