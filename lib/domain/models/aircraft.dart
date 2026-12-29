/// Represents the specific airframe and aircraft type operating a flight.
/// Used for inbound tail tracking, dead-reckoning cruise assumptions, and
/// Passport aircraft logbook statistics.
class Aircraft {
  const Aircraft({
    required this.model,
    this.tailNumber,
    this.icaoTypeCode,
    this.airlineCode,
    this.airlineName,
    this.cruiseSpeedMph,
    this.cruiseAltitudeFt,
  });

  /// Human-readable aircraft model (e.g. `Airbus A350-1000`, `Boeing 787-9`).
  final String model;

  /// Aircraft registration / tail number (e.g. `N784BA`, `G-XWBA`).
  final String? tailNumber;

  /// ICAO aircraft type designator (e.g. `A35K`, `B789`).
  final String? icaoTypeCode;

  /// Operating airline IATA code (e.g. `BA`).
  final String? airlineCode;

  /// Operating airline display name (e.g. `British Airways`).
  final String? airlineName;

  /// Typical cruising groundspeed in statute miles per hour for dead-reckoning.
  final double? cruiseSpeedMph;

  /// Typical cruising altitude in feet (e.g. `38000`).
  final double? cruiseAltitudeFt;

  Aircraft copyWith({
    String? model,
    String? tailNumber,
    String? icaoTypeCode,
    String? airlineCode,
    String? airlineName,
    double? cruiseSpeedMph,
    double? cruiseAltitudeFt,
  }) {
    return Aircraft(
      model: model ?? this.model,
      tailNumber: tailNumber ?? this.tailNumber,
      icaoTypeCode: icaoTypeCode ?? this.icaoTypeCode,
      airlineCode: airlineCode ?? this.airlineCode,
      airlineName: airlineName ?? this.airlineName,
      cruiseSpeedMph: cruiseSpeedMph ?? this.cruiseSpeedMph,
      cruiseAltitudeFt: cruiseAltitudeFt ?? this.cruiseAltitudeFt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'model': model,
      if (tailNumber != null) 'tailNumber': tailNumber,
      if (icaoTypeCode != null) 'icaoTypeCode': icaoTypeCode,
      if (airlineCode != null) 'airlineCode': airlineCode,
      if (airlineName != null) 'airlineName': airlineName,
      if (cruiseSpeedMph != null) 'cruiseSpeedMph': cruiseSpeedMph,
      if (cruiseAltitudeFt != null) 'cruiseAltitudeFt': cruiseAltitudeFt,
    };
  }

  factory Aircraft.fromJson(Map<String, dynamic> json) {
    return Aircraft(
      model: json['model'] as String,
      tailNumber: json['tailNumber'] as String?,
      icaoTypeCode: json['icaoTypeCode'] as String?,
      airlineCode: json['airlineCode'] as String?,
      airlineName: json['airlineName'] as String?,
      cruiseSpeedMph: (json['cruiseSpeedMph'] as num?)?.toDouble(),
      cruiseAltitudeFt: (json['cruiseAltitudeFt'] as num?)?.toDouble(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Aircraft &&
        other.model == model &&
        other.tailNumber == tailNumber &&
        other.icaoTypeCode == icaoTypeCode &&
        other.airlineCode == airlineCode &&
        other.airlineName == airlineName &&
        other.cruiseSpeedMph == cruiseSpeedMph &&
        other.cruiseAltitudeFt == cruiseAltitudeFt;
  }

  @override
  int get hashCode => Object.hash(
        model,
        tailNumber,
        icaoTypeCode,
        airlineCode,
        airlineName,
        cruiseSpeedMph,
        cruiseAltitudeFt,
      );

  @override
  String toString() =>
      'Aircraft($model${tailNumber != null ? ', tail: $tailNumber' : ''})';
}
