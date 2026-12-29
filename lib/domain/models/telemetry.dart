/// Real-time or offline dead-reckoning positional telemetry for an active flight.
class Telemetry {
  const Telemetry({
    required this.latitude,
    required this.longitude,
    required this.progressFraction,
    required this.recordedAt,
    this.altitudeFt,
    this.groundSpeedMph,
    this.headingDegrees,
    this.verticalRateFpm,
    this.distanceFlownMiles,
    this.distanceRemainingMiles,
    this.estimatedTimeRemainingMinutes,
    this.runwayQueuePosition,
    this.isDeadReckoning = false,
  });

  /// Current aircraft latitude in decimal degrees (`-90.0` to `90.0`).
  final double latitude;

  /// Current aircraft longitude in decimal degrees (`-180.0` to `180.0`).
  final double longitude;

  /// Normalized completion progress along the great-circle route (`0.0` to `1.0`).
  final double progressFraction;

  /// Current barometric/GPS altitude in feet (e.g. `38000`).
  final double? altitudeFt;

  /// Current groundspeed in statute miles per hour (e.g. `540`).
  final double? groundSpeedMph;

  /// True track/heading in degrees (`0.0` to `360.0`).
  final double? headingDegrees;

  /// Climb or descent vertical speed in feet per minute (`> 0` climbing, `< 0` descending).
  final double? verticalRateFpm;

  /// Distance covered along the great-circle arc in statute miles.
  final double? distanceFlownMiles;

  /// Remaining great-circle distance to destination in statute miles.
  final double? distanceRemainingMiles;

  /// Estimated remaining flight duration in minutes.
  final int? estimatedTimeRemainingMinutes;

  /// Departure runway queue position during Phase 7 (Taxiing & Departure).
  final int? runwayQueuePosition;

  /// `true` when telemetry is interpolated offline via the Haversine engine
  /// instead of live ADS-B/satellite feeds.
  final bool isDeadReckoning;

  /// UTC timestamp when this telemetry sample was recorded or interpolated.
  final DateTime recordedAt;

  /// Clamped completion percentage (`0` to `100`) for progress indicators.
  double get progressPercent => (progressFraction.clamp(0.0, 1.0)) * 100.0;

  /// Flight level shorthand when above 18,000 ft (e.g. `FL380`).
  String? get flightLevelLabel {
    final alt = altitudeFt;
    if (alt == null || alt < 18000) return null;
    return 'FL${(alt / 100).round()}';
  }

  Telemetry copyWith({
    double? latitude,
    double? longitude,
    double? progressFraction,
    double? altitudeFt,
    double? groundSpeedMph,
    double? headingDegrees,
    double? verticalRateFpm,
    double? distanceFlownMiles,
    double? distanceRemainingMiles,
    int? estimatedTimeRemainingMinutes,
    int? runwayQueuePosition,
    bool? isDeadReckoning,
    DateTime? recordedAt,
  }) {
    return Telemetry(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      progressFraction: progressFraction ?? this.progressFraction,
      altitudeFt: altitudeFt ?? this.altitudeFt,
      groundSpeedMph: groundSpeedMph ?? this.groundSpeedMph,
      headingDegrees: headingDegrees ?? this.headingDegrees,
      verticalRateFpm: verticalRateFpm ?? this.verticalRateFpm,
      distanceFlownMiles: distanceFlownMiles ?? this.distanceFlownMiles,
      distanceRemainingMiles:
          distanceRemainingMiles ?? this.distanceRemainingMiles,
      estimatedTimeRemainingMinutes:
          estimatedTimeRemainingMinutes ?? this.estimatedTimeRemainingMinutes,
      runwayQueuePosition: runwayQueuePosition ?? this.runwayQueuePosition,
      isDeadReckoning: isDeadReckoning ?? this.isDeadReckoning,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'latitude': latitude,
      'longitude': longitude,
      'progressFraction': progressFraction,
      if (altitudeFt != null) 'altitudeFt': altitudeFt,
      if (groundSpeedMph != null) 'groundSpeedMph': groundSpeedMph,
      if (headingDegrees != null) 'headingDegrees': headingDegrees,
      if (verticalRateFpm != null) 'verticalRateFpm': verticalRateFpm,
      if (distanceFlownMiles != null) 'distanceFlownMiles': distanceFlownMiles,
      if (distanceRemainingMiles != null)
        'distanceRemainingMiles': distanceRemainingMiles,
      if (estimatedTimeRemainingMinutes != null)
        'estimatedTimeRemainingMinutes': estimatedTimeRemainingMinutes,
      if (runwayQueuePosition != null)
        'runwayQueuePosition': runwayQueuePosition,
      'isDeadReckoning': isDeadReckoning,
      'recordedAt': recordedAt.toUtc().toIso8601String(),
    };
  }

  factory Telemetry.fromJson(Map<String, dynamic> json) {
    return Telemetry(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      progressFraction: (json['progressFraction'] as num).toDouble(),
      altitudeFt: (json['altitudeFt'] as num?)?.toDouble(),
      groundSpeedMph: (json['groundSpeedMph'] as num?)?.toDouble(),
      headingDegrees: (json['headingDegrees'] as num?)?.toDouble(),
      verticalRateFpm: (json['verticalRateFpm'] as num?)?.toDouble(),
      distanceFlownMiles: (json['distanceFlownMiles'] as num?)?.toDouble(),
      distanceRemainingMiles:
          (json['distanceRemainingMiles'] as num?)?.toDouble(),
      estimatedTimeRemainingMinutes:
          (json['estimatedTimeRemainingMinutes'] as num?)?.toInt(),
      runwayQueuePosition: (json['runwayQueuePosition'] as num?)?.toInt(),
      isDeadReckoning: (json['isDeadReckoning'] as bool?) ?? false,
      recordedAt: DateTime.parse(json['recordedAt'] as String).toUtc(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Telemetry &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.progressFraction == progressFraction &&
        other.altitudeFt == altitudeFt &&
        other.groundSpeedMph == groundSpeedMph &&
        other.headingDegrees == headingDegrees &&
        other.verticalRateFpm == verticalRateFpm &&
        other.distanceFlownMiles == distanceFlownMiles &&
        other.distanceRemainingMiles == distanceRemainingMiles &&
        other.estimatedTimeRemainingMinutes == estimatedTimeRemainingMinutes &&
        other.runwayQueuePosition == runwayQueuePosition &&
        other.isDeadReckoning == isDeadReckoning &&
        other.recordedAt == recordedAt;
  }

  @override
  int get hashCode => Object.hash(
        latitude,
        longitude,
        progressFraction,
        altitudeFt,
        groundSpeedMph,
        headingDegrees,
        verticalRateFpm,
        distanceFlownMiles,
        distanceRemainingMiles,
        estimatedTimeRemainingMinutes,
        runwayQueuePosition,
        isDeadReckoning,
        recordedAt,
      );

  @override
  String toString() =>
      'Telemetry(lat: $latitude, lon: $longitude, progress: ${(progressPercent).toStringAsFixed(1)}%, deadReckoning: $isDeadReckoning)';
}
