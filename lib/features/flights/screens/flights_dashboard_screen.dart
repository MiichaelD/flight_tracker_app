import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/l10n/language_picker_sheet.dart';
import '../../../app/l10n/locale_controller.dart';
import '../../../app/theme/flighty_theme.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../app/theme/theme_picker_sheet.dart';
import '../../../core/utils/clipboard_helper.dart';
import '../../../core/utils/flight_notes_importer.dart';
import '../../../core/utils/wallet_launcher.dart';
import '../../../data/remote/google_docs_feed_service.dart';
import '../../../domain/models/models.dart';
import '../../airports/airport_status_controller.dart';
import '../../airports/airports_status_sheet.dart';
import '../../intelligence/flight_intelligence_controller.dart';
import '../../intelligence/flight_intelligence_sheet.dart';
import '../../live_activity/live_activity_sheet.dart';
import '../../live_activity/live_flight_activity_controller.dart';
import '../../map/great_circle_map_canvas.dart';
import '../../navigation/floating_bottom_nav.dart';
import '../../passport/passport_sheet.dart';
import '../../passport/year_in_review_banner.dart';
import '../../passport/year_in_review_sheet.dart';
import '../../search/quick_search_sheet.dart';
import '../../sync/cloud_sync_sheet.dart';
import '../../sync/sync_controller.dart';
import '../engine/smart_state_engine.dart';
import '../state/flights_controller.dart';
import '../widgets/add_flight_sheet.dart';
import '../widgets/boarding_pass_sheet.dart';
import '../widgets/flight_card.dart';
import '../widgets/flight_detail_edit_sheet.dart';
import '../widgets/import_flights_sheet.dart';
import '../widgets/phase_simulator_bar.dart';
import '../widgets/status_pill.dart';
import '../widgets/unified_filter_bar.dart';

/// Adaptive responsive Flighty dashboard:
/// - Compact Mobile (`< 840px`): Full-bleed interactive great-circle map +
///   draggable bottom sheet whose handle can be swiped down at any time without
///   scrolling the list back to the top.
/// - Wide Desktop / Web (`>= 840px`): Fixed 430px departure-board sidebar + map.
class FlightsDashboardScreen extends ConsumerStatefulWidget {
  const FlightsDashboardScreen({super.key});

  static const double wideBreakpoint = 840.0;

  @override
  ConsumerState<FlightsDashboardScreen> createState() =>
      _FlightsDashboardScreenState();
}

