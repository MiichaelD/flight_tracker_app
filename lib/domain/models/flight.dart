import 'aircraft.dart';
import 'airport.dart';
import 'operational_status.dart';
import 'sync_models.dart';
import 'telemetry.dart';

/// Alias used by the modular [StorageProvider] contract.
typedef FlightRecord = Flight;

/// Scheduled, estimated, and actual UTC timestamps for a flight leg.
class FlightSchedule {
  const FlightSchedule({
    required this.scheduledDeparture,
    required this.scheduledArrival,
    this.estimatedDeparture,
    this.actualDeparture,
    this.estimatedArrival,
    this.actualArrival,
  });

  final DateTime scheduledDeparture;
  final DateTime scheduledArrival;
  final DateTime? estimatedDeparture;
  final DateTime? actualDeparture;
  final DateTime? estimatedArrival;
  final DateTime? actualArrival;

  /// Best-known departure timestamp (actual > estimated > scheduled).
  DateTime get effectiveDeparture =>
      actualDeparture ?? estimatedDeparture ?? scheduledDeparture;

  /// Best-known arrival timestamp (actual > estimated > scheduled).
  DateTime get effectiveArrival =>
      actualArrival ?? estimatedArrival ?? scheduledArrival;

  /// Planned block duration from scheduled departure to scheduled arrival.
  Duration get scheduledDuration =>
      scheduledArrival.difference(scheduledDeparture);

  /// Best-known block duration from effective departure to effective arrival.
  Duration get effectiveDuration =>
      effectiveArrival.difference(effectiveDeparture);

  /// Departure delay in minutes relative to schedule (`> 0` delayed, `< 0` early).
  int get departureDelayMinutes =>
      effectiveDeparture.difference(scheduledDeparture).inMinutes;

  /// Arrival delay in minutes relative to schedule (`> 0` delayed, `< 0` early).
  int get arrivalDelayMinutes =>
      effectiveArrival.difference(scheduledArrival).inMinutes;

  FlightSchedule copyWith({
    DateTime? scheduledDeparture,
    DateTime? scheduledArrival,
    DateTime? estimatedDeparture,
    DateTime? actualDeparture,
    DateTime? estimatedArrival,
    DateTime? actualArrival,
  }) {
    return FlightSchedule(
      scheduledDeparture: scheduledDeparture ?? this.scheduledDeparture,
      scheduledArrival: scheduledArrival ?? this.scheduledArrival,
      estimatedDeparture: estimatedDeparture ?? this.estimatedDeparture,
      actualDeparture: actualDeparture ?? this.actualDeparture,
      estimatedArrival: estimatedArrival ?? this.estimatedArrival,
      actualArrival: actualArrival ?? this.actualArrival,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'scheduledDeparture': scheduledDeparture.toUtc().toIso8601String(),
      'scheduledArrival': scheduledArrival.toUtc().toIso8601String(),
      if (estimatedDeparture != null)
        'estimatedDeparture': estimatedDeparture!.toUtc().toIso8601String(),
      if (actualDeparture != null)
        'actualDeparture': actualDeparture!.toUtc().toIso8601String(),
      if (estimatedArrival != null)
        'estimatedArrival': estimatedArrival!.toUtc().toIso8601String(),
      if (actualArrival != null)
        'actualArrival': actualArrival!.toUtc().toIso8601String(),
    };
  }

  factory FlightSchedule.fromJson(Map<String, dynamic> json) {
    DateTime? parseOptional(String key) {
      final raw = json[key] as String?;
      return raw == null ? null : DateTime.parse(raw).toUtc();
    }

    return FlightSchedule(
      scheduledDeparture:
          DateTime.parse(json['scheduledDeparture'] as String).toUtc(),
      scheduledArrival:
          DateTime.parse(json['scheduledArrival'] as String).toUtc(),
      estimatedDeparture: parseOptional('estimatedDeparture'),
      actualDeparture: parseOptional('actualDeparture'),
      estimatedArrival: parseOptional('estimatedArrival'),
      actualArrival: parseOptional('actualArrival'),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FlightSchedule &&
        other.scheduledDeparture == scheduledDeparture &&
        other.scheduledArrival == scheduledArrival &&
        other.estimatedDeparture == estimatedDeparture &&
        other.actualDeparture == actualDeparture &&
        other.estimatedArrival == estimatedArrival &&
        other.actualArrival == actualArrival;
  }

  @override
  int get hashCode => Object.hash(
        scheduledDeparture,
        scheduledArrival,
        estimatedDeparture,
        actualDeparture,
        estimatedArrival,
        actualArrival,
      );
}

/// Terminal, gate, boarding, TSA, check-in, and baggage logistics for a flight.
class AirportLogistics {
  const AirportLogistics({
    this.departureTerminal,
    this.departureGate,
    this.arrivalTerminal,
    this.arrivalGate,
    this.boardingZone,
    this.boardingStartsAt,
    this.boardingEndsAt,
    this.baggageCarousel,
    this.tsaWaitMinutes,
    this.airportDriveMinutes,
    this.checkInUrl,
  });

