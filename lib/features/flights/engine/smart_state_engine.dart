import '../../../core/math/geo_point.dart';
import '../../../core/math/great_circle_engine.dart';
import '../../../domain/models/models.dart';

/// A single cell in the 3-column Airport Departure Board telemetry strip.
class TelemetryCellData {
  const TelemetryCellData({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;
}

/// Complete presentation model produced by [SmartStateEngine] for rendering
/// a context-aware [FlightCard] and map telemetry across all 15 smart states.
class FlightCardState {
  const FlightCardState({
    required this.flight,
    required this.phase,
    required this.severity,
    required this.pillLabel,
    required this.primaryCell,
    required this.secondaryCell,
    required this.tertiaryCell,
    required this.progressFraction,
    required this.adaptationSummary,
    required this.totalDistanceMiles,
    this.telemetry,
    this.actionLabel,
    this.isLivePulse = false,
  });

  final Flight flight;
  final FlightPhase phase;
  final StatusSeverity severity;
  final String pillLabel;
  final TelemetryCellData primaryCell;
  final TelemetryCellData secondaryCell;
  final TelemetryCellData tertiaryCell;
  final double progressFraction;
  final String adaptationSummary;
  final double totalDistanceMiles;
  final Telemetry? telemetry;
  final String? actionLabel;
  final bool isLivePulse;
}

/// Pure-Dart 15-state behavioral engine that computes a flight's operational
/// phase, status severity, departure-board telemetry cells, and offline
/// dead-reckoning telemetry.
class SmartStateEngine {
  const SmartStateEngine({
    this.greatCircle = const GreatCircleEngine(),
  });

  final GreatCircleEngine greatCircle;

  /// Evaluates [flight] at [nowUtc]. Pass [phaseOverride] to force-simulate any
  /// of the 15 smart states interactively.
  FlightCardState evaluate({
    required Flight flight,
    required DateTime nowUtc,
    FlightPhase? phaseOverride,
  }) {
    final now = nowUtc.toUtc();
    final totalDistance =
        (flight.distanceMiles != null && flight.distanceMiles! > 0)
            ? flight.distanceMiles!
            : greatCircle.distanceMiles(
                GeoPoint.fromAirport(flight.origin),
                GeoPoint.fromAirport(flight.destination),
              );

    final computedPhase = phaseOverride ?? _resolvePhase(flight, now);
    final telemetry = _resolveTelemetry(
      flight: flight,
      phase: computedPhase,
      nowUtc: now,
      isSimulated: phaseOverride != null,
    );

    final progress = _resolveProgress(
      phase: computedPhase,
      telemetry: telemetry,
    );

    return _buildCardState(
      flight: flight,
      phase: computedPhase,
      nowUtc: now,
      totalDistanceMiles: totalDistance,
      telemetry: telemetry,
      progressFraction: progress,
    );
  }

  FlightPhase _resolvePhase(Flight flight, DateTime nowUtc) {
    final status = flight.status;
    final dep = flight.schedule.effectiveDeparture.toUtc();
    final arr = flight.schedule.effectiveArrival.toUtc();
    final delayMins = status.delayMinutes != 0
        ? status.delayMinutes
        : flight.schedule.departureDelayMinutes;

    // 15. Disruption overrides pre-departure phases when severe/canceled.
    if (status.isCanceled ||
        status.isDiverted ||
        (delayMins >= 45 && nowUtc.isBefore(dep))) {
      return FlightPhase.delayOrCancellation;
    }

    // Post-flight phases (11–14).
    if (flight.isArchived) {
      return FlightPhase.tripCompleted;
    }
    if (!nowUtc.isBefore(arr)) {
      final minsSinceLanding = nowUtc.difference(arr).inMinutes;
      if (minsSinceLanding <= 15) {
        return FlightPhase.landedAndTaxiToGate;
      }
      if (flight.connection != null && minsSinceLanding <= 45) {
        return FlightPhase.connectionAssistant;
      }
      if (minsSinceLanding <= 50) {
        return FlightPhase.baggageClaim;
      }
      return FlightPhase.tripCompleted;
    }

    // Airborne phases (8–10).
    if (!nowUtc.isBefore(dep) && nowUtc.isBefore(arr)) {
      final totalSec = arr.difference(dep).inSeconds;
      final elapsedSec = nowUtc.difference(dep).inSeconds;
      final progress =
          totalSec > 0 ? (elapsedSec / totalSec).clamp(0.0, 1.0) : 0.5;
      if (progress < 0.12) return FlightPhase.airborneClimb;
      if (progress > 0.85) return FlightPhase.descentAndApproach;
      return FlightPhase.inFlightCruising;
    }

    // Pre-departure & airport phases (1–7).
    final minsToDep = dep.difference(nowUtc).inMinutes;
    if (minsToDep <= 15) return FlightPhase.taxiingAndDeparture;
    if (minsToDep <= 45) return FlightPhase.boardingActive;
    if (minsToDep <= 90) return FlightPhase.atGate;
    if (minsToDep <= 240) return FlightPhase.inboundAircraftTracking;
    if (minsToDep <= 360) return FlightPhase.headToAirport;
    if (minsToDep <= 1440) return FlightPhase.checkInWindow;
    return FlightPhase.farOut;
  }

  Telemetry? _resolveTelemetry({
    required Flight flight,
    required FlightPhase phase,
    required DateTime nowUtc,
    required bool isSimulated,
  }) {
    final dep = flight.schedule.effectiveDeparture.toUtc();
    final arr = flight.schedule.effectiveArrival.toUtc();
    final duration = arr.difference(dep);

    if (isSimulated) {
      switch (phase) {
        case FlightPhase.airborneClimb:
          return greatCircle.estimateDeadReckoningTelemetry(
            flight: flight,
            atUtc: dep.add(Duration(seconds: (duration.inSeconds * 0.06).round())),
          );
        case FlightPhase.inFlightCruising:
          return greatCircle.estimateDeadReckoningTelemetry(
            flight: flight,
            atUtc: dep.add(Duration(seconds: (duration.inSeconds * 0.54).round())),
          );
        case FlightPhase.descentAndApproach:
          return greatCircle.estimateDeadReckoningTelemetry(
            flight: flight,
            atUtc: dep.add(Duration(seconds: (duration.inSeconds * 0.92).round())),
          );
        case FlightPhase.landedAndTaxiToGate:
        case FlightPhase.connectionAssistant:
        case FlightPhase.baggageClaim:
        case FlightPhase.tripCompleted:
          return greatCircle.estimateDeadReckoningTelemetry(
            flight: flight,
            atUtc: arr,
          );
        default:
          return greatCircle.estimateDeadReckoningTelemetry(
            flight: flight,
            atUtc: dep,
          );
      }
    }

    if (flight.telemetry != null) return flight.telemetry;

    if (phase.category == PhaseCategory.airborne ||
        phase.category == PhaseCategory.postFlight) {
      return greatCircle.estimateDeadReckoningTelemetry(
        flight: flight,
        atUtc: nowUtc,
      );
    }
    return null;
  }

  double _resolveProgress({
    required FlightPhase phase,
    required Telemetry? telemetry,
  }) {
    if (phase.category == PhaseCategory.postFlight) return 1.0;
    if (phase.category == PhaseCategory.airborne) {
      return (telemetry?.progressFraction ?? 0.5).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  FlightCardState _buildCardState({
    required Flight flight,
    required FlightPhase phase,
    required DateTime nowUtc,
    required double totalDistanceMiles,
    required Telemetry? telemetry,
    required double progressFraction,
  }) {
    final logistics = flight.logistics;
    final depGate = logistics.departureGate ?? 'TBD';
    final depTerm = logistics.departureTerminal ?? 'Main';
    final arrGate = logistics.arrivalGate ?? 'TBD';
    final arrTerm = logistics.arrivalTerminal ?? 'Main';
    final delayMins = flight.status.delayMinutes != 0
        ? flight.status.delayMinutes
        : flight.schedule.departureDelayMinutes;

    switch (phase) {
      case FlightPhase.farOut:
        final days =
            flight.schedule.effectiveDeparture.difference(nowUtc).inDays;
        final daysLabel = days > 0 ? 'In $days Days' : 'In 3 Days';
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.warning,
          pillLabel: 'Scheduled',
          primaryCell: const TelemetryCellData(label: 'GATE / TERM', value: 'TBD'),
          secondaryCell: TelemetryCellData(
            label: 'DEPARTURE',
            value: daysLabel,
            highlight: true,
          ),
          tertiaryCell: TelemetryCellData(
            label: 'WEATHER',
            value: flight.routeWeatherSummary ?? 'Clear',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
        );

      case FlightPhase.checkInWindow:
        final countdown = _formatCountdown(
          flight.schedule.effectiveDeparture.difference(nowUtc),
          fallback: '23h 45m left',
        );
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'Check-In Open',
          primaryCell: TelemetryCellData(label: 'TERMINAL', value: depTerm),
          secondaryCell: TelemetryCellData(
            label: 'CHECK-IN',
            value: countdown,
            highlight: true,
          ),
          tertiaryCell: TelemetryCellData(
            label: 'SEAT',
            value: flight.passenger?.seatNumber ?? 'Select Seat',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          actionLabel: 'Open Airline Check-In',
          isLivePulse: true,
        );

      case FlightPhase.headToAirport:
        final drive = logistics.airportDriveMinutes ?? 42;
        final tsa = logistics.tsaWaitMinutes ?? 18;
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'On-Time',
          primaryCell: TelemetryCellData(label: 'TERMINAL', value: depTerm),
          secondaryCell: TelemetryCellData(
            label: 'DRIVE ETA',
            value: '$drive mins',
            highlight: true,
          ),
          tertiaryCell: TelemetryCellData(label: 'TSA WAIT', value: '$tsa mins'),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          actionLabel: 'Directions to $depTerm',
        );

      case FlightPhase.inboundAircraftTracking:
        final inbound = flight.inboundAircraft;
        final tail =
            inbound?.tailNumber ?? flight.aircraft?.tailNumber ?? 'N784BA';
        final away = inbound?.minutesAway ?? 45;
        final risk = flight.status.delayRiskPercent ?? 12;
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.warning,
          pillLabel: 'Inbound En Route',
          primaryCell: TelemetryCellData(label: 'GATE', value: depGate),
          secondaryCell: TelemetryCellData(
            label: 'INBOUND TAIL',
            value: '$tail · ${away}m',
            highlight: true,
          ),
          tertiaryCell: TelemetryCellData(
            label: 'DELAY RISK',
            value: '$risk% Low',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          isLivePulse: true,
        );

      case FlightPhase.atGate:
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'Gate Assigned',
          primaryCell: TelemetryCellData(
            label: 'GATE',
            value: 'Gate $depGate',
            highlight: true,
          ),
          secondaryCell: TelemetryCellData(
            label: 'BOARDING',
            value: _formatBoardingCountdown(flight, nowUtc),
          ),
          tertiaryCell: TelemetryCellData(
            label: 'GROUP',
            value: logistics.boardingZone ?? 'Zone 2',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
        );

      case FlightPhase.boardingActive:
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'Boarding Now',
          primaryCell: TelemetryCellData(
            label: 'GATE',
            value: 'Gate $depGate',
            highlight: true,
          ),
          secondaryCell: const TelemetryCellData(
            label: 'DOORS CLOSE',
            value: 'Ends in 12m',
            highlight: true,
          ),
          tertiaryCell: TelemetryCellData(
            label: 'BOARDING',
            value: logistics.boardingZone ?? 'Group 2',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          actionLabel: 'Show Boarding Pass Barcode',
          isLivePulse: true,
        );

      case FlightPhase.taxiingAndDeparture:
        final queue = telemetry?.runwayQueuePosition ?? 3;
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'Taxiing',
          primaryCell: TelemetryCellData(
            label: 'PUSHBACK',
            value: _formatUtcHm(flight.schedule.effectiveDeparture),
          ),
          secondaryCell: TelemetryCellData(
            label: 'RUNWAY QUEUE',
            value: 'Queue #$queue',
            highlight: true,
          ),
          tertiaryCell: const TelemetryCellData(
            label: 'EST TAKEOFF',
            value: 'In 8m',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          isLivePulse: true,
        );

      case FlightPhase.airborneClimb:
        final alt = (telemetry?.altitudeFt ?? 18500).round();
        final spd = (telemetry?.groundSpeedMph ?? 420).round();
        final targetFl =
            ((flight.aircraft?.cruiseAltitudeFt ?? 38000) / 100).round();
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'In-Flight',
          primaryCell: TelemetryCellData(
            label: 'ALTITUDE',
            value: '${_formatNumber(alt)} ft',
          ),
          secondaryCell: TelemetryCellData(
            label: 'GROUNDSPEED',
            value: '$spd mph',
            highlight: true,
          ),
          tertiaryCell: TelemetryCellData(
            label: 'CLIMB',
            value: 'To FL$targetFl',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          isLivePulse: true,
        );

      case FlightPhase.inFlightCruising:
        final alt = (telemetry?.altitudeFt ?? 38000).round();
        final etaMins = telemetry?.estimatedTimeRemainingMinutes ?? 260;
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'In-Flight',
          primaryCell: TelemetryCellData(
            label: 'CRUISE ALT',
            value: '${_formatNumber(alt)} ft',
          ),
          secondaryCell: TelemetryCellData(
            label: 'TIME LEFT',
            value: _formatDurationMinutes(etaMins),
            highlight: true,
          ),
          tertiaryCell: TelemetryCellData(
            label: 'NAVIGATION',
            value: (telemetry?.isDeadReckoning ?? true)
                ? 'Dead-Reckoning'
                : 'Live ADS-B',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          isLivePulse: true,
        );

      case FlightPhase.descentAndApproach:
        final alt = (telemetry?.altitudeFt ?? 12000).round();
        final etaMins = telemetry?.estimatedTimeRemainingMinutes ?? 18;
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'Descending',
          primaryCell: TelemetryCellData(
            label: 'ALTITUDE',
            value: '${_formatNumber(alt)} ft',
          ),
          secondaryCell: TelemetryCellData(
            label: 'TOUCHDOWN',
            value: 'Land in ${etaMins}m',
            highlight: true,
          ),
          tertiaryCell: TelemetryCellData(
            label: '${flight.destination.iataCode} WX',
            value: flight.destinationWeatherSummary ?? '14°C Clear',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          isLivePulse: true,
        );

      case FlightPhase.landedAndTaxiToGate:
        final score = delayMins <= 0 ? 'On-Time' : '+${delayMins}m';
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'Landed',
          primaryCell: TelemetryCellData(
            label: 'ARR GATE',
            value: 'Gate $arrGate',
            highlight: true,
          ),
          secondaryCell: TelemetryCellData(label: 'SCORE', value: score),
          tertiaryCell: TelemetryCellData(label: 'TERMINAL', value: arrTerm),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
        );

      case FlightPhase.connectionAssistant:
        final conn = flight.connection;
        final connGate = conn?.departureGate ?? '22B';
        final connTerm = conn?.departureTerminal ?? 'T3';
        final minsToBoard = conn?.minutesToBoarding ?? 38;
        final walkMins = conn?.walkTimeMinutes ?? 14;
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.critical,
          pillLabel: 'Tight Connection',
          primaryCell: TelemetryCellData(
            label: 'NEXT GATE',
            value: '$connGate ($connTerm)',
            highlight: true,
          ),
          secondaryCell: TelemetryCellData(
            label: 'TO BOARDING',
            value: '${minsToBoard}m left',
            highlight: true,
          ),
          tertiaryCell: TelemetryCellData(
            label: 'WALK TIME',
            value: '$walkMins min walk',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          actionLabel:
              'Transfer to ${conn?.connectingFlightDesignator ?? 'Next Flight'}',
          isLivePulse: true,
        );

      case FlightPhase.baggageClaim:
        final belt = logistics.baggageCarousel ?? 'Belt 8';
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.onTime,
          pillLabel: 'Baggage Ready',
          primaryCell: TelemetryCellData(
            label: 'CAROUSEL',
            value: belt,
            highlight: true,
          ),
          secondaryCell: const TelemetryCellData(
            label: 'STATUS',
            value: 'Bags Arriving',
          ),
          tertiaryCell: TelemetryCellData(label: 'CLAIM HALL', value: arrTerm),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
        );

      case FlightPhase.tripCompleted:
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.warning,
          pillLabel: 'Arrived',
          primaryCell: TelemetryCellData(
            label: 'DISTANCE',
            value: '${_formatNumber(totalDistanceMiles.round())} mi',
            highlight: true,
          ),
          secondaryCell: TelemetryCellData(
            label: 'PASSPORT',
            value: flight.isArchived ? 'Logged' : 'Ready to Log',
          ),
          tertiaryCell: TelemetryCellData(
            label: 'AIRCRAFT',
            value: flight.aircraft?.icaoTypeCode ??
                flight.aircraft?.model ??
                'Jet',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          actionLabel: flight.isArchived ? null : 'Log Flight to Passport',
        );

      case FlightPhase.delayOrCancellation:
        final effectiveDelay = delayMins > 0 ? delayMins : 105;
        final pill = flight.status.isCanceled
            ? 'Canceled'
            : 'Delayed ${_formatDurationMinutes(effectiveDelay, includeLeft: false)}';
        final reason = flight.status.disruptionReason != DisruptionReason.none
            ? flight.status.disruptionReason.label
            : DisruptionReason.atcFlowControl.label;
        return FlightCardState(
          flight: flight,
          phase: phase,
          severity: StatusSeverity.critical,
          pillLabel: pill,
          primaryCell: TelemetryCellData(
            label: 'NEW EST DEP',
            value: _formatUtcHm(
              flight.schedule.scheduledDeparture
                  .add(Duration(minutes: effectiveDelay)),
            ),
            highlight: true,
          ),
          secondaryCell: TelemetryCellData(label: 'CAUSE', value: reason),
          tertiaryCell: TelemetryCellData(
            label: 'OPTIONS',
            value: flight.status.rebookingAvailable
                ? 'Rebook Ready'
                : 'Rights Check',
          ),
          progressFraction: progressFraction,
          adaptationSummary: phase.uiAdaptationHint,
          totalDistanceMiles: totalDistanceMiles,
          telemetry: telemetry,
          actionLabel: 'View Rebooking & Rights Checklist',
          isLivePulse: true,
        );
    }
  }

  String _formatBoardingCountdown(Flight flight, DateTime nowUtc) {
    final starts = flight.logistics.boardingStartsAt;
    if (starts != null && starts.isAfter(nowUtc)) {
      final mins = starts.difference(nowUtc).inMinutes;
      return 'In ${mins}m';
    }
    return 'Boarding in 25m';
  }

  String _formatCountdown(Duration d, {required String fallback}) {
    if (d.isNegative) return fallback;
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60);
    if (hours >= 24) {
      return 'In ${d.inDays}d ${hours.remainder(24)}h';
    }
    return '${hours}h ${mins.toString().padLeft(2, '0')}m left';
  }

  String _formatDurationMinutes(int totalMinutes, {bool includeLeft = true}) {
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    final suffix = includeLeft ? ' left' : '';
    if (hours <= 0) return '${mins}m$suffix';
    return '${hours}h ${mins}m$suffix';
  }

  String _formatUtcHm(DateTime dt) {
    final u = dt.toUtc();
    return '${u.hour.toString().padLeft(2, '0')}:${u.minute.toString().padLeft(2, '0')}Z';
  }

  String _formatNumber(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final remaining = s.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buf.write(',');
      }
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
