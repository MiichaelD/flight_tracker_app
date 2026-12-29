/// Semantic color hierarchy for Flighty's "Pack, Wrap & Color" status pills.
enum StatusSeverity {
  /// Green: On-Time, Check-In Open, Gate Assigned, Boarding Now, In-Flight, Landed, Baggage Ready.
  onTime,

  /// Amber: Scheduled (>24h), Inbound En Route, Minor Delay/Gate Change, Arrived/Archived.
  warning,

  /// Red: Severe Delay, Canceled, Tight Connection.
  critical;

  static StatusSeverity fromName(String? value) {
    return StatusSeverity.values.firstWhere(
      (e) => e.name == value,
      orElse: () => StatusSeverity.warning,
    );
  }
}

/// High-level lifecycle bucket grouping the 15 context-aware smart states.
enum PhaseCategory {
  preFlight('PRE-FLIGHT'),
  airportAndBoarding('AIRPORT & BOARDING'),
  airborne('AIRBORNE'),
  postFlight('POST-FLIGHT'),
  disruption('DISRUPTION');

  const PhaseCategory(this.label);

  final String label;

  static PhaseCategory fromName(String? value) {
    return PhaseCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PhaseCategory.preFlight,
    );
  }
}

/// The 15 context-aware smart states that drive FlightCard layout mutations.
enum FlightPhase {
  farOut(
    phaseNumber: 1,
    category: PhaseCategory.preFlight,
    displayName: 'Far Out (>24h)',
    defaultPillLabel: 'Scheduled',
    defaultSeverity: StatusSeverity.warning,
    uiAdaptationHint:
        'Gate & terminal hidden. Displays countdown in days, route weather forecast, and schedule lock.',
  ),
  checkInWindow(
    phaseNumber: 2,
    category: PhaseCategory.preFlight,
    displayName: 'Check-In Window',
    defaultPillLabel: 'Check-In Open',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Highlights 24h countdown, direct airline check-in deep link, and passport validation.',
  ),
  headToAirport(
    phaseNumber: 3,
    category: PhaseCategory.preFlight,
    displayName: 'Head to Airport',
    defaultPillLabel: 'On-Time',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Switches primary metric to airport traffic ETA, terminal, and TSA wait times.',
  ),
  inboundAircraftTracking(
    phaseNumber: 4,
    category: PhaseCategory.preFlight,
    displayName: 'Inbound Aircraft Tracking',
    defaultPillLabel: 'Inbound En Route',
    defaultSeverity: StatusSeverity.warning,
    uiAdaptationHint:
        'Tracks incoming aircraft tail position and delay risk percentage ahead of ATC announcements.',
  ),
  atGate(
    phaseNumber: 5,
    category: PhaseCategory.airportAndBoarding,
    displayName: 'At Gate',
    defaultPillLabel: 'Gate Assigned',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Large tabular display of gate number, zone boarding order, and departure countdown.',
  ),
  boardingActive(
    phaseNumber: 6,
    category: PhaseCategory.airportAndBoarding,
    displayName: 'Boarding Active',
    defaultPillLabel: 'Boarding Now',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Surfaces boarding group countdown and one-tap boarding pass barcode access.',
  ),
  taxiingAndDeparture(
    phaseNumber: 7,
    category: PhaseCategory.airportAndBoarding,
    displayName: 'Taxiing & Departure',
    defaultPillLabel: 'Taxiing',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Renders runway queue position, actual pushback time, and live taxi vector on map.',
  ),
  airborneClimb(
    phaseNumber: 8,
    category: PhaseCategory.airborne,
    displayName: 'Airborne Climb',
    defaultPillLabel: 'In-Flight',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Telemetry strip switches to live altitude (ft), groundspeed (mph), and rate of climb.',
  ),
  inFlightCruising(
    phaseNumber: 9,
    category: PhaseCategory.airborne,
    displayName: 'In-Flight Cruising',
    defaultPillLabel: 'In-Flight',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Displays destination ETA and offline dead-reckoning great-circle progress bar.',
  ),
  descentAndApproach(
    phaseNumber: 10,
    category: PhaseCategory.airborne,
    displayName: 'Descent & Approach',
    defaultPillLabel: 'Descending',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Preloads arrival airport terminal map, local arrival weather, and expected runway touchdown.',
  ),
  landedAndTaxiToGate(
    phaseNumber: 11,
    category: PhaseCategory.postFlight,
    displayName: 'Landed & Taxi to Gate',
    defaultPillLabel: 'Landed',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Displays arrival gate assignment and on-time score breakdown.',
  ),
  connectionAssistant(
    phaseNumber: 12,
    category: PhaseCategory.postFlight,
    displayName: 'Connection Assistant',
    defaultPillLabel: 'Tight Connection',
    defaultSeverity: StatusSeverity.critical,
    uiAdaptationHint:
        'Renders connecting flight gate, terminal walking path & time, and tight connection warning.',
  ),
  baggageClaim(
    phaseNumber: 13,
    category: PhaseCategory.postFlight,
    displayName: 'Baggage Claim',
    defaultPillLabel: 'Baggage Ready',
    defaultSeverity: StatusSeverity.onTime,
    uiAdaptationHint:
        'Displays baggage carousel belt number in bold high-contrast tabular typography.',
  ),
  tripCompleted(
    phaseNumber: 14,
    category: PhaseCategory.postFlight,
    displayName: 'Trip Completed',
    defaultPillLabel: 'Arrived',
    defaultSeverity: StatusSeverity.warning,
    uiAdaptationHint:
        'Logs flight miles, aircraft type, and prompts Passport mileage credit logbook update.',
  ),
  delayOrCancellation(
    phaseNumber: 15,
    category: PhaseCategory.disruption,
    displayName: 'Delay / Cancellation',
    defaultPillLabel: 'Delayed',
    defaultSeverity: StatusSeverity.critical,
    uiAdaptationHint:
        'Highlights exact cause of delay (ATC/weather), rebooking options, and passenger rights checklist.',
  );