  final String? departureTerminal;
  final String? departureGate;
  final String? arrivalTerminal;
  final String? arrivalGate;
  final String? boardingZone;
  final DateTime? boardingStartsAt;
  final DateTime? boardingEndsAt;
  final String? baggageCarousel;
  final int? tsaWaitMinutes;
  final int? airportDriveMinutes;
  final String? checkInUrl;

  AirportLogistics copyWith({
    String? departureTerminal,
    String? departureGate,
    String? arrivalTerminal,
    String? arrivalGate,
    String? boardingZone,
    DateTime? boardingStartsAt,
    DateTime? boardingEndsAt,
    String? baggageCarousel,
    int? tsaWaitMinutes,
    int? airportDriveMinutes,
    String? checkInUrl,
  }) {
    return AirportLogistics(
      departureTerminal: departureTerminal ?? this.departureTerminal,
      departureGate: departureGate ?? this.departureGate,
      arrivalTerminal: arrivalTerminal ?? this.arrivalTerminal,
      arrivalGate: arrivalGate ?? this.arrivalGate,
      boardingZone: boardingZone ?? this.boardingZone,
      boardingStartsAt: boardingStartsAt ?? this.boardingStartsAt,
      boardingEndsAt: boardingEndsAt ?? this.boardingEndsAt,
      baggageCarousel: baggageCarousel ?? this.baggageCarousel,
      tsaWaitMinutes: tsaWaitMinutes ?? this.tsaWaitMinutes,
      airportDriveMinutes: airportDriveMinutes ?? this.airportDriveMinutes,
      checkInUrl: checkInUrl ?? this.checkInUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (departureTerminal != null) 'departureTerminal': departureTerminal,
      if (departureGate != null) 'departureGate': departureGate,
      if (arrivalTerminal != null) 'arrivalTerminal': arrivalTerminal,
      if (arrivalGate != null) 'arrivalGate': arrivalGate,
      if (boardingZone != null) 'boardingZone': boardingZone,
      if (boardingStartsAt != null)
        'boardingStartsAt': boardingStartsAt!.toUtc().toIso8601String(),
      if (boardingEndsAt != null)
        'boardingEndsAt': boardingEndsAt!.toUtc().toIso8601String(),
      if (baggageCarousel != null) 'baggageCarousel': baggageCarousel,
      if (tsaWaitMinutes != null) 'tsaWaitMinutes': tsaWaitMinutes,
      if (airportDriveMinutes != null)
        'airportDriveMinutes': airportDriveMinutes,
      if (checkInUrl != null) 'checkInUrl': checkInUrl,
    };
  }