class _FlightsDashboardScreenState
    extends ConsumerState<FlightsDashboardScreen> {
  static const double _minSheetSize = 0.24;
  static const double _midSheetSize = 0.62;
  static const double _peekSheetSize = 0.36;
  static const double _maxSheetSize = 0.94;

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  bool _isSheetExpanded = true;
  DashboardNavTab _activeTab = DashboardNavTab.flights;

  @override
  void initState() {
    super.initState();
    _sheetController.addListener(_onSheetSizeChanged);
    WalletLauncher.setSharedPayloadHandler(_handleSharedBoardingPass);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final pending = await WalletLauncher.takePendingSharedPayload();
      if (pending != null && !pending.isEmpty && mounted) {
        _handleSharedBoardingPass(pending);
      }
    });
  }

  @override
  void dispose() {
    WalletLauncher.setSharedPayloadHandler(null);
    _sheetController.removeListener(_onSheetSizeChanged);
    _sheetController.dispose();
    super.dispose();
  }

  void _handleSharedBoardingPass(SharedBoardingPassPayload payload) {
    if (!mounted) return;
    _openBoardingPassSheet(initialPayload: payload);
  }

  void _onSheetSizeChanged() {
    if (!_sheetController.isAttached) return;
    final expanded = _sheetController.size > _minSheetSize + 0.03;
    if (expanded != _isSheetExpanded && mounted) {
      setState(() => _isSheetExpanded = expanded);
    }
  }

  void _collapseSheetToMin() {
    if (!_sheetController.isAttached) return;
    _sheetController.animateTo(
      _minSheetSize,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  /// Directly drags the bottom sheet from the pinned handle bar regardless of
  /// the inner list's scroll offset.
  void _onHandleDragUpdate(DragUpdateDetails details, double viewportHeight) {
    if (!_sheetController.isAttached || viewportHeight <= 0) return;
    final deltaFraction = -details.delta.dy / viewportHeight;
    final nextSize =
        (_sheetController.size + deltaFraction).clamp(_minSheetSize, _maxSheetSize);
    _sheetController.jumpTo(nextSize);
  }

  void _onHandleDragEnd(DragEndDetails details) {
    if (!_sheetController.isAttached) return;
    final velocity = details.primaryVelocity ?? 0.0;
    final current = _sheetController.size;
    final double target;

    if (velocity > 300) {
      // Fast downward flick -> collapse to reveal map
      target = current > _midSheetSize ? _midSheetSize : _minSheetSize;
    } else if (velocity < -300) {
      // Fast upward flick -> expand sheet
      target = current < _midSheetSize ? _midSheetSize : _maxSheetSize;
    } else {
      // Snap to nearest detent
      const detents = <double>[_minSheetSize, _midSheetSize, _maxSheetSize];
      target = detents.reduce(
        (a, b) => (current - a).abs() < (current - b).abs() ? a : b,
      );
    }

    _sheetController.animateTo(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutQuart,
    );
  }

  void _toggleSheetPeek() {
    if (!_sheetController.isAttached) return;
    final target =
        _sheetController.size > 0.42 ? _minSheetSize : _midSheetSize;
    _sheetController.animateTo(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  void _collapsePartiallyForMapView() {
    if (!_sheetController.isAttached) return;
    if (_sheetController.size > 0.48) {
      _sheetController.animateTo(
        _peekSheetSize,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _openDetailEditSheet(Flight flight) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FlightDetailEditSheet(flight: flight),
    );

    if (!mounted) return;
    final l10n = context.l10n;
    if (result == 'saved') {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(l10n.snackFlightUpdated)),
        );
    } else if (result == 'deleted') {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(l10n.snackFlightDeleted)),
        );
    }
  }

  Future<void> _openImportSheet() async {
    final result = await showModalBottomSheet<FlightImportResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const ImportFlightsSheet(),
    );

    if (result != null && result.flights.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.snackImportedFlights(
              result.flights.length,
              result.totalMiles.round(),
            ),
          ),
        ),
      );
    }
  }

  Future<void> _openAddSheet() async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AddFlightSheet(),
    );
  }

  Future<void> _openBoardingPassSheet({
    SharedBoardingPassPayload? initialPayload,
  }) async {
    final result = await showModalBottomSheet<FlightImportResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BoardingPassSheet(initialPayload: initialPayload),
    );

    if (result != null && result.flights.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.snackLoggedBoardingPass(result.flights.length),
            ),
          ),
        );
    }
  }

  Future<void> _openWallet() async {
    final ok = await WalletLauncher.openWallet();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.snackWalletOpenFailed)),
        );
    }
  }

  Future<void> _openCloudSyncSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const CloudSyncSheet(),
    );
  }

  Future<void> _openLanguageSheet() async {
    await showModalBottomSheet<AppLanguage>(
      context: context,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const LanguagePickerSheet(),
    );
  }

  Future<void> _openThemeSheet() async {
    await showModalBottomSheet<AppThemePreference>(
      context: context,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const ThemePickerSheet(),
    );
  }

  void _selectNavTab(DashboardNavTab tab) {
    if (_activeTab != tab) {
      setState(() => _activeTab = tab);
    }
    if (_sheetController.isAttached && _sheetController.size < _midSheetSize) {
      _sheetController.animateTo(
        _midSheetSize,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _openYearInReviewSheet({int? initialYear}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => YearInReviewSheet(initialYear: initialYear),
    );
  }

  Future<void> _openQuickSearchSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => QuickSearchSheet(
        onSelectFlight: (Flight flight) {
          setState(() => _activeTab = DashboardNavTab.flights);
          ref.read(flightsControllerProvider.notifier).selectFlight(flight.id);
          _collapsePartiallyForMapView();
        },
        onSelectAirport: (String iata) {
          final dashboard = ref.read(flightsControllerProvider);
          final code = iata.trim().toUpperCase();
          final hasInFlights = dashboard.flights.any(
            (f) =>
                !f.isDeleted &&
                (f.origin.iataCode.toUpperCase() == code ||
                    f.destination.iataCode.toUpperCase() == code),
          );
          if (hasInFlights) {
            setState(() => _activeTab = DashboardNavTab.flights);
            if (!dashboard.selectedAirports.contains(code)) {
              ref
                  .read(flightsControllerProvider.notifier)
                  .toggleAirportFilter(code);
            }
          } else {
            _selectNavTab(DashboardNavTab.airports);
          }
        },
        onAddFlight: _openAddSheet,
        onScanBoardingPass: () => _openBoardingPassSheet(),
        onImportNotes: _openImportSheet,
        onOpenYearInReview: () => _openYearInReviewSheet(),
        onOpenAirportsStatus: () => _selectNavTab(DashboardNavTab.airports),
      ),
    );
  }

  Future<void> _openPassportSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PassportSheet(
        onOpenYearInReview: () {
          Navigator.of(context).pop();
          _openYearInReviewSheet();
        },
      ),
    );
  }

  Future<void> _openLiveActivitySheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const LiveActivitySheet(),
    );
  }

  Future<void> _openFlightIntelligenceSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FlightyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const FlightIntelligenceSheet(),
    );
  }

  Future<void> _refreshLinkedFeed() async {
    try {
      final result = await ref
          .read(flightsControllerProvider.notifier)
          .refreshLinkedFeed();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.snackSyncedGoogleDoc(result.flights.length),
            ),
          ),
        );
    } on GoogleFeedException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.snackSyncFailed('$e'))),
        );
    }
  }

  void _showCopyToast({
    required bool succeeded,
    required String successText,
    required String failureText,
  }) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: succeeded
              ? FlightyColors.surfaceElevated
              : FlightyColors.redContainer,
          content: Row(
            children: <Widget>[
              Icon(
                succeeded
                    ? Icons.check_circle_rounded
                    : Icons.error_outline_rounded,
                size: 18,
                color: succeeded ? FlightyColors.green : FlightyColors.red,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  succeeded ? successText : failureText,
                  style: TextStyle(color: FlightyColors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _showFallbackCopyDialog(String title, String payload) async {
    final l10n = context.l10n;
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: FlightyColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: FlightyColors.border),
          ),
          title: Text(title),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: SelectableText(
                payload,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: FlightyColors.textPrimary,
                ),
              ),
            ),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.actionDone),
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportJson() async {
    final json = ref.read(flightsControllerProvider.notifier).exportBackupJson();
    final ok = await ClipboardHelper.copyText(json);
    if (!mounted) return;
    final l10n = context.l10n;
    _showCopyToast(
      succeeded: ok,
      successText: l10n.snackCopiedJson,
      failureText: l10n.snackCopyFailed,
    );
    if (!ok) {
      await _showFallbackCopyDialog(l10n.menuExportJson, json);
    }
  }

  Future<void> _exportSql() async {
    final sql = ref.read(flightsControllerProvider.notifier).exportSqlDump();
    final ok = await ClipboardHelper.copyText(sql);
    if (!mounted) return;
    final l10n = context.l10n;
    _showCopyToast(
      succeeded: ok,
      successText: l10n.snackCopiedSql,
      failureText: l10n.snackCopyFailed,
    );
    if (!ok) {
      await _showFallbackCopyDialog(l10n.menuExportSql, sql);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(flightsControllerProvider);
    final cloudSync = ref.watch(syncControllerProvider);
    final liveActivity = ref.watch(liveActivityControllerProvider);
    final airportStatus = ref.watch(airportStatusControllerProvider);
    final selectedCard = ref.watch(selectedFlightCardStateProvider);
    final filteredCards = ref.watch(filteredFlightCardStatesProvider);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final isWide =
            constraints.maxWidth >= FlightsDashboardScreen.wideBreakpoint;
        final canPopNow =
            _activeTab == DashboardNavTab.flights && (isWide || !_isSheetExpanded);

        return PopScope(
          canPop: canPopNow,
          onPopInvokedWithResult: (bool didPop, Object? _) {
            if (!didPop) {
              if (_activeTab != DashboardNavTab.flights) {
                setState(() => _activeTab = DashboardNavTab.flights);
              } else if (!isWide) {
                _collapseSheetToMin();
              }
            }
          },
          child: Scaffold(
            body: _buildBody(
              context: context,
              constraints: constraints,
              isWide: isWide,
              dashboard: dashboard,
              cloudSync: cloudSync,
              liveActivity: liveActivity,
              airportStatus: airportStatus,
              selectedCard: selectedCard,
              filteredCards: filteredCards,
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveTabContent({
    required FlightsDashboardState dashboard,
    required FlightCardState? selectedCard,
    required List<FlightCardState> filteredCards,
    required ScrollController? scrollController,
    required bool isWide,
  }) {
    switch (_activeTab) {
      case DashboardNavTab.flights:
        return _DashboardListContent(
          dashboard: dashboard,
          selectedCard: selectedCard,
          filteredCards: filteredCards,
          scrollController: scrollController,
          bottomPadding: 96.0,
          onImport: _openImportSheet,
          onOpenBoardingPass: _openBoardingPassSheet,
          onAdd: _openAddSheet,
          onOpenWallet: _openWallet,
          onOpenYearInReview: (int year) =>
              _openYearInReviewSheet(initialYear: year),
          onSelectFlight: (Flight flight) {
            ref
                .read(flightsControllerProvider.notifier)
                .selectFlight(flight.id);
            if (!isWide) {
              _collapsePartiallyForMapView();
            }
          },
          onOpenDetails: _openDetailEditSheet,
          onOpenFlightIntel: _openFlightIntelligenceSheet,
        );
      case DashboardNavTab.passport:
        return PassportSheet(
          isEmbedded: true,
          scrollController: scrollController,
          bottomPadding: 96.0,
          onViewMatchingFlights: () =>
              setState(() => _activeTab = DashboardNavTab.flights),
          onOpenYearInReview: () => _openYearInReviewSheet(),
        );
      case DashboardNavTab.airports:
        return AirportsStatusView(
          scrollController: scrollController,
          bottomPadding: 96.0,
          onFilterAirport: (String iata) {
            final current = ref.read(flightsControllerProvider);
            if (!current.selectedAirports.contains(iata.toUpperCase())) {
              ref
                  .read(flightsControllerProvider.notifier)
                  .toggleAirportFilter(iata);
            }
            setState(() => _activeTab = DashboardNavTab.flights);
          },
        );
    }
  }

  Widget _buildBody({
    required BuildContext context,
    required BoxConstraints constraints,
    required bool isWide,
    required FlightsDashboardState dashboard,
    required CloudSyncState cloudSync,
    required LiveActivityState liveActivity,
    required AirportStatusState airportStatus,
    required FlightCardState? selectedCard,
    required List<FlightCardState> filteredCards,
  }) {
    final towerColor = airportStatus.headlineStatusLevel != null
        ? airportStatusColor(airportStatus.headlineStatusLevel)
        : null;

    final mapWidget = GreatCircleMapCanvas(
      allFlights: dashboard.scopedFlights,
      selectedCardState: selectedCard,
      totalMiles: dashboard.totalMiles,
      uniqueAirportCount: dashboard.uniqueAirportCount,
      uniqueCountryCount: dashboard.uniqueCountryCount,
      dateSliceLabel: dashboard.activeScopeBadge,
      bottomOverlayPadding: isWide ? 0.0 : constraints.maxHeight * 0.34,
      onOpenAirportsStatus: () => _selectNavTab(DashboardNavTab.airports),
    );

    final floatingNav = FloatingBottomNavBar(
      activeTab: _activeTab,
      onSelectTab: _selectNavTab,
      onOpenQuickSearch: _openQuickSearchSheet,
      airportsStatusDotColor: towerColor,
    );

    if (isWide) {
      return Row(
        children: <Widget>[
          SizedBox(
            width: 430,
            child: Container(
              decoration: BoxDecoration(
                color: FlightyColors.canvas,
                border: Border(
                  right: BorderSide(color: FlightyColors.border),
                ),
              ),
              child: SafeArea(
                child: Stack(
                  children: <Widget>[
                    Column(
                      children: <Widget>[
                        _PanelHeaderBar(
                          hasFlights: dashboard.hasFlights,
                          isMobileSheet: false,
                          hasLinkedFeed: dashboard.linkedFeedRef != null,
                          isSyncingFeed: dashboard.isSyncingFeed,
                          cloudSync: cloudSync,
                          isLiveActivityActive: liveActivity.isActive,
                          onOpenPassport: _openPassportSheet,
                          onOpenBoardingPass: _openBoardingPassSheet,
                          onOpenLiveActivity: _openLiveActivitySheet,
                          onOpenFlightIntel: _openFlightIntelligenceSheet,
                          onOpenCloudSync: _openCloudSyncSheet,
                          onOpenLanguage: _openLanguageSheet,
                          onOpenTheme: _openThemeSheet,
                          onRefreshFeed: _refreshLinkedFeed,
                          onImport: _openImportSheet,
                          onAdd: _openAddSheet,
                          onExportJson: _exportJson,
                          onExportSql: _exportSql,
                          onLoadDemo: () => ref
                              .read(flightsControllerProvider.notifier)
                              .loadDemoFlights(),
                          onClear: () => ref
                              .read(flightsControllerProvider.notifier)
                              .clearAllFlights(),
                        ),
                        Expanded(
                          child: _buildActiveTabContent(
                            dashboard: dashboard,
                            selectedCard: selectedCard,
                            filteredCards: filteredCards,
                            scrollController: null,
                            isWide: true,
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 12,
                      child: floatingNav,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(child: mapWidget),
        ],
      );
    }

    // Compact Mobile Spatial Split-Screen Canvas
    return Stack(
      children: <Widget>[
        // Full-bleed interactive world map behind the draggable sheet
        Positioned.fill(child: mapWidget),

        DraggableScrollableSheet(
          controller: _sheetController,
          initialChildSize: _midSheetSize,
          minChildSize: _minSheetSize,
          maxChildSize: _maxSheetSize,
          snap: true,
          snapSizes: const <double>[
            _minSheetSize,
            _midSheetSize,
            _maxSheetSize,
          ],
          builder: (
            BuildContext context,
            ScrollController scrollController,
          ) {
            return Container(
              decoration: BoxDecoration(
                color: FlightyColors.canvas,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
                border: Border(
                  top: BorderSide(color: FlightyColors.border),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 20,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: Column(
                children: <Widget>[
                  // Pinned Handle + Header: always draggable regardless
                  // of inner list scroll position!
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragUpdate: (details) => _onHandleDragUpdate(
                      details,
                      constraints.maxHeight,
                    ),
                    onVerticalDragEnd: _onHandleDragEnd,
                    onTap: _toggleSheetPeek,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const SizedBox(height: 10),
                        Container(
                          width: 46,
                          height: 5,
                          decoration: BoxDecoration(
                            color:
                                FlightyColors.textMuted.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: 4),
                        _PanelHeaderBar(
                          hasFlights: dashboard.hasFlights,
                          isMobileSheet: true,
                          hasLinkedFeed: dashboard.linkedFeedRef != null,
                          isSyncingFeed: dashboard.isSyncingFeed,
                          cloudSync: cloudSync,
                          isLiveActivityActive: liveActivity.isActive,
                          onOpenPassport: _openPassportSheet,
                          onOpenBoardingPass: _openBoardingPassSheet,
                          onOpenLiveActivity: _openLiveActivitySheet,
                          onOpenFlightIntel: _openFlightIntelligenceSheet,
                          onOpenCloudSync: _openCloudSyncSheet,
                          onOpenLanguage: _openLanguageSheet,
                          onOpenTheme: _openThemeSheet,
                          onRefreshFeed: _refreshLinkedFeed,
                          onTogglePeek: _toggleSheetPeek,
                          onImport: _openImportSheet,
                          onAdd: _openAddSheet,
                          onExportJson: _exportJson,
                          onExportSql: _exportSql,
                          onLoadDemo: () => ref
                              .read(flightsControllerProvider.notifier)
                              .loadDemoFlights(),
                          onClear: () => ref
                              .read(flightsControllerProvider.notifier)
                              .clearAllFlights(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: _buildActiveTabContent(
                      dashboard: dashboard,
                      selectedCard: selectedCard,
                      filteredCards: filteredCards,
                      scrollController: scrollController,
                      isWide: false,
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        // Floating Bottom Glass Nav Pill + Quick Search Button (M18)
        Positioned(
          left: 14,
          right: 14,
          bottom: 12,
          child: SafeArea(
            top: false,
            child: floatingNav,
          ),
        ),
      ],
    );
  }
}

class _PanelHeaderBar extends StatelessWidget {
  const _PanelHeaderBar({
    required this.hasFlights,
    required this.isMobileSheet,
    required this.cloudSync,
    required this.isLiveActivityActive,
    required this.onOpenPassport,
    required this.onOpenBoardingPass,
    required this.onOpenLiveActivity,
    required this.onOpenFlightIntel,
    required this.onOpenCloudSync,
    required this.onOpenLanguage,
    required this.onOpenTheme,
    required this.onImport,
    required this.onAdd,
    required this.onExportJson,
    required this.onExportSql,
    required this.onLoadDemo,
    required this.onClear,
    this.hasLinkedFeed = false,
    this.isSyncingFeed = false,
    this.onRefreshFeed,
    this.onTogglePeek,
  });

  final bool hasFlights;
  final bool isMobileSheet;
  final CloudSyncState cloudSync;
  final bool isLiveActivityActive;
  final VoidCallback onOpenPassport;
  final VoidCallback onOpenBoardingPass;
  final VoidCallback onOpenLiveActivity;
  final VoidCallback onOpenFlightIntel;
  final VoidCallback onOpenCloudSync;
  final VoidCallback onOpenLanguage;
  final VoidCallback onOpenTheme;
  final bool hasLinkedFeed;
  final bool isSyncingFeed;
  final VoidCallback onImport;
  final VoidCallback onAdd;
  final VoidCallback onExportJson;
  final VoidCallback onExportSql;
  final VoidCallback onLoadDemo;
  final VoidCallback onClear;
  final VoidCallback? onRefreshFeed;
  final VoidCallback? onTogglePeek;

  Widget _buildCloudSyncIcon() {
    if (cloudSync.isBusy) {
      return const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (!cloudSync.isEnabled) {
      return Icon(
        Icons.cloud_off_rounded,
        size: 20,
        color: FlightyColors.textMuted,
      );
    }
    switch (cloudSync.status.state) {
      case SyncState.synced:
        return Icon(
          Icons.cloud_done_rounded,
          size: 20,
          color: FlightyColors.green,
        );
      case SyncState.offline:
      case SyncState.conflict:
        return Icon(
          Icons.cloud_off_rounded,
          size: 20,
          color: FlightyColors.amber,
        );
      case SyncState.error:
        return Icon(
          Icons.cloud_off_rounded,
          size: 20,
          color: FlightyColors.red,
        );
      case SyncState.idle:
      case SyncState.authenticating:
      case SyncState.syncing:
        return Icon(
          Icons.cloud_queue_rounded,
          size: 20,
          color: FlightyColors.accent,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 6),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.flight_takeoff_rounded,
            color: FlightyColors.accent,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.appTitle,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: FlightyColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (hasFlights)
            IconButton(
              tooltip: l10n.tooltipPassport,
              onPressed: onOpenPassport,
              icon: Icon(
                Icons.menu_book_rounded,
                size: 20,
                color: FlightyColors.amber,
              ),
            ),
          IconButton(
            tooltip: cloudSync.isEnabled
                ? l10n.tooltipCloudSyncStatus(cloudSync.status.state.name)
                : l10n.tooltipCloudSyncOff,
            onPressed: onOpenCloudSync,
            icon: _buildCloudSyncIcon(),
          ),
          if (hasLinkedFeed && onRefreshFeed != null)
            IconButton(
              tooltip: l10n.tooltipRefreshFeed,
              onPressed: isSyncingFeed ? null : onRefreshFeed,
              icon: isSyncingFeed
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.sync_rounded,
                      size: 20,
                      color: FlightyColors.green,
                    ),
            ),
          if (isMobileSheet && onTogglePeek != null)
            IconButton(
              tooltip: l10n.tooltipToggleMap,
              onPressed: onTogglePeek,
              icon: const Icon(Icons.map_outlined, size: 20),
            ),
          IconButton(
            tooltip: l10n.tooltipImport,
            onPressed: onImport,
            icon: const Icon(Icons.upload_file_rounded, size: 20),
          ),
          IconButton(
            tooltip: l10n.tooltipAddFlight,
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
          ),
          if (!hasFlights) ...<Widget>[
            IconButton(
              tooltip: l10n.tooltipTheme,
              onPressed: onOpenTheme,
              icon: Icon(
                FlightyColors.isDark
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                size: 20,
              ),
            ),
            IconButton(
              tooltip: l10n.tooltipLanguage,
              onPressed: onOpenLanguage,
              icon: const Icon(Icons.translate_rounded, size: 20),
            ),
          ],
          if (hasFlights)
            PopupMenuButton<String>(
              tooltip: l10n.tooltipDataOptions,
              icon: Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: isLiveActivityActive ? FlightyColors.green : null,
              ),
              onSelected: (String value) {
                if (value == 'passport') {
                  onOpenPassport();
                } else if (value == 'boarding_pass') {
                  onOpenBoardingPass();
                } else if (value == 'flight_intel') {
                  onOpenFlightIntel();
                } else if (value == 'live_activity') {
                  onOpenLiveActivity();
                } else if (value == 'cloud_sync') {
                  onOpenCloudSync();
                } else if (value == 'theme') {
                  onOpenTheme();
                } else if (value == 'language') {
                  onOpenLanguage();
                } else if (value == 'export_json') {
                  onExportJson();
                } else if (value == 'export_sql') {
                  onExportSql();
                } else if (value == 'demo') {
                  onLoadDemo();
                } else if (value == 'clear') {
                  onClear();
                }
              },
              itemBuilder: (_) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'boarding_pass',
                  child: Text(l10n.menuBoardingPass),
                ),
                PopupMenuItem<String>(
                  value: 'passport',
                  child: Text(l10n.menuPassport),
                ),
                PopupMenuItem<String>(
                  value: 'flight_intel',
                  child: Text(l10n.menuFlightIntel),
                ),
                PopupMenuItem<String>(
                  value: 'live_activity',
                  child: Text(l10n.menuLiveActivity),
                ),
                PopupMenuItem<String>(
                  value: 'cloud_sync',
                  child: Text(l10n.menuCloudSync),
                ),
                PopupMenuItem<String>(
                  value: 'theme',
                  child: Text(l10n.menuTheme),
                ),
                PopupMenuItem<String>(
                  value: 'language',
                  child: Text(l10n.menuLanguage),
                ),
                PopupMenuItem<String>(
                  value: 'export_json',
                  child: Text(l10n.menuExportJson),
                ),
                PopupMenuItem<String>(
                  value: 'export_sql',
                  child: Text(l10n.menuExportSql),
                ),
                PopupMenuItem<String>(
                  value: 'demo',
                  child: Text(l10n.menuLoadDemo),
                ),
                PopupMenuItem<String>(
                  value: 'clear',
                  child: Text(l10n.menuClearAll),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DashboardListContent extends ConsumerWidget {
  const _DashboardListContent({
    required this.dashboard,
    required this.selectedCard,
    required this.filteredCards,
    required this.scrollController,
    required this.onImport,
    required this.onOpenBoardingPass,
    required this.onAdd,
    required this.onOpenWallet,
    required this.onOpenYearInReview,
    required this.onSelectFlight,
    required this.onOpenDetails,
    required this.onOpenFlightIntel,
    this.bottomPadding = 28.0,
  });

  final FlightsDashboardState dashboard;
  final FlightCardState? selectedCard;
  final List<FlightCardState> filteredCards;
  final ScrollController? scrollController;
  final VoidCallback onImport;
  final VoidCallback onOpenBoardingPass;
  final VoidCallback onAdd;
  final VoidCallback onOpenWallet;
  final ValueChanged<int> onOpenYearInReview;
  final ValueChanged<Flight> onSelectFlight;
  final ValueChanged<Flight> onOpenDetails;
  final VoidCallback onOpenFlightIntel;
  final double bottomPadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(flightsControllerProvider.notifier);

    return CustomScrollView(
      controller: scrollController,
      cacheExtent: 600,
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
                // Empty State Onboarding (Zero Baked Personal Data)
                if (!dashboard.hasFlights) ...<Widget>[
                  _EmptyBoardCard(
                    onImportTap: onImport,
                    onBoardingPassTap: onOpenBoardingPass,
                    onAddTap: onAdd,
                    onLoadDemoTap: controller.loadDemoFlights,
                  ),
                ] else ...<Widget>[
                  if (dashboard.isDemoData)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: FlightyColors.amberContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: FlightyColors.amber.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.science_outlined,
                              size: 15,
                              color: FlightyColors.amber,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.demoBannerText,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: FlightyColors.textPrimary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: onImport,
                              child: Text(l10n.demoBannerImport),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Collapsible Year-in-Review Passport Banner (M17)
                  YearInReviewBanner(
                    onOpenYearInReview: onOpenYearInReview,
                  ),
                  const SizedBox(height: 10),

                  // Unified Filter Bar (Time dialog, Airports dialog, active routes,
                  // All/Upcoming/Logbook tabs, and Clear All in one sleek row)
                  const UnifiedFilterBar(),

                  const SizedBox(height: 14),

                  // Hero Active FlightCard (tapping edit icon or card opens full details/edit)
                  if (selectedCard != null)
                    RepaintBoundary(
                      child: InkWell(
                        onTap: () => onOpenDetails(selectedCard!.flight),
                        borderRadius: BorderRadius.circular(22),
                        child: FlightCard(
                          cardState: selectedCard!,
                          onEditTap: () => onOpenDetails(selectedCard!.flight),
                          onOpenWalletTap: onOpenWallet,
                          onActionTap: () {
                            if (selectedCard!.phase ==
                                FlightPhase.tripCompleted) {
                              controller.archiveSelectedFlight();
                            } else {
                              onOpenDetails(selectedCard!.flight);
                            }
                          },
                        ),
                      ),
                    )
                  else if (dashboard.hasAnyFilter)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: FlightyColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: FlightyColors.border),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            dashboard.hasSpatialFilter
                                ? l10n.noFlightsMatchingFilters
                                : l10n.noFlightsInDateRange,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: FlightyColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: dashboard.hasSpatialFilter
                                ? controller.clearAllFilters
                                : controller.clearDateRange,
                            icon: const Icon(Icons.restart_alt_rounded, size: 16),
                            label: Text(
                              dashboard.hasSpatialFilter
                                  ? l10n.resetAllFilters
                                  : l10n.resetToAllTime,
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (selectedCard != null) ...<Widget>[
                    const SizedBox(height: 10),
                    _LiveWeatherIntelBar(
                      flight: selectedCard!.flight,
                      onTap: onOpenFlightIntel,
                    ),
                    const SizedBox(height: 12),

                    // Interactive 15-State Smart Simulator Bar
                    PhaseSimulatorBar(
                      selectedPhase: dashboard.simulatedPhase,
                      onPhaseSelected: controller.setSimulatedPhase,
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Compact Flight Counter Header
                  Row(
                    children: <Widget>[
                      Text(
                        l10n.flightsShownCount(filteredCards.length),
                        style: FlightyTextStyles.monoCaption,
                      ),
                      if (dashboard.activeScopeBadge != null) ...<Widget>[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            dashboard.activeScopeBadge!,
                            style: FlightyTextStyles.monoCaption.copyWith(
                              color: FlightyColors.accent,
                            ),
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 10),

                  if (filteredCards.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: FlightyColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: FlightyColors.borderSubtle),
                      ),
                      child: Text(
                        l10n.noFlightsInFilterView,
                        style: TextStyle(color: FlightyColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        if (dashboard.hasFlights && filteredCards.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding),
            sliver: SliverList.builder(
              itemCount: filteredCards.length,
              itemBuilder: (BuildContext context, int index) {
                final item = filteredCards[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: RepaintBoundary(
                    child: _CompactFlightRow(
                      cardState: item,
                      isSelected: item.flight.id == dashboard.selectedFlight?.id,
                      onTap: () {
                        if (item.flight.id == dashboard.selectedFlight?.id) {
                          onOpenDetails(item.flight);
                        } else {
                          onSelectFlight(item.flight);
                        }
                      },
                      onDetailsTap: () => onOpenDetails(item.flight),
                    ),
                  ),
                );
              },
            ),
          )
        else
          SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
      ],
    );
  }
}

class _EmptyBoardCard extends StatelessWidget {
  const _EmptyBoardCard({
    required this.onImportTap,
    required this.onBoardingPassTap,
    required this.onAddTap,
    required this.onLoadDemoTap,
  });

  final VoidCallback onImportTap;
  final VoidCallback onBoardingPassTap;
  final VoidCallback onAddTap;
  final VoidCallback onLoadDemoTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FlightyColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: FlightyColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.emptyEyebrow,
            style: FlightyTextStyles.monoCaption,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.emptyTitle,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: FlightyColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.emptyBody,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: FlightyColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: onImportTap,
            icon: const Icon(Icons.upload_file_rounded, size: 18),
            label: Text(l10n.emptyCtaImport),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onBoardingPassTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: FlightyColors.textPrimary,
                    side: BorderSide(color: FlightyColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  icon: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 16,
                    color: FlightyColors.accent,
                  ),
                  label: Text(
                    l10n.boardingPassTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onAddTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: FlightyColors.textPrimary,
                    side: BorderSide(color: FlightyColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(
                    l10n.emptyCtaAdd,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: onLoadDemoTap,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.play_circle_outline_rounded, size: 17),
            label: Text(l10n.emptyCtaDemo),
          ),
        ],
      ),
    );
  }
}

class _CompactFlightRow extends StatelessWidget {
  const _CompactFlightRow({
    required this.cardState,
    required this.isSelected,
    required this.onTap,
    required this.onDetailsTap,
  });

  final FlightCardState cardState;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onDetailsTap;

  @override
  Widget build(BuildContext context) {
    final flight = cardState.flight;
    final dateStr = DateFormat('MMM yyyy').format(
      flight.schedule.scheduledDeparture.toUtc(),
    );
    final comment =
        flight.passenger?.notes ?? flight.status.disruptionDetails;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: isSelected
              ? FlightyColors.surfaceElevated
              : FlightyColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? FlightyColors.accent : FlightyColors.borderSubtle,
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              flight.routeLabel,
                              style: FlightyTextStyles.iataCodeCompact,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            flight.airlineCode == 'LOG'
                                ? dateStr.toUpperCase()
                                : flight.designator,
                            style: FlightyTextStyles.monoCaption,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${flight.origin.city} → ${flight.destination.city} · ${cardState.totalDistanceMiles.round()} mi',
                        style: TextStyle(
                          fontSize: 12,
                          color: FlightyColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                StatusPill(
                  label: cardState.pillLabel,
                  severity: cardState.severity,
                  isLive: cardState.isLivePulse,
                  compact: true,
                ),
                IconButton(
                  tooltip: 'Details, Edit & Delete',
                  onPressed: onDetailsTap,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: FlightyColors.textSecondary,
                  ),
                ),
              ],
            ),
            if (comment != null && comment.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: FlightyColors.canvas.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: FlightyColors.borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 12,
                      color: FlightyColors.amber,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        comment,
                        style: TextStyle(
                          fontSize: 11,
                          color: FlightyColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LiveWeatherIntelBar extends ConsumerWidget {
  const _LiveWeatherIntelBar({
    required this.flight,
    required this.onTap,
  });

  final Flight flight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final intel = ref.watch(flightIntelligenceControllerProvider);
    final weather = intel.weatherFor(flight);
    final loading = intel.isLoadingWeatherFor(flight);

    final summary = weather != null
        ? '${weather.origin.iataCode} ${weather.origin.temperatureC.round()}°C ${weather.origin.conditionLabel}  →  ${weather.destination.iataCode} ${weather.destination.temperatureC.round()}°C ${weather.destination.conditionLabel}'
        : (loading ? l10n.intelLoadingWeather : l10n.menuFlightIntel);

    return Material(
      color: FlightyColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: FlightyColors.borderSubtle),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.radar_rounded,
                size: 15,
                color: FlightyColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  summary,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: FlightyColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: FlightyColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