  const FlightPhase({
    required this.phaseNumber,
    required this.category,
    required this.displayName,
    required this.defaultPillLabel,
    required this.defaultSeverity,
    required this.uiAdaptationHint,
  });

  /// Ordinal phase index from `1` to `15`.
  final int phaseNumber;

  /// Lifecycle category bucket.
  final PhaseCategory category;

  /// Human-readable phase title.
  final String displayName;

  /// Default text displayed inside the status pill.
  final String defaultPillLabel;

  /// Default semantic color severity for the phase.
  final StatusSeverity defaultSeverity;

  /// Concise description of how the UI adapts in this phase.
  final String uiAdaptationHint;

  static FlightPhase fromName(String? value) {
    return FlightPhase.values.firstWhere(
      (e) => e.name == value,
      orElse: () => FlightPhase.farOut,
    );
  }

  static FlightPhase fromPhaseNumber(int number) {
    return FlightPhase.values.firstWhere(
      (e) => e.phaseNumber == number,
      orElse: () => FlightPhase.farOut,
    );
  }
}

/// Primary operational cause for delays, diversions, or cancellations.
enum DisruptionReason {
  none('None'),
  atcFlowControl('ATC Flow Control'),
  weather('Weather'),
  lateInboundAircraft('Late Inbound Aircraft'),
  mechanical('Aircraft Maintenance'),
  crew('Crew Availability'),
  airportOperations('Airport Operations'),
  security('Security'),
  unknown('Operational Disruption');

  const DisruptionReason(this.label);

  final String label;

  static DisruptionReason fromName(String? value) {
    return DisruptionReason.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DisruptionReason.none,
    );
  }
}

/// Captures the computed operational state, severity, delay/disruption metrics,
/// and active smart phase for a flight.
class OperationalStatus {
  const OperationalStatus({
    required this.phase,
    required this.severity,
    required this.pillLabel,
    required this.updatedAt,
    this.delayMinutes = 0,
    this.isCanceled = false,
    this.isDiverted = false,
    this.disruptionReason = DisruptionReason.none,
    this.disruptionDetails,
    this.delayRiskPercent,
    this.rebookingAvailable = false,
  });

  /// Creates an [OperationalStatus] seeded with the phase's default pill and severity.
  factory OperationalStatus.forPhase(
    FlightPhase phase, {
    required DateTime updatedAt,
    StatusSeverity? severity,
    String? pillLabel,
    int delayMinutes = 0,
    bool isCanceled = false,
    bool isDiverted = false,
    DisruptionReason disruptionReason = DisruptionReason.none,
    String? disruptionDetails,
    int? delayRiskPercent,
    bool rebookingAvailable = false,
  }) {
    return OperationalStatus(
      phase: phase,
      severity: severity ?? phase.defaultSeverity,
      pillLabel: pillLabel ?? phase.defaultPillLabel,
      updatedAt: updatedAt,
      delayMinutes: delayMinutes,
      isCanceled: isCanceled,
      isDiverted: isDiverted,
      disruptionReason: disruptionReason,
      disruptionDetails: disruptionDetails,
      delayRiskPercent: delayRiskPercent,
      rebookingAvailable: rebookingAvailable,
    );
  }

  /// Active smart state (`1`–`15`).
  final FlightPhase phase;

