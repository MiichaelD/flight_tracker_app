import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../app/l10n/locale_controller.dart';
import '../../app/theme/flighty_theme.dart';

/// Top-level sections in the Flighty floating bottom glass navigation pill (M18).
enum DashboardNavTab {
  flights,
  passport,
  airports,
}

/// Flighty-inspired floating bottom glass navigation pill
/// (`My Flights | Passport | Airports`) paired with a floating circular
/// Quick Search / Jump button (M18).
class FloatingBottomNavBar extends StatelessWidget {
  const FloatingBottomNavBar({
    super.key,
    required this.activeTab,
    required this.onSelectTab,
    required this.onOpenQuickSearch,
    this.airportsStatusDotColor,
  });

  final DashboardNavTab activeTab;
  final ValueChanged<DashboardNavTab> onSelectTab;
  final VoidCallback onOpenQuickSearch;
  final Color? airportsStatusDotColor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final glassFill = FlightyColors.surface.withValues(
      alpha: FlightyColors.isDark ? 0.86 : 0.92,
    );
    final glassBorder = FlightyColors.border.withValues(alpha: 0.95);

    return Row(
      children: <Widget>[
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: glassFill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: glassBorder),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: FlightyColors.isDark ? 0.42 : 0.14,
                      ),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _NavPillTab(
                        key: const ValueKey<String>('nav_tab_flights'),
                        icon: Icons.flight_rounded,
                        label: l10n.navMyFlights,
                        selected: activeTab == DashboardNavTab.flights,
                        onTap: () => onSelectTab(DashboardNavTab.flights),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: _NavPillTab(
                        key: const ValueKey<String>('nav_tab_passport'),
                        icon: Icons.menu_book_rounded,
                        label: l10n.navPassport,
                        selected: activeTab == DashboardNavTab.passport,
                        accentOverride: FlightyColors.amber,
                        onTap: () => onSelectTab(DashboardNavTab.passport),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: _NavPillTab(
                        key: const ValueKey<String>('nav_tab_airports'),
                        icon: Icons.cell_tower_rounded,
                        label: l10n.navAirports,
                        selected: activeTab == DashboardNavTab.airports,
                        statusDotColor: airportsStatusDotColor,
                        onTap: () => onSelectTab(DashboardNavTab.airports),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Floating Quick Search / Jump Glass Button
        Tooltip(
          message: l10n.tooltipQuickSearch,
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Material(
                key: const ValueKey<String>('floating_quick_search_btn'),
                color: glassFill,
                shape: CircleBorder(side: BorderSide(color: glassBorder)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onOpenQuickSearch,
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: Icon(
                      Icons.search_rounded,
                      size: 22,
                      color: FlightyColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavPillTab extends StatelessWidget {
  const _NavPillTab({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accentOverride,
    this.statusDotColor,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? accentOverride;
  final Color? statusDotColor;

  @override
  Widget build(BuildContext context) {
    final activeColor = accentOverride ?? FlightyColors.accent;
    final fgColor = selected ? activeColor : FlightyColors.textSecondary;

    return Material(
      color: selected
          ? activeColor.withValues(alpha: 0.16)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: selected
                ? Border.all(color: activeColor.withValues(alpha: 0.45))
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Icon(icon, size: 18, color: fgColor),
                  if (statusDotColor != null)
                    Positioned(
                      top: -2,
                      right: -4,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusDotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: fgColor,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
