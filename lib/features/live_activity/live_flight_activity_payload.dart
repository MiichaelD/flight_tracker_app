import '../../domain/models/operational_status.dart';
import '../flights/engine/smart_state_engine.dart';

/// Platform-neutral telemetry payload sent over the native MethodChannel to:
/// - **iOS (M10):** ActivityKit Live Activities & Dynamic Island
/// - **Android (M11):** Foreground Service ongoing telemetry notification
class LiveFlightActivityPayload {
  const LiveFlightActivityPayload({
    required this.flightId,
    required this.designator,
    required this.originIata,
    required this.destinationIata,
    required this.originCity,
    required this.destinationCity,
    required this.phaseName,
    required this.pillLabel,
    required this.severity,
    required this.primaryLabel,
    required this.primaryValue,
    required this.secondaryLabel,
    required this.secondaryValue,
    required this.tertiaryLabel,
    required this.tertiaryValue,
    required this.progressFraction,
    required this.isDeadReckoning,
    required this.updatedAtUtc,
  });

  factory LiveFlightActivityPayload.fromCardState(
    FlightCardState card, {
    DateTime? nowUtc,
  }) {
    final flight = card.flight;
    return LiveFlightActivityPayload(
      flightId: flight.id,
      designator: flight.designator,
      originIata: flight.origin.iataCode,
      destinationIata: flight.destination.iataCode,
      originCity: flight.origin.city,
      destinationCity: flight.destination.city,
      phaseName: card.phase.name,
      pillLabel: card.pillLabel,
      severity: card.severity,
      primaryLabel: card.primaryCell.label,
      primaryValue: card.primaryCell.value,
      secondaryLabel: card.secondaryCell.label,
      secondaryValue: card.secondaryCell.value,
      tertiaryLabel: card.tertiaryCell.label,
      tertiaryValue: card.tertiaryCell.value,
      progressFraction: card.progressFraction.clamp(0.0, 1.0),
      isDeadReckoning: card.telemetry?.isDeadReckoning ?? false,
      updatedAtUtc: (nowUtc ?? DateTime.now()).toUtc(),
    );
  }

  final String flightId;
  final String designator;
  final String originIata;
  final String destinationIata;
  final String originCity;
  final String destinationCity;
  final String phaseName;
  final String pillLabel;
  final StatusSeverity severity;
  final String primaryLabel;
  final String primaryValue;
  final String secondaryLabel;
  final String secondaryValue;
  final String tertiaryLabel;
  final String tertiaryValue;
  final double progressFraction;
  final bool isDeadReckoning;
  final DateTime updatedAtUtc;

  String get routeLabel => '$originIata → $destinationIata';

  Map<String, Object> toChannelMap() {
    return <String, Object>{
      'flightId': flightId,
      'designator': designator,
      'originIata': originIata,
      'destinationIata': destinationIata,
      'originCity': originCity,
      'destinationCity': destinationCity,
      'routeLabel': routeLabel,
      'phaseName': phaseName,
      'pillLabel': pillLabel,
      'severity': severity.name,
      'primaryLabel': primaryLabel,
      'primaryValue': primaryValue,
      'secondaryLabel': secondaryLabel,
      'secondaryValue': secondaryValue,
      'tertiaryLabel': tertiaryLabel,
      'tertiaryValue': tertiaryValue,
      'progressFraction': progressFraction,
      'isDeadReckoning': isDeadReckoning,
      'updatedAtIso': updatedAtUtc.toUtc().toIso8601String(),
    };
  }
}