  /// Semantic status color (`onTime` = green, `warning` = amber, `critical` = red).
  final StatusSeverity severity;

  /// Formatted text shown inside the card status pill (e.g. `Delayed 1h 45m`).
  final String pillLabel;

  /// Delay relative to schedule in minutes (`> 0` delayed, `< 0` early, `0` on-time).
  final int delayMinutes;

  /// Whether the flight has been canceled.
  final bool isCanceled;

  /// Whether the flight has been diverted to an alternate airport.
  final bool isDiverted;

  /// Structured reason for a delay or cancellation.
  final DisruptionReason disruptionReason;

  /// Optional human-readable explanation (e.g. `Ground delay program at SFO`).
  final String? disruptionDetails;

  /// Estimated probability (`0`–`100`) of delay during inbound aircraft tracking.
  final int? delayRiskPercent;

  /// Whether airline rebooking options are surfaced in disruption mode.
  final bool rebookingAvailable;

  /// UTC timestamp of the last status computation or feed refresh.
  final DateTime updatedAt;

  bool get isDelayed => delayMinutes > 0;
  bool get isEarly => delayMinutes < 0;
  bool get isOnTime => !isCanceled && !isDiverted && delayMinutes <= 0;
  bool get isDisrupted =>
      isCanceled || isDiverted || phase == FlightPhase.delayOrCancellation;

  OperationalStatus copyWith({
    FlightPhase? phase,
    StatusSeverity? severity,
    String? pillLabel,
    int? delayMinutes,
    bool? isCanceled,
    bool? isDiverted,
    DisruptionReason? disruptionReason,
    String? disruptionDetails,
    int? delayRiskPercent,
    bool? rebookingAvailable,
    DateTime? updatedAt,
  }) {
    return OperationalStatus(
      phase: phase ?? this.phase,
      severity: severity ?? this.severity,
      pillLabel: pillLabel ?? this.pillLabel,
      delayMinutes: delayMinutes ?? this.delayMinutes,
      isCanceled: isCanceled ?? this.isCanceled,
      isDiverted: isDiverted ?? this.isDiverted,
      disruptionReason: disruptionReason ?? this.disruptionReason,
      disruptionDetails: disruptionDetails ?? this.disruptionDetails,
      delayRiskPercent: delayRiskPercent ?? this.delayRiskPercent,
      rebookingAvailable: rebookingAvailable ?? this.rebookingAvailable,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'phase': phase.name,
      'severity': severity.name,
      'pillLabel': pillLabel,
      'delayMinutes': delayMinutes,
      'isCanceled': isCanceled,
      'isDiverted': isDiverted,
      'disruptionReason': disruptionReason.name,
      if (disruptionDetails != null) 'disruptionDetails': disruptionDetails,
      if (delayRiskPercent != null) 'delayRiskPercent': delayRiskPercent,
      'rebookingAvailable': rebookingAvailable,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory OperationalStatus.fromJson(Map<String, dynamic> json) {
    final phase = FlightPhase.fromName(json['phase'] as String?);
    return OperationalStatus(
      phase: phase,
      severity: json['severity'] != null
          ? StatusSeverity.fromName(json['severity'] as String?)
          : phase.defaultSeverity,
      pillLabel: (json['pillLabel'] as String?) ?? phase.defaultPillLabel,
      delayMinutes: (json['delayMinutes'] as num?)?.toInt() ?? 0,
      isCanceled: (json['isCanceled'] as bool?) ?? false,
      isDiverted: (json['isDiverted'] as bool?) ?? false,
      disruptionReason:
          DisruptionReason.fromName(json['disruptionReason'] as String?),
      disruptionDetails: json['disruptionDetails'] as String?,
      delayRiskPercent: (json['delayRiskPercent'] as num?)?.toInt(),
      rebookingAvailable: (json['rebookingAvailable'] as bool?) ?? false,
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OperationalStatus &&
        other.phase == phase &&
        other.severity == severity &&
        other.pillLabel == pillLabel &&
        other.delayMinutes == delayMinutes &&
        other.isCanceled == isCanceled &&
        other.isDiverted == isDiverted &&
        other.disruptionReason == disruptionReason &&
        other.disruptionDetails == disruptionDetails &&
        other.delayRiskPercent == delayRiskPercent &&
        other.rebookingAvailable == rebookingAvailable &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        phase,
        severity,
        pillLabel,
        delayMinutes,
        isCanceled,
        isDiverted,
        disruptionReason,
        disruptionDetails,
        delayRiskPercent,
        rebookingAvailable,
        updatedAt,
      );

  @override
  String toString() =>
      'OperationalStatus(phase: ${phase.name}, severity: ${severity.name}, pill: $pillLabel)';
}