  factory AirportLogistics.fromJson(Map<String, dynamic> json) {
    DateTime? parseOptional(String key) {
      final raw = json[key] as String?;
      return raw == null ? null : DateTime.parse(raw).toUtc();
    }

    return AirportLogistics(
      departureTerminal: json['departureTerminal'] as String?,
      departureGate: json['departureGate'] as String?,
      arrivalTerminal: json['arrivalTerminal'] as String?,
      arrivalGate: json['arrivalGate'] as String?,
      boardingZone: json['boardingZone'] as String?,
      boardingStartsAt: parseOptional('boardingStartsAt'),
      boardingEndsAt: parseOptional('boardingEndsAt'),
      baggageCarousel: json['baggageCarousel'] as String?,
      tsaWaitMinutes: (json['tsaWaitMinutes'] as num?)?.toInt(),
      airportDriveMinutes: (json['airportDriveMinutes'] as num?)?.toInt(),
      checkInUrl: json['checkInUrl'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AirportLogistics &&
        other.departureTerminal == departureTerminal &&
        other.departureGate == departureGate &&
        other.arrivalTerminal == arrivalTerminal &&
        other.arrivalGate == arrivalGate &&
        other.boardingZone == boardingZone &&
        other.boardingStartsAt == boardingStartsAt &&
        other.boardingEndsAt == boardingEndsAt &&
        other.baggageCarousel == baggageCarousel &&
        other.tsaWaitMinutes == tsaWaitMinutes &&
        other.airportDriveMinutes == airportDriveMinutes &&
        other.checkInUrl == checkInUrl;
  }

  @override
  int get hashCode => Object.hash(
        departureTerminal,
        departureGate,
        arrivalTerminal,
        arrivalGate,
        boardingZone,
        boardingStartsAt,
        boardingEndsAt,
        baggageCarousel,
        tsaWaitMinutes,
        airportDriveMinutes,
        checkInUrl,
      );
}

/// Incoming aircraft tracking details for Phase 4 (Inbound Aircraft Tracking).
class InboundAircraftInfo {
  const InboundAircraftInfo({
    required this.inboundFlightDesignator,
    required this.originIata,
    this.tailNumber,
    this.estimatedArrivalAt,
    this.minutesAway,
    this.delayMinutes = 0,
  });

  final String inboundFlightDesignator;
  final String originIata;
  final String? tailNumber;
  final DateTime? estimatedArrivalAt;
  final int? minutesAway;
  final int delayMinutes;

  InboundAircraftInfo copyWith({
    String? inboundFlightDesignator,
    String? originIata,
    String? tailNumber,
    DateTime? estimatedArrivalAt,
    int? minutesAway,
    int? delayMinutes,
  }) {
    return InboundAircraftInfo(
      inboundFlightDesignator:
          inboundFlightDesignator ?? this.inboundFlightDesignator,
      originIata: originIata ?? this.originIata,
      tailNumber: tailNumber ?? this.tailNumber,
      estimatedArrivalAt: estimatedArrivalAt ?? this.estimatedArrivalAt,
      minutesAway: minutesAway ?? this.minutesAway,
      delayMinutes: delayMinutes ?? this.delayMinutes,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'inboundFlightDesignator': inboundFlightDesignator,
      'originIata': originIata,
      if (tailNumber != null) 'tailNumber': tailNumber,
      if (estimatedArrivalAt != null)
        'estimatedArrivalAt': estimatedArrivalAt!.toUtc().toIso8601String(),
      if (minutesAway != null) 'minutesAway': minutesAway,
      'delayMinutes': delayMinutes,
    };
  }

  factory InboundAircraftInfo.fromJson(Map<String, dynamic> json) {
    final rawEta = json['estimatedArrivalAt'] as String?;
    return InboundAircraftInfo(
      inboundFlightDesignator: json['inboundFlightDesignator'] as String,
      originIata: (json['originIata'] as String).toUpperCase(),
      tailNumber: json['tailNumber'] as String?,
      estimatedArrivalAt:
          rawEta == null ? null : DateTime.parse(rawEta).toUtc(),
      minutesAway: (json['minutesAway'] as num?)?.toInt(),
      delayMinutes: (json['delayMinutes'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is InboundAircraftInfo &&
        other.inboundFlightDesignator == inboundFlightDesignator &&
        other.originIata == originIata &&
        other.tailNumber == tailNumber &&
        other.estimatedArrivalAt == estimatedArrivalAt &&
        other.minutesAway == minutesAway &&
        other.delayMinutes == delayMinutes;
  }

  @override
  int get hashCode => Object.hash(
        inboundFlightDesignator,
        originIata,
        tailNumber,
        estimatedArrivalAt,
        minutesAway,
        delayMinutes,
      );
}

/// Transfer details surfaced in Phase 12 (Connection Assistant).
class ConnectionInfo {
  const ConnectionInfo({
    required this.connectingFlightDesignator,
    required this.destinationIata,
    this.connectingFlightId,
    this.departureTerminal,
    this.departureGate,
    this.walkTimeMinutes,
    this.minutesToBoarding,
    this.isTightConnection = false,
  });

  final String? connectingFlightId;
  final String connectingFlightDesignator;
  final String destinationIata;
  final String? departureTerminal;
  final String? departureGate;
  final int? walkTimeMinutes;
  final int? minutesToBoarding;
  final bool isTightConnection;

  ConnectionInfo copyWith({
    String? connectingFlightId,
    String? connectingFlightDesignator,
    String? destinationIata,
    String? departureTerminal,
    String? departureGate,
    int? walkTimeMinutes,
    int? minutesToBoarding,
    bool? isTightConnection,
  }) {
    return ConnectionInfo(
      connectingFlightId: connectingFlightId ?? this.connectingFlightId,
      connectingFlightDesignator:
          connectingFlightDesignator ?? this.connectingFlightDesignator,
      destinationIata: destinationIata ?? this.destinationIata,
      departureTerminal: departureTerminal ?? this.departureTerminal,
      departureGate: departureGate ?? this.departureGate,
      walkTimeMinutes: walkTimeMinutes ?? this.walkTimeMinutes,
      minutesToBoarding: minutesToBoarding ?? this.minutesToBoarding,
      isTightConnection: isTightConnection ?? this.isTightConnection,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (connectingFlightId != null) 'connectingFlightId': connectingFlightId,
      'connectingFlightDesignator': connectingFlightDesignator,
      'destinationIata': destinationIata,
      if (departureTerminal != null) 'departureTerminal': departureTerminal,
      if (departureGate != null) 'departureGate': departureGate,
      if (walkTimeMinutes != null) 'walkTimeMinutes': walkTimeMinutes,
      if (minutesToBoarding != null) 'minutesToBoarding': minutesToBoarding,
      'isTightConnection': isTightConnection,
    };
  }

  factory ConnectionInfo.fromJson(Map<String, dynamic> json) {
    return ConnectionInfo(
      connectingFlightId: json['connectingFlightId'] as String?,
      connectingFlightDesignator: json['connectingFlightDesignator'] as String,
      destinationIata: (json['destinationIata'] as String).toUpperCase(),
      departureTerminal: json['departureTerminal'] as String?,
      departureGate: json['departureGate'] as String?,
      walkTimeMinutes: (json['walkTimeMinutes'] as num?)?.toInt(),
      minutesToBoarding: (json['minutesToBoarding'] as num?)?.toInt(),
      isTightConnection: (json['isTightConnection'] as bool?) ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ConnectionInfo &&
        other.connectingFlightId == connectingFlightId &&
        other.connectingFlightDesignator == connectingFlightDesignator &&
        other.destinationIata == destinationIata &&
        other.departureTerminal == departureTerminal &&
        other.departureGate == departureGate &&
        other.walkTimeMinutes == walkTimeMinutes &&
        other.minutesToBoarding == minutesToBoarding &&
        other.isTightConnection == isTightConnection;
  }

  @override
  int get hashCode => Object.hash(
        connectingFlightId,
        connectingFlightDesignator,
        destinationIata,
        departureTerminal,
        departureGate,
        walkTimeMinutes,
        minutesToBoarding,
        isTightConnection,
      );
}

/// Optional passenger booking metadata (seat, PNR, boarding pass barcode).
class PassengerInfo {
  const PassengerInfo({
    this.seatNumber,
    this.cabinClass,
    this.confirmationCode,
    this.boardingPassBarcode,
    this.notes,
  });

  final String? seatNumber;
  final String? cabinClass;
  final String? confirmationCode;
  final String? boardingPassBarcode;
  final String? notes;

  PassengerInfo copyWith({
    String? seatNumber,
    String? cabinClass,
    String? confirmationCode,
    String? boardingPassBarcode,
    String? notes,
  }) {
    return PassengerInfo(
      seatNumber: seatNumber ?? this.seatNumber,
      cabinClass: cabinClass ?? this.cabinClass,
      confirmationCode: confirmationCode ?? this.confirmationCode,
      boardingPassBarcode: boardingPassBarcode ?? this.boardingPassBarcode,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (seatNumber != null) 'seatNumber': seatNumber,
      if (cabinClass != null) 'cabinClass': cabinClass,
      if (confirmationCode != null) 'confirmationCode': confirmationCode,
      if (boardingPassBarcode != null)
        'boardingPassBarcode': boardingPassBarcode,
      if (notes != null) 'notes': notes,
    };
  }

  factory PassengerInfo.fromJson(Map<String, dynamic> json) {
    return PassengerInfo(
      seatNumber: json['seatNumber'] as String?,
      cabinClass: json['cabinClass'] as String?,
      confirmationCode: json['confirmationCode'] as String?,
      boardingPassBarcode: json['boardingPassBarcode'] as String?,
      notes: json['notes'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PassengerInfo &&
        other.seatNumber == seatNumber &&
        other.cabinClass == cabinClass &&
        other.confirmationCode == confirmationCode &&
        other.boardingPassBarcode == boardingPassBarcode &&
        other.notes == notes;
  }

  @override
  int get hashCode => Object.hash(
        seatNumber,
        cabinClass,
        confirmationCode,
        boardingPassBarcode,
        notes,
      );
}

/// Core aggregate root representing a tracked or logged flight record.
///
/// Designed for offline-first Drift storage, 15-state FlightCard rendering,
/// Passport statistics, and Last-Write-Wins (LWW) Google Drive sync.
class Flight {
  const Flight({
    required this.id,
    required this.airlineCode,
    required this.flightNumber,
    required this.origin,
    required this.destination,
    required this.schedule,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.syncVersion,
    this.airlineName,
    this.aircraft,
    this.logistics = const AirportLogistics(),
    this.telemetry,
    this.inboundAircraft,
    this.connection,
    this.passenger,
    this.distanceMiles,
    this.routeWeatherSummary,
    this.destinationWeatherSummary,
    this.isArchived = false,
    this.isDeleted = false,
  });

  /// Stable UUID identifying this flight record across devices.
  final String id;

  /// IATA airline designator (e.g. `BA`, `UA`).
  final String airlineCode;

  /// Flight number portion (e.g. `286`).
  final String flightNumber;

  /// Optional full carrier name (e.g. `British Airways`).
  final String? airlineName;

  /// Departure airport.
  final Airport origin;

  /// Arrival airport.
  final Airport destination;

  /// Assigned airframe and aircraft type metadata.
  final Aircraft? aircraft;

  /// Scheduled, estimated, and actual UTC timestamps.
  final FlightSchedule schedule;

  /// Terminal, gate, boarding, TSA, and baggage logistics.
  final AirportLogistics logistics;

  /// Current operational status and active smart state (`1`–`15`).
  final OperationalStatus status;

  /// Live or dead-reckoned airborne telemetry.
  final Telemetry? telemetry;

  /// Inbound aircraft tail tracking data (Phase 4).
  final InboundAircraftInfo? inboundAircraft;

  /// Onward transfer metadata (Phase 12).
  final ConnectionInfo? connection;

  /// Personal booking details (seat, PNR, boarding pass).
  final PassengerInfo? passenger;

  /// Precomputed great-circle distance in statute miles.
  final double? distanceMiles;

  /// Pre-flight route weather summary (Phase 1).
  final String? routeWeatherSummary;

  /// Arrival airport weather summary (Phase 10).
  final String? destinationWeatherSummary;

  /// Whether this flight has been completed and logged to the Passport.
  final bool isArchived;

  /// Soft-delete tombstone flag so deletions propagate cleanly during Drive sync.
  final bool isDeleted;

  /// UTC creation timestamp.
  final DateTime createdAt;

  /// UTC last-modified timestamp.
  final DateTime updatedAt;

  /// Record-level vector timestamp for multi-device LWW conflict resolution.
  final VectorTimestamp syncVersion;

  /// Formatted carrier + flight number (e.g. `BA 286`).
  String get designator => '${airlineCode.toUpperCase()} $flightNumber';

  /// Route shorthand (e.g. `SFO → LHR`).
  String get routeLabel => '${origin.iataCode} → ${destination.iataCode}';

  Flight copyWith({
    String? id,
    String? airlineCode,
    String? flightNumber,
    String? airlineName,
    Airport? origin,
    Airport? destination,
    Aircraft? aircraft,
    FlightSchedule? schedule,
    AirportLogistics? logistics,
    OperationalStatus? status,
    Telemetry? telemetry,
    InboundAircraftInfo? inboundAircraft,
    ConnectionInfo? connection,
    PassengerInfo? passenger,
    double? distanceMiles,
    String? routeWeatherSummary,
    String? destinationWeatherSummary,
    bool? isArchived,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
    VectorTimestamp? syncVersion,
  }) {
    return Flight(
      id: id ?? this.id,
      airlineCode: airlineCode ?? this.airlineCode,
      flightNumber: flightNumber ?? this.flightNumber,
      airlineName: airlineName ?? this.airlineName,
      origin: origin ?? this.origin,
      destination: destination ?? this.destination,
      aircraft: aircraft ?? this.aircraft,
      schedule: schedule ?? this.schedule,
      logistics: logistics ?? this.logistics,
      status: status ?? this.status,
      telemetry: telemetry ?? this.telemetry,
      inboundAircraft: inboundAircraft ?? this.inboundAircraft,
      connection: connection ?? this.connection,
      passenger: passenger ?? this.passenger,
      distanceMiles: distanceMiles ?? this.distanceMiles,
      routeWeatherSummary: routeWeatherSummary ?? this.routeWeatherSummary,
      destinationWeatherSummary:
          destinationWeatherSummary ?? this.destinationWeatherSummary,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncVersion: syncVersion ?? this.syncVersion,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'airlineCode': airlineCode,
      'flightNumber': flightNumber,
      if (airlineName != null) 'airlineName': airlineName,
      'origin': origin.toJson(),
      'destination': destination.toJson(),
      if (aircraft != null) 'aircraft': aircraft!.toJson(),
      'schedule': schedule.toJson(),
      'logistics': logistics.toJson(),
      'status': status.toJson(),
      if (telemetry != null) 'telemetry': telemetry!.toJson(),
      if (inboundAircraft != null) 'inboundAircraft': inboundAircraft!.toJson(),
      if (connection != null) 'connection': connection!.toJson(),
      if (passenger != null) 'passenger': passenger!.toJson(),
      if (distanceMiles != null) 'distanceMiles': distanceMiles,
      if (routeWeatherSummary != null)
        'routeWeatherSummary': routeWeatherSummary,
      if (destinationWeatherSummary != null)
        'destinationWeatherSummary': destinationWeatherSummary,
      'isArchived': isArchived,
      'isDeleted': isDeleted,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'syncVersion': syncVersion.toJson(),
    };
  }

  factory Flight.fromJson(Map<String, dynamic> json) {
    return Flight(
      id: json['id'] as String,
      airlineCode: (json['airlineCode'] as String).toUpperCase(),
      flightNumber: json['flightNumber'] as String,
      airlineName: json['airlineName'] as String?,
      origin: Airport.fromJson(json['origin'] as Map<String, dynamic>),
      destination:
          Airport.fromJson(json['destination'] as Map<String, dynamic>),
      aircraft: json['aircraft'] == null
          ? null
          : Aircraft.fromJson(json['aircraft'] as Map<String, dynamic>),
      schedule:
          FlightSchedule.fromJson(json['schedule'] as Map<String, dynamic>),
      logistics: json['logistics'] == null
          ? const AirportLogistics()
          : AirportLogistics.fromJson(
              json['logistics'] as Map<String, dynamic>),
      status:
          OperationalStatus.fromJson(json['status'] as Map<String, dynamic>),
      telemetry: json['telemetry'] == null
          ? null
          : Telemetry.fromJson(json['telemetry'] as Map<String, dynamic>),
      inboundAircraft: json['inboundAircraft'] == null
          ? null
          : InboundAircraftInfo.fromJson(
              json['inboundAircraft'] as Map<String, dynamic>),
      connection: json['connection'] == null
          ? null
          : ConnectionInfo.fromJson(json['connection'] as Map<String, dynamic>),
      passenger: json['passenger'] == null
          ? null
          : PassengerInfo.fromJson(json['passenger'] as Map<String, dynamic>),
      distanceMiles: (json['distanceMiles'] as num?)?.toDouble(),
      routeWeatherSummary: json['routeWeatherSummary'] as String?,
      destinationWeatherSummary: json['destinationWeatherSummary'] as String?,
      isArchived: (json['isArchived'] as bool?) ?? false,
      isDeleted: (json['isDeleted'] as bool?) ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
      syncVersion: VectorTimestamp.fromJson(
        json['syncVersion'] as Map<String, dynamic>,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Flight &&
        other.id == id &&
        other.airlineCode == airlineCode &&
        other.flightNumber == flightNumber &&
        other.airlineName == airlineName &&
        other.origin == origin &&
        other.destination == destination &&
        other.aircraft == aircraft &&
        other.schedule == schedule &&
        other.logistics == logistics &&
        other.status == status &&
        other.telemetry == telemetry &&
        other.inboundAircraft == inboundAircraft &&
        other.connection == connection &&
        other.passenger == passenger &&
        other.distanceMiles == distanceMiles &&
        other.routeWeatherSummary == routeWeatherSummary &&
        other.destinationWeatherSummary == destinationWeatherSummary &&
        other.isArchived == isArchived &&
        other.isDeleted == isDeleted &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.syncVersion == syncVersion;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        id,
        airlineCode,
        flightNumber,
        airlineName,
        origin,
        destination,
        aircraft,
        schedule,
        logistics,
        status,
        telemetry,
        inboundAircraft,
        connection,
        passenger,
        distanceMiles,
        routeWeatherSummary,
        destinationWeatherSummary,
        isArchived,
        isDeleted,
        createdAt,
        updatedAt,
        syncVersion,
      ]);

  @override
  String toString() =>
      'Flight($designator, $routeLabel, phase: ${status.phase.name})';
}
