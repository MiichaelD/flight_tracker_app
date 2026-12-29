/// Represents an airport with geographic coordinates and timezone metadata
/// used for departure-board presentation and great-circle calculations.
class Airport {
  const Airport({
    required this.iataCode,
    required this.name,
    required this.city,
    required this.countryCode,
    required this.latitude,
    required this.longitude,
    required this.timezoneId,
    this.icaoCode,
    this.utcOffsetMinutes,
  });

  /// 3-letter IATA airport code (e.g. `SFO`, `LHR`).
  final String iataCode;

  /// Optional 4-letter ICAO airport code (e.g. `KSFO`, `EGLL`).
  final String? icaoCode;

  /// Full airport name (e.g. `San Francisco International Airport`).
  final String name;

  /// Primary city served (e.g. `San Francisco`).
  final String city;

  /// ISO 3166-1 alpha-2 country code (e.g. `US`, `GB`).
  final String countryCode;

  /// WGS84 latitude in decimal degrees (`-90.0` to `90.0`).
  final double latitude;

  /// WGS84 longitude in decimal degrees (`-180.0` to `180.0`).
  final double longitude;

  /// IANA timezone identifier (e.g. `America/Los_Angeles`, `Europe/London`).
  final String timezoneId;

  /// Cached UTC offset in minutes for offline local-time formatting.
  final int? utcOffsetMinutes;

  Airport copyWith({
    String? iataCode,
    String? icaoCode,
    String? name,
    String? city,
    String? countryCode,
    double? latitude,
    double? longitude,
    String? timezoneId,
    int? utcOffsetMinutes,
  }) {
    return Airport(
      iataCode: iataCode ?? this.iataCode,
      icaoCode: icaoCode ?? this.icaoCode,
      name: name ?? this.name,
      city: city ?? this.city,
      countryCode: countryCode ?? this.countryCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timezoneId: timezoneId ?? this.timezoneId,
      utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'iataCode': iataCode,
      if (icaoCode != null) 'icaoCode': icaoCode,
      'name': name,
      'city': city,
      'countryCode': countryCode,
      'latitude': latitude,
      'longitude': longitude,
      'timezoneId': timezoneId,
      if (utcOffsetMinutes != null) 'utcOffsetMinutes': utcOffsetMinutes,
    };
  }

  factory Airport.fromJson(Map<String, dynamic> json) {
    return Airport(
      iataCode: (json['iataCode'] as String).toUpperCase(),
      icaoCode: (json['icaoCode'] as String?)?.toUpperCase(),
      name: json['name'] as String,
      city: json['city'] as String,
      countryCode: (json['countryCode'] as String).toUpperCase(),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timezoneId: json['timezoneId'] as String,
      utcOffsetMinutes: (json['utcOffsetMinutes'] as num?)?.toInt(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Airport &&
        other.iataCode == iataCode &&
        other.icaoCode == icaoCode &&
        other.name == name &&
        other.city == city &&
        other.countryCode == countryCode &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.timezoneId == timezoneId &&
        other.utcOffsetMinutes == utcOffsetMinutes;
  }

  @override
  int get hashCode => Object.hash(
        iataCode,
        icaoCode,
        name,
        city,
        countryCode,
        latitude,
        longitude,
        timezoneId,
        utcOffsetMinutes,
      );

  @override
  String toString() => 'Airport($iataCode, $city, $countryCode)';
}
