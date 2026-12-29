// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AirportsTableTable extends AirportsTable
    with TableInfo<$AirportsTableTable, AirportRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AirportsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _iataCodeMeta = const VerificationMeta(
    'iataCode',
  );
  @override
  late final GeneratedColumn<String> iataCode = GeneratedColumn<String>(
    'iata_code',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _icaoCodeMeta = const VerificationMeta(
    'icaoCode',
  );
  @override
  late final GeneratedColumn<String> icaoCode = GeneratedColumn<String>(
    'icao_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
    'city',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countryCodeMeta = const VerificationMeta(
    'countryCode',
  );
  @override
  late final GeneratedColumn<String> countryCode = GeneratedColumn<String>(
    'country_code',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 2,
      maxTextLength: 2,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timezoneIdMeta = const VerificationMeta(
    'timezoneId',
  );
  @override
  late final GeneratedColumn<String> timezoneId = GeneratedColumn<String>(
    'timezone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _utcOffsetMinutesMeta = const VerificationMeta(
    'utcOffsetMinutes',
  );
  @override
  late final GeneratedColumn<int> utcOffsetMinutes = GeneratedColumn<int>(
    'utc_offset_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    iataCode,
    icaoCode,
    name,
    city,
    countryCode,
    latitude,
    longitude,
    timezoneId,
    utcOffsetMinutes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'airports';
  @override
  VerificationContext validateIntegrity(
    Insertable<AirportRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('iata_code')) {
      context.handle(
        _iataCodeMeta,
        iataCode.isAcceptableOrUnknown(data['iata_code']!, _iataCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_iataCodeMeta);
    }
    if (data.containsKey('icao_code')) {
      context.handle(
        _icaoCodeMeta,
        icaoCode.isAcceptableOrUnknown(data['icao_code']!, _icaoCodeMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('city')) {
      context.handle(
        _cityMeta,
        city.isAcceptableOrUnknown(data['city']!, _cityMeta),
      );
    } else if (isInserting) {
      context.missing(_cityMeta);
    }
    if (data.containsKey('country_code')) {
      context.handle(
        _countryCodeMeta,
        countryCode.isAcceptableOrUnknown(
          data['country_code']!,
          _countryCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countryCodeMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('timezone_id')) {
      context.handle(
        _timezoneIdMeta,
        timezoneId.isAcceptableOrUnknown(data['timezone_id']!, _timezoneIdMeta),
      );
    } else if (isInserting) {
      context.missing(_timezoneIdMeta);
    }
    if (data.containsKey('utc_offset_minutes')) {
      context.handle(
        _utcOffsetMinutesMeta,
        utcOffsetMinutes.isAcceptableOrUnknown(
          data['utc_offset_minutes']!,
          _utcOffsetMinutesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {iataCode};
  @override
  AirportRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AirportRow(
      iataCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}iata_code'],
      )!,
      icaoCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icao_code'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      city: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city'],
      )!,
      countryCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_code'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
      timezoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone_id'],
      )!,
      utcOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}utc_offset_minutes'],
      ),
    );
  }

  @override
  $AirportsTableTable createAlias(String alias) {
    return $AirportsTableTable(attachedDatabase, alias);
  }
}

class AirportRow extends DataClass implements Insertable<AirportRow> {
  final String iataCode;
  final String? icaoCode;
  final String name;
  final String city;
  final String countryCode;
  final double latitude;
  final double longitude;
  final String timezoneId;
  final int? utcOffsetMinutes;
  const AirportRow({
    required this.iataCode,
    this.icaoCode,
    required this.name,
    required this.city,
    required this.countryCode,
    required this.latitude,
    required this.longitude,
    required this.timezoneId,
    this.utcOffsetMinutes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['iata_code'] = Variable<String>(iataCode);
    if (!nullToAbsent || icaoCode != null) {
      map['icao_code'] = Variable<String>(icaoCode);
    }
    map['name'] = Variable<String>(name);
    map['city'] = Variable<String>(city);
    map['country_code'] = Variable<String>(countryCode);
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    map['timezone_id'] = Variable<String>(timezoneId);
    if (!nullToAbsent || utcOffsetMinutes != null) {
      map['utc_offset_minutes'] = Variable<int>(utcOffsetMinutes);
    }
    return map;
  }

  AirportsTableCompanion toCompanion(bool nullToAbsent) {
    return AirportsTableCompanion(
      iataCode: Value(iataCode),
      icaoCode: icaoCode == null && nullToAbsent
          ? const Value.absent()
          : Value(icaoCode),
      name: Value(name),
      city: Value(city),
      countryCode: Value(countryCode),
      latitude: Value(latitude),
      longitude: Value(longitude),
      timezoneId: Value(timezoneId),
      utcOffsetMinutes: utcOffsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(utcOffsetMinutes),
    );
  }

  factory AirportRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AirportRow(
      iataCode: serializer.fromJson<String>(json['iataCode']),
      icaoCode: serializer.fromJson<String?>(json['icaoCode']),
      name: serializer.fromJson<String>(json['name']),
      city: serializer.fromJson<String>(json['city']),
      countryCode: serializer.fromJson<String>(json['countryCode']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      timezoneId: serializer.fromJson<String>(json['timezoneId']),
      utcOffsetMinutes: serializer.fromJson<int?>(json['utcOffsetMinutes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'iataCode': serializer.toJson<String>(iataCode),
      'icaoCode': serializer.toJson<String?>(icaoCode),
      'name': serializer.toJson<String>(name),
      'city': serializer.toJson<String>(city),
      'countryCode': serializer.toJson<String>(countryCode),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'timezoneId': serializer.toJson<String>(timezoneId),
      'utcOffsetMinutes': serializer.toJson<int?>(utcOffsetMinutes),
    };
  }

  AirportRow copyWith({
    String? iataCode,
    Value<String?> icaoCode = const Value.absent(),
    String? name,
    String? city,
    String? countryCode,
    double? latitude,
    double? longitude,
    String? timezoneId,
    Value<int?> utcOffsetMinutes = const Value.absent(),
  }) => AirportRow(
    iataCode: iataCode ?? this.iataCode,
    icaoCode: icaoCode.present ? icaoCode.value : this.icaoCode,
    name: name ?? this.name,
    city: city ?? this.city,
    countryCode: countryCode ?? this.countryCode,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    timezoneId: timezoneId ?? this.timezoneId,
    utcOffsetMinutes: utcOffsetMinutes.present
        ? utcOffsetMinutes.value
        : this.utcOffsetMinutes,
  );
  AirportRow copyWithCompanion(AirportsTableCompanion data) {
    return AirportRow(
      iataCode: data.iataCode.present ? data.iataCode.value : this.iataCode,
      icaoCode: data.icaoCode.present ? data.icaoCode.value : this.icaoCode,
      name: data.name.present ? data.name.value : this.name,
      city: data.city.present ? data.city.value : this.city,
      countryCode: data.countryCode.present
          ? data.countryCode.value
          : this.countryCode,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      timezoneId: data.timezoneId.present
          ? data.timezoneId.value
          : this.timezoneId,
      utcOffsetMinutes: data.utcOffsetMinutes.present
          ? data.utcOffsetMinutes.value
          : this.utcOffsetMinutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AirportRow(')
          ..write('iataCode: $iataCode, ')
          ..write('icaoCode: $icaoCode, ')
          ..write('name: $name, ')
          ..write('city: $city, ')
          ..write('countryCode: $countryCode, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('timezoneId: $timezoneId, ')
          ..write('utcOffsetMinutes: $utcOffsetMinutes')
          ..write(')'))
        .toString();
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
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AirportRow &&
          other.iataCode == this.iataCode &&
          other.icaoCode == this.icaoCode &&
          other.name == this.name &&
          other.city == this.city &&
          other.countryCode == this.countryCode &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.timezoneId == this.timezoneId &&
          other.utcOffsetMinutes == this.utcOffsetMinutes);
}

class AirportsTableCompanion extends UpdateCompanion<AirportRow> {
  final Value<String> iataCode;
  final Value<String?> icaoCode;
  final Value<String> name;
  final Value<String> city;
  final Value<String> countryCode;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<String> timezoneId;
  final Value<int?> utcOffsetMinutes;
  final Value<int> rowid;
  const AirportsTableCompanion({
    this.iataCode = const Value.absent(),
    this.icaoCode = const Value.absent(),
    this.name = const Value.absent(),
    this.city = const Value.absent(),
    this.countryCode = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.timezoneId = const Value.absent(),
    this.utcOffsetMinutes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AirportsTableCompanion.insert({
    required String iataCode,
    this.icaoCode = const Value.absent(),
    required String name,
    required String city,
    required String countryCode,
    required double latitude,
    required double longitude,
    required String timezoneId,
    this.utcOffsetMinutes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : iataCode = Value(iataCode),
       name = Value(name),
       city = Value(city),
       countryCode = Value(countryCode),
       latitude = Value(latitude),
       longitude = Value(longitude),
       timezoneId = Value(timezoneId);
  static Insertable<AirportRow> custom({
    Expression<String>? iataCode,
    Expression<String>? icaoCode,
    Expression<String>? name,
    Expression<String>? city,
    Expression<String>? countryCode,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? timezoneId,
    Expression<int>? utcOffsetMinutes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (iataCode != null) 'iata_code': iataCode,
      if (icaoCode != null) 'icao_code': icaoCode,
      if (name != null) 'name': name,
      if (city != null) 'city': city,
      if (countryCode != null) 'country_code': countryCode,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (timezoneId != null) 'timezone_id': timezoneId,
      if (utcOffsetMinutes != null) 'utc_offset_minutes': utcOffsetMinutes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AirportsTableCompanion copyWith({
    Value<String>? iataCode,
    Value<String?>? icaoCode,
    Value<String>? name,
    Value<String>? city,
    Value<String>? countryCode,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<String>? timezoneId,
    Value<int?>? utcOffsetMinutes,
    Value<int>? rowid,
  }) {
    return AirportsTableCompanion(
      iataCode: iataCode ?? this.iataCode,
      icaoCode: icaoCode ?? this.icaoCode,
      name: name ?? this.name,
      city: city ?? this.city,
      countryCode: countryCode ?? this.countryCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timezoneId: timezoneId ?? this.timezoneId,
      utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (iataCode.present) {
      map['iata_code'] = Variable<String>(iataCode.value);
    }
    if (icaoCode.present) {
      map['icao_code'] = Variable<String>(icaoCode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (countryCode.present) {
      map['country_code'] = Variable<String>(countryCode.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (timezoneId.present) {
      map['timezone_id'] = Variable<String>(timezoneId.value);
    }
    if (utcOffsetMinutes.present) {
      map['utc_offset_minutes'] = Variable<int>(utcOffsetMinutes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AirportsTableCompanion(')
          ..write('iataCode: $iataCode, ')
          ..write('icaoCode: $icaoCode, ')
          ..write('name: $name, ')
          ..write('city: $city, ')
          ..write('countryCode: $countryCode, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('timezoneId: $timezoneId, ')
          ..write('utcOffsetMinutes: $utcOffsetMinutes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FlightsTableTable extends FlightsTable
    with TableInfo<$FlightsTableTable, FlightRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FlightsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _airlineCodeMeta = const VerificationMeta(
    'airlineCode',
  );
  @override
  late final GeneratedColumn<String> airlineCode = GeneratedColumn<String>(
    'airline_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flightNumberMeta = const VerificationMeta(
    'flightNumber',
  );
  @override
  late final GeneratedColumn<String> flightNumber = GeneratedColumn<String>(
    'flight_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originIataMeta = const VerificationMeta(
    'originIata',
  );
  @override
  late final GeneratedColumn<String> originIata = GeneratedColumn<String>(
    'origin_iata',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES airports (iata_code)',
    ),
  );
  static const VerificationMeta _destinationIataMeta = const VerificationMeta(
    'destinationIata',
  );
  @override
  late final GeneratedColumn<String> destinationIata = GeneratedColumn<String>(
    'destination_iata',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 3,
      maxTextLength: 3,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES airports (iata_code)',
    ),
  );
  static const VerificationMeta _scheduledDepartureUtcMeta =
      const VerificationMeta('scheduledDepartureUtc');
  @override
  late final GeneratedColumn<DateTime> scheduledDepartureUtc =
      GeneratedColumn<DateTime>(
        'scheduled_departure_utc',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _scheduledArrivalUtcMeta =
      const VerificationMeta('scheduledArrivalUtc');
  @override
  late final GeneratedColumn<DateTime> scheduledArrivalUtc =
      GeneratedColumn<DateTime>(
        'scheduled_arrival_utc',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _phaseMeta = const VerificationMeta('phase');
  @override
  late final GeneratedColumn<String> phase = GeneratedColumn<String>(
    'phase',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _distanceMilesMeta = const VerificationMeta(
    'distanceMiles',
  );
  @override
  late final GeneratedColumn<double> distanceMiles = GeneratedColumn<double>(
    'distance_miles',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtUtcMeta = const VerificationMeta(
    'createdAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> createdAtUtc = GeneratedColumn<DateTime>(
    'created_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtUtcMeta = const VerificationMeta(
    'updatedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAtUtc = GeneratedColumn<DateTime>(
    'updated_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncModifiedAtUtcMeta = const VerificationMeta(
    'syncModifiedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> syncModifiedAtUtc =
      GeneratedColumn<DateTime>(
        'sync_modified_at_utc',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _syncDeviceIdMeta = const VerificationMeta(
    'syncDeviceId',
  );
  @override
  late final GeneratedColumn<String> syncDeviceId = GeneratedColumn<String>(
    'sync_device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncRevisionMeta = const VerificationMeta(
    'syncRevision',
  );
  @override
  late final GeneratedColumn<int> syncRevision = GeneratedColumn<int>(
    'sync_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    airlineCode,
    flightNumber,
    originIata,
    destinationIata,
    scheduledDepartureUtc,
    scheduledArrivalUtc,
    phase,
    severity,
    distanceMiles,
    isArchived,
    isDeleted,
    createdAtUtc,
    updatedAtUtc,
    syncModifiedAtUtc,
    syncDeviceId,
    syncRevision,
    payloadJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'flights';
  @override
  VerificationContext validateIntegrity(
    Insertable<FlightRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('airline_code')) {
      context.handle(
        _airlineCodeMeta,
        airlineCode.isAcceptableOrUnknown(
          data['airline_code']!,
          _airlineCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_airlineCodeMeta);
    }
    if (data.containsKey('flight_number')) {
      context.handle(
        _flightNumberMeta,
        flightNumber.isAcceptableOrUnknown(
          data['flight_number']!,
          _flightNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_flightNumberMeta);
    }
    if (data.containsKey('origin_iata')) {
      context.handle(
        _originIataMeta,
        originIata.isAcceptableOrUnknown(data['origin_iata']!, _originIataMeta),
      );
    } else if (isInserting) {
      context.missing(_originIataMeta);
    }
    if (data.containsKey('destination_iata')) {
      context.handle(
        _destinationIataMeta,
        destinationIata.isAcceptableOrUnknown(
          data['destination_iata']!,
          _destinationIataMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_destinationIataMeta);
    }
    if (data.containsKey('scheduled_departure_utc')) {
      context.handle(
        _scheduledDepartureUtcMeta,
        scheduledDepartureUtc.isAcceptableOrUnknown(
          data['scheduled_departure_utc']!,
          _scheduledDepartureUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledDepartureUtcMeta);
    }
    if (data.containsKey('scheduled_arrival_utc')) {
      context.handle(
        _scheduledArrivalUtcMeta,
        scheduledArrivalUtc.isAcceptableOrUnknown(
          data['scheduled_arrival_utc']!,
          _scheduledArrivalUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledArrivalUtcMeta);
    }
    if (data.containsKey('phase')) {
      context.handle(
        _phaseMeta,
        phase.isAcceptableOrUnknown(data['phase']!, _phaseMeta),
      );
    } else if (isInserting) {
      context.missing(_phaseMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('distance_miles')) {
      context.handle(
        _distanceMilesMeta,
        distanceMiles.isAcceptableOrUnknown(
          data['distance_miles']!,
          _distanceMilesMeta,
        ),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('created_at_utc')) {
      context.handle(
        _createdAtUtcMeta,
        createdAtUtc.isAcceptableOrUnknown(
          data['created_at_utc']!,
          _createdAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtUtcMeta);
    }
    if (data.containsKey('updated_at_utc')) {
      context.handle(
        _updatedAtUtcMeta,
        updatedAtUtc.isAcceptableOrUnknown(
          data['updated_at_utc']!,
          _updatedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMeta);
    }
    if (data.containsKey('sync_modified_at_utc')) {
      context.handle(
        _syncModifiedAtUtcMeta,
        syncModifiedAtUtc.isAcceptableOrUnknown(
          data['sync_modified_at_utc']!,
          _syncModifiedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_syncModifiedAtUtcMeta);
    }
    if (data.containsKey('sync_device_id')) {
      context.handle(
        _syncDeviceIdMeta,
        syncDeviceId.isAcceptableOrUnknown(
          data['sync_device_id']!,
          _syncDeviceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_syncDeviceIdMeta);
    }
    if (data.containsKey('sync_revision')) {
      context.handle(
        _syncRevisionMeta,
        syncRevision.isAcceptableOrUnknown(
          data['sync_revision']!,
          _syncRevisionMeta,
        ),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FlightRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FlightRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      airlineCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}airline_code'],
      )!,
      flightNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flight_number'],
      )!,
      originIata: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin_iata'],
      )!,
      destinationIata: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}destination_iata'],
      )!,
      scheduledDepartureUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_departure_utc'],
      )!,
      scheduledArrivalUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_arrival_utc'],
      )!,
      phase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phase'],
      )!,
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}severity'],
      )!,
      distanceMiles: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}distance_miles'],
      ),
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      createdAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at_utc'],
      )!,
      updatedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at_utc'],
      )!,
      syncModifiedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sync_modified_at_utc'],
      )!,
      syncDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_device_id'],
      )!,
      syncRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_revision'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
    );
  }

  @override
  $FlightsTableTable createAlias(String alias) {
    return $FlightsTableTable(attachedDatabase, alias);
  }
}

class FlightRow extends DataClass implements Insertable<FlightRow> {
  final String id;
  final String airlineCode;
  final String flightNumber;
  final String originIata;
  final String destinationIata;
  final DateTime scheduledDepartureUtc;
  final DateTime scheduledArrivalUtc;
  final String phase;
  final String severity;
  final double? distanceMiles;
  final bool isArchived;
  final bool isDeleted;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;
  final DateTime syncModifiedAtUtc;
  final String syncDeviceId;
  final int syncRevision;
  final String payloadJson;
  const FlightRow({
    required this.id,
    required this.airlineCode,
    required this.flightNumber,
    required this.originIata,
    required this.destinationIata,
    required this.scheduledDepartureUtc,
    required this.scheduledArrivalUtc,
    required this.phase,
    required this.severity,
    this.distanceMiles,
    required this.isArchived,
    required this.isDeleted,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    required this.syncModifiedAtUtc,
    required this.syncDeviceId,
    required this.syncRevision,
    required this.payloadJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['airline_code'] = Variable<String>(airlineCode);
    map['flight_number'] = Variable<String>(flightNumber);
    map['origin_iata'] = Variable<String>(originIata);
    map['destination_iata'] = Variable<String>(destinationIata);
    map['scheduled_departure_utc'] = Variable<DateTime>(scheduledDepartureUtc);
    map['scheduled_arrival_utc'] = Variable<DateTime>(scheduledArrivalUtc);
    map['phase'] = Variable<String>(phase);
    map['severity'] = Variable<String>(severity);
    if (!nullToAbsent || distanceMiles != null) {
      map['distance_miles'] = Variable<double>(distanceMiles);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['created_at_utc'] = Variable<DateTime>(createdAtUtc);
    map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc);
    map['sync_modified_at_utc'] = Variable<DateTime>(syncModifiedAtUtc);
    map['sync_device_id'] = Variable<String>(syncDeviceId);
    map['sync_revision'] = Variable<int>(syncRevision);
    map['payload_json'] = Variable<String>(payloadJson);
    return map;
  }

  FlightsTableCompanion toCompanion(bool nullToAbsent) {
    return FlightsTableCompanion(
      id: Value(id),
      airlineCode: Value(airlineCode),
      flightNumber: Value(flightNumber),
      originIata: Value(originIata),
      destinationIata: Value(destinationIata),
      scheduledDepartureUtc: Value(scheduledDepartureUtc),
      scheduledArrivalUtc: Value(scheduledArrivalUtc),
      phase: Value(phase),
      severity: Value(severity),
      distanceMiles: distanceMiles == null && nullToAbsent
          ? const Value.absent()
          : Value(distanceMiles),
      isArchived: Value(isArchived),
      isDeleted: Value(isDeleted),
      createdAtUtc: Value(createdAtUtc),
      updatedAtUtc: Value(updatedAtUtc),
      syncModifiedAtUtc: Value(syncModifiedAtUtc),
      syncDeviceId: Value(syncDeviceId),
      syncRevision: Value(syncRevision),
      payloadJson: Value(payloadJson),
    );
  }

  factory FlightRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FlightRow(
      id: serializer.fromJson<String>(json['id']),
      airlineCode: serializer.fromJson<String>(json['airlineCode']),
      flightNumber: serializer.fromJson<String>(json['flightNumber']),
      originIata: serializer.fromJson<String>(json['originIata']),
      destinationIata: serializer.fromJson<String>(json['destinationIata']),
      scheduledDepartureUtc: serializer.fromJson<DateTime>(
        json['scheduledDepartureUtc'],
      ),
      scheduledArrivalUtc: serializer.fromJson<DateTime>(
        json['scheduledArrivalUtc'],
      ),
      phase: serializer.fromJson<String>(json['phase']),
      severity: serializer.fromJson<String>(json['severity']),
      distanceMiles: serializer.fromJson<double?>(json['distanceMiles']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      createdAtUtc: serializer.fromJson<DateTime>(json['createdAtUtc']),
      updatedAtUtc: serializer.fromJson<DateTime>(json['updatedAtUtc']),
      syncModifiedAtUtc: serializer.fromJson<DateTime>(
        json['syncModifiedAtUtc'],
      ),
      syncDeviceId: serializer.fromJson<String>(json['syncDeviceId']),
      syncRevision: serializer.fromJson<int>(json['syncRevision']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'airlineCode': serializer.toJson<String>(airlineCode),
      'flightNumber': serializer.toJson<String>(flightNumber),
      'originIata': serializer.toJson<String>(originIata),
      'destinationIata': serializer.toJson<String>(destinationIata),
      'scheduledDepartureUtc': serializer.toJson<DateTime>(
        scheduledDepartureUtc,
      ),
      'scheduledArrivalUtc': serializer.toJson<DateTime>(scheduledArrivalUtc),
      'phase': serializer.toJson<String>(phase),
      'severity': serializer.toJson<String>(severity),
      'distanceMiles': serializer.toJson<double?>(distanceMiles),
      'isArchived': serializer.toJson<bool>(isArchived),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'createdAtUtc': serializer.toJson<DateTime>(createdAtUtc),
      'updatedAtUtc': serializer.toJson<DateTime>(updatedAtUtc),
      'syncModifiedAtUtc': serializer.toJson<DateTime>(syncModifiedAtUtc),
      'syncDeviceId': serializer.toJson<String>(syncDeviceId),
      'syncRevision': serializer.toJson<int>(syncRevision),
      'payloadJson': serializer.toJson<String>(payloadJson),
    };
  }

  FlightRow copyWith({
    String? id,
    String? airlineCode,
    String? flightNumber,
    String? originIata,
    String? destinationIata,
    DateTime? scheduledDepartureUtc,
    DateTime? scheduledArrivalUtc,
    String? phase,
    String? severity,
    Value<double?> distanceMiles = const Value.absent(),
    bool? isArchived,
    bool? isDeleted,
    DateTime? createdAtUtc,
    DateTime? updatedAtUtc,
    DateTime? syncModifiedAtUtc,
    String? syncDeviceId,
    int? syncRevision,
    String? payloadJson,
  }) => FlightRow(
    id: id ?? this.id,
    airlineCode: airlineCode ?? this.airlineCode,
    flightNumber: flightNumber ?? this.flightNumber,
    originIata: originIata ?? this.originIata,
    destinationIata: destinationIata ?? this.destinationIata,
    scheduledDepartureUtc: scheduledDepartureUtc ?? this.scheduledDepartureUtc,
    scheduledArrivalUtc: scheduledArrivalUtc ?? this.scheduledArrivalUtc,
    phase: phase ?? this.phase,
    severity: severity ?? this.severity,
    distanceMiles: distanceMiles.present
        ? distanceMiles.value
        : this.distanceMiles,
    isArchived: isArchived ?? this.isArchived,
    isDeleted: isDeleted ?? this.isDeleted,
    createdAtUtc: createdAtUtc ?? this.createdAtUtc,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    syncModifiedAtUtc: syncModifiedAtUtc ?? this.syncModifiedAtUtc,
    syncDeviceId: syncDeviceId ?? this.syncDeviceId,
    syncRevision: syncRevision ?? this.syncRevision,
    payloadJson: payloadJson ?? this.payloadJson,
  );
  FlightRow copyWithCompanion(FlightsTableCompanion data) {
    return FlightRow(
      id: data.id.present ? data.id.value : this.id,
      airlineCode: data.airlineCode.present
          ? data.airlineCode.value
          : this.airlineCode,
      flightNumber: data.flightNumber.present
          ? data.flightNumber.value
          : this.flightNumber,
      originIata: data.originIata.present
          ? data.originIata.value
          : this.originIata,
      destinationIata: data.destinationIata.present
          ? data.destinationIata.value
          : this.destinationIata,
      scheduledDepartureUtc: data.scheduledDepartureUtc.present
          ? data.scheduledDepartureUtc.value
          : this.scheduledDepartureUtc,
      scheduledArrivalUtc: data.scheduledArrivalUtc.present
          ? data.scheduledArrivalUtc.value
          : this.scheduledArrivalUtc,
      phase: data.phase.present ? data.phase.value : this.phase,
      severity: data.severity.present ? data.severity.value : this.severity,
      distanceMiles: data.distanceMiles.present
          ? data.distanceMiles.value
          : this.distanceMiles,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      createdAtUtc: data.createdAtUtc.present
          ? data.createdAtUtc.value
          : this.createdAtUtc,
      updatedAtUtc: data.updatedAtUtc.present
          ? data.updatedAtUtc.value
          : this.updatedAtUtc,
      syncModifiedAtUtc: data.syncModifiedAtUtc.present
          ? data.syncModifiedAtUtc.value
          : this.syncModifiedAtUtc,
      syncDeviceId: data.syncDeviceId.present
          ? data.syncDeviceId.value
          : this.syncDeviceId,
      syncRevision: data.syncRevision.present
          ? data.syncRevision.value
          : this.syncRevision,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FlightRow(')
          ..write('id: $id, ')
          ..write('airlineCode: $airlineCode, ')
          ..write('flightNumber: $flightNumber, ')
          ..write('originIata: $originIata, ')
          ..write('destinationIata: $destinationIata, ')
          ..write('scheduledDepartureUtc: $scheduledDepartureUtc, ')
          ..write('scheduledArrivalUtc: $scheduledArrivalUtc, ')
          ..write('phase: $phase, ')
          ..write('severity: $severity, ')
          ..write('distanceMiles: $distanceMiles, ')
          ..write('isArchived: $isArchived, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('syncModifiedAtUtc: $syncModifiedAtUtc, ')
          ..write('syncDeviceId: $syncDeviceId, ')
          ..write('syncRevision: $syncRevision, ')
          ..write('payloadJson: $payloadJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    airlineCode,
    flightNumber,
    originIata,
    destinationIata,
    scheduledDepartureUtc,
    scheduledArrivalUtc,
    phase,
    severity,
    distanceMiles,
    isArchived,
    isDeleted,
    createdAtUtc,
    updatedAtUtc,
    syncModifiedAtUtc,
    syncDeviceId,
    syncRevision,
    payloadJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FlightRow &&
          other.id == this.id &&
          other.airlineCode == this.airlineCode &&
          other.flightNumber == this.flightNumber &&
          other.originIata == this.originIata &&
          other.destinationIata == this.destinationIata &&
          other.scheduledDepartureUtc == this.scheduledDepartureUtc &&
          other.scheduledArrivalUtc == this.scheduledArrivalUtc &&
          other.phase == this.phase &&
          other.severity == this.severity &&
          other.distanceMiles == this.distanceMiles &&
          other.isArchived == this.isArchived &&
          other.isDeleted == this.isDeleted &&
          other.createdAtUtc == this.createdAtUtc &&
          other.updatedAtUtc == this.updatedAtUtc &&
          other.syncModifiedAtUtc == this.syncModifiedAtUtc &&
          other.syncDeviceId == this.syncDeviceId &&
          other.syncRevision == this.syncRevision &&
          other.payloadJson == this.payloadJson);
}

class FlightsTableCompanion extends UpdateCompanion<FlightRow> {
  final Value<String> id;
  final Value<String> airlineCode;
  final Value<String> flightNumber;
  final Value<String> originIata;
  final Value<String> destinationIata;
  final Value<DateTime> scheduledDepartureUtc;
  final Value<DateTime> scheduledArrivalUtc;
  final Value<String> phase;
  final Value<String> severity;
  final Value<double?> distanceMiles;
  final Value<bool> isArchived;
  final Value<bool> isDeleted;
  final Value<DateTime> createdAtUtc;
  final Value<DateTime> updatedAtUtc;
  final Value<DateTime> syncModifiedAtUtc;
  final Value<String> syncDeviceId;
  final Value<int> syncRevision;
  final Value<String> payloadJson;
  final Value<int> rowid;
  const FlightsTableCompanion({
    this.id = const Value.absent(),
    this.airlineCode = const Value.absent(),
    this.flightNumber = const Value.absent(),
    this.originIata = const Value.absent(),
    this.destinationIata = const Value.absent(),
    this.scheduledDepartureUtc = const Value.absent(),
    this.scheduledArrivalUtc = const Value.absent(),
    this.phase = const Value.absent(),
    this.severity = const Value.absent(),
    this.distanceMiles = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.createdAtUtc = const Value.absent(),
    this.updatedAtUtc = const Value.absent(),
    this.syncModifiedAtUtc = const Value.absent(),
    this.syncDeviceId = const Value.absent(),
    this.syncRevision = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FlightsTableCompanion.insert({
    required String id,
    required String airlineCode,
    required String flightNumber,
    required String originIata,
    required String destinationIata,
    required DateTime scheduledDepartureUtc,
    required DateTime scheduledArrivalUtc,
    required String phase,
    required String severity,
    this.distanceMiles = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required DateTime createdAtUtc,
    required DateTime updatedAtUtc,
    required DateTime syncModifiedAtUtc,
    required String syncDeviceId,
    this.syncRevision = const Value.absent(),
    required String payloadJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       airlineCode = Value(airlineCode),
       flightNumber = Value(flightNumber),
       originIata = Value(originIata),
       destinationIata = Value(destinationIata),
       scheduledDepartureUtc = Value(scheduledDepartureUtc),
       scheduledArrivalUtc = Value(scheduledArrivalUtc),
       phase = Value(phase),
       severity = Value(severity),
       createdAtUtc = Value(createdAtUtc),
       updatedAtUtc = Value(updatedAtUtc),
       syncModifiedAtUtc = Value(syncModifiedAtUtc),
       syncDeviceId = Value(syncDeviceId),
       payloadJson = Value(payloadJson);
  static Insertable<FlightRow> custom({
    Expression<String>? id,
    Expression<String>? airlineCode,
    Expression<String>? flightNumber,
    Expression<String>? originIata,
    Expression<String>? destinationIata,
    Expression<DateTime>? scheduledDepartureUtc,
    Expression<DateTime>? scheduledArrivalUtc,
    Expression<String>? phase,
    Expression<String>? severity,
    Expression<double>? distanceMiles,
    Expression<bool>? isArchived,
    Expression<bool>? isDeleted,
    Expression<DateTime>? createdAtUtc,
    Expression<DateTime>? updatedAtUtc,
    Expression<DateTime>? syncModifiedAtUtc,
    Expression<String>? syncDeviceId,
    Expression<int>? syncRevision,
    Expression<String>? payloadJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (airlineCode != null) 'airline_code': airlineCode,
      if (flightNumber != null) 'flight_number': flightNumber,
      if (originIata != null) 'origin_iata': originIata,
      if (destinationIata != null) 'destination_iata': destinationIata,
      if (scheduledDepartureUtc != null)
        'scheduled_departure_utc': scheduledDepartureUtc,
      if (scheduledArrivalUtc != null)
        'scheduled_arrival_utc': scheduledArrivalUtc,
      if (phase != null) 'phase': phase,
      if (severity != null) 'severity': severity,
      if (distanceMiles != null) 'distance_miles': distanceMiles,
      if (isArchived != null) 'is_archived': isArchived,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (createdAtUtc != null) 'created_at_utc': createdAtUtc,
      if (updatedAtUtc != null) 'updated_at_utc': updatedAtUtc,
      if (syncModifiedAtUtc != null) 'sync_modified_at_utc': syncModifiedAtUtc,
      if (syncDeviceId != null) 'sync_device_id': syncDeviceId,
      if (syncRevision != null) 'sync_revision': syncRevision,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FlightsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? airlineCode,
    Value<String>? flightNumber,
    Value<String>? originIata,
    Value<String>? destinationIata,
    Value<DateTime>? scheduledDepartureUtc,
    Value<DateTime>? scheduledArrivalUtc,
    Value<String>? phase,
    Value<String>? severity,
    Value<double?>? distanceMiles,
    Value<bool>? isArchived,
    Value<bool>? isDeleted,
    Value<DateTime>? createdAtUtc,
    Value<DateTime>? updatedAtUtc,
    Value<DateTime>? syncModifiedAtUtc,
    Value<String>? syncDeviceId,
    Value<int>? syncRevision,
    Value<String>? payloadJson,
    Value<int>? rowid,
  }) {
    return FlightsTableCompanion(
      id: id ?? this.id,
      airlineCode: airlineCode ?? this.airlineCode,
      flightNumber: flightNumber ?? this.flightNumber,
      originIata: originIata ?? this.originIata,
      destinationIata: destinationIata ?? this.destinationIata,
      scheduledDepartureUtc:
          scheduledDepartureUtc ?? this.scheduledDepartureUtc,
      scheduledArrivalUtc: scheduledArrivalUtc ?? this.scheduledArrivalUtc,
      phase: phase ?? this.phase,
      severity: severity ?? this.severity,
      distanceMiles: distanceMiles ?? this.distanceMiles,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      syncModifiedAtUtc: syncModifiedAtUtc ?? this.syncModifiedAtUtc,
      syncDeviceId: syncDeviceId ?? this.syncDeviceId,
      syncRevision: syncRevision ?? this.syncRevision,
      payloadJson: payloadJson ?? this.payloadJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (airlineCode.present) {
      map['airline_code'] = Variable<String>(airlineCode.value);
    }
    if (flightNumber.present) {
      map['flight_number'] = Variable<String>(flightNumber.value);
    }
    if (originIata.present) {
      map['origin_iata'] = Variable<String>(originIata.value);
    }
    if (destinationIata.present) {
      map['destination_iata'] = Variable<String>(destinationIata.value);
    }
    if (scheduledDepartureUtc.present) {
      map['scheduled_departure_utc'] = Variable<DateTime>(
        scheduledDepartureUtc.value,
      );
    }
    if (scheduledArrivalUtc.present) {
      map['scheduled_arrival_utc'] = Variable<DateTime>(
        scheduledArrivalUtc.value,
      );
    }
    if (phase.present) {
      map['phase'] = Variable<String>(phase.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (distanceMiles.present) {
      map['distance_miles'] = Variable<double>(distanceMiles.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (createdAtUtc.present) {
      map['created_at_utc'] = Variable<DateTime>(createdAtUtc.value);
    }
    if (updatedAtUtc.present) {
      map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc.value);
    }
    if (syncModifiedAtUtc.present) {
      map['sync_modified_at_utc'] = Variable<DateTime>(syncModifiedAtUtc.value);
    }
    if (syncDeviceId.present) {
      map['sync_device_id'] = Variable<String>(syncDeviceId.value);
    }
    if (syncRevision.present) {
      map['sync_revision'] = Variable<int>(syncRevision.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FlightsTableCompanion(')
          ..write('id: $id, ')
          ..write('airlineCode: $airlineCode, ')
          ..write('flightNumber: $flightNumber, ')
          ..write('originIata: $originIata, ')
          ..write('destinationIata: $destinationIata, ')
          ..write('scheduledDepartureUtc: $scheduledDepartureUtc, ')
          ..write('scheduledArrivalUtc: $scheduledArrivalUtc, ')
          ..write('phase: $phase, ')
          ..write('severity: $severity, ')
          ..write('distanceMiles: $distanceMiles, ')
          ..write('isArchived: $isArchived, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('createdAtUtc: $createdAtUtc, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('syncModifiedAtUtc: $syncModifiedAtUtc, ')
          ..write('syncDeviceId: $syncDeviceId, ')
          ..write('syncRevision: $syncRevision, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetadataTableTable extends SyncMetadataTable
    with TableInfo<$SyncMetadataTableTable, SyncMetadataRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetadataTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtUtcMeta = const VerificationMeta(
    'updatedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAtUtc = GeneratedColumn<DateTime>(
    'updated_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAtUtc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncMetadataRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at_utc')) {
      context.handle(
        _updatedAtUtcMeta,
        updatedAtUtc.isAcceptableOrUnknown(
          data['updated_at_utc']!,
          _updatedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncMetadataRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetadataRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at_utc'],
      )!,
    );
  }

  @override
  $SyncMetadataTableTable createAlias(String alias) {
    return $SyncMetadataTableTable(attachedDatabase, alias);
  }
}

class SyncMetadataRow extends DataClass implements Insertable<SyncMetadataRow> {
  final String key;
  final String value;
  final DateTime updatedAtUtc;
  const SyncMetadataRow({
    required this.key,
    required this.value,
    required this.updatedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc);
    return map;
  }

  SyncMetadataTableCompanion toCompanion(bool nullToAbsent) {
    return SyncMetadataTableCompanion(
      key: Value(key),
      value: Value(value),
      updatedAtUtc: Value(updatedAtUtc),
    );
  }

  factory SyncMetadataRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetadataRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAtUtc: serializer.fromJson<DateTime>(json['updatedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAtUtc': serializer.toJson<DateTime>(updatedAtUtc),
    };
  }

  SyncMetadataRow copyWith({
    String? key,
    String? value,
    DateTime? updatedAtUtc,
  }) => SyncMetadataRow(
    key: key ?? this.key,
    value: value ?? this.value,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
  );
  SyncMetadataRow copyWithCompanion(SyncMetadataTableCompanion data) {
    return SyncMetadataRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAtUtc: data.updatedAtUtc.present
          ? data.updatedAtUtc.value
          : this.updatedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataRow(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAtUtc: $updatedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAtUtc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMetadataRow &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAtUtc == this.updatedAtUtc);
}

class SyncMetadataTableCompanion extends UpdateCompanion<SyncMetadataRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAtUtc;
  final Value<int> rowid;
  const SyncMetadataTableCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetadataTableCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAtUtc,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAtUtc = Value(updatedAtUtc);
  static Insertable<SyncMetadataRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAtUtc != null) 'updated_at_utc': updatedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncMetadataTableCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAtUtc,
    Value<int>? rowid,
  }) {
    return SyncMetadataTableCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAtUtc.present) {
      map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataTableCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAtUtc: $updatedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AirportsTableTable airportsTable = $AirportsTableTable(this);
  late final $FlightsTableTable flightsTable = $FlightsTableTable(this);
  late final $SyncMetadataTableTable syncMetadataTable =
      $SyncMetadataTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    airportsTable,
    flightsTable,
    syncMetadataTable,
  ];
}

typedef $$AirportsTableTableCreateCompanionBuilder =
    AirportsTableCompanion Function({
      required String iataCode,
      Value<String?> icaoCode,
      required String name,
      required String city,
      required String countryCode,
      required double latitude,
      required double longitude,
      required String timezoneId,
      Value<int?> utcOffsetMinutes,
      Value<int> rowid,
    });
typedef $$AirportsTableTableUpdateCompanionBuilder =
    AirportsTableCompanion Function({
      Value<String> iataCode,
      Value<String?> icaoCode,
      Value<String> name,
      Value<String> city,
      Value<String> countryCode,
      Value<double> latitude,
      Value<double> longitude,
      Value<String> timezoneId,
      Value<int?> utcOffsetMinutes,
      Value<int> rowid,
    });

final class $$AirportsTableTableReferences
    extends BaseReferences<_$AppDatabase, $AirportsTableTable, AirportRow> {
  $$AirportsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$FlightsTableTable, List<FlightRow>>
  _departingFlightsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.flightsTable,
    aliasName: 'airports__iata_code__flights__origin_iata',
  );

  $$FlightsTableTableProcessedTableManager get departingFlights {
    final manager = $$FlightsTableTableTableManager($_db, $_db.flightsTable)
        .filter(
          (f) => f.originIata.iataCode.sqlEquals(
            $_itemColumn<String>('iata_code')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(_departingFlightsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FlightsTableTable, List<FlightRow>>
  _arrivingFlightsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.flightsTable,
    aliasName: 'airports__iata_code__flights__destination_iata',
  );

  $$FlightsTableTableProcessedTableManager get arrivingFlights {
    final manager = $$FlightsTableTableTableManager($_db, $_db.flightsTable)
        .filter(
          (f) => f.destinationIata.iataCode.sqlEquals(
            $_itemColumn<String>('iata_code')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(_arrivingFlightsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AirportsTableTableFilterComposer
    extends Composer<_$AppDatabase, $AirportsTableTable> {
  $$AirportsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get iataCode => $composableBuilder(
    column: $table.iataCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icaoCode => $composableBuilder(
    column: $table.icaoCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> departingFlights(
    Expression<bool> Function($$FlightsTableTableFilterComposer f) f,
  ) {
    final $$FlightsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.iataCode,
      referencedTable: $db.flightsTable,
      getReferencedColumn: (t) => t.originIata,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlightsTableTableFilterComposer(
            $db: $db,
            $table: $db.flightsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> arrivingFlights(
    Expression<bool> Function($$FlightsTableTableFilterComposer f) f,
  ) {
    final $$FlightsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.iataCode,
      referencedTable: $db.flightsTable,
      getReferencedColumn: (t) => t.destinationIata,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlightsTableTableFilterComposer(
            $db: $db,
            $table: $db.flightsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AirportsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AirportsTableTable> {
  $$AirportsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get iataCode => $composableBuilder(
    column: $table.iataCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icaoCode => $composableBuilder(
    column: $table.icaoCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AirportsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AirportsTableTable> {
  $$AirportsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get iataCode =>
      $composableBuilder(column: $table.iataCode, builder: (column) => column);

  GeneratedColumn<String> get icaoCode =>
      $composableBuilder(column: $table.icaoCode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => column,
  );

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get timezoneId => $composableBuilder(
    column: $table.timezoneId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => column,
  );

  Expression<T> departingFlights<T extends Object>(
    Expression<T> Function($$FlightsTableTableAnnotationComposer a) f,
  ) {
    final $$FlightsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.iataCode,
      referencedTable: $db.flightsTable,
      getReferencedColumn: (t) => t.originIata,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlightsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.flightsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> arrivingFlights<T extends Object>(
    Expression<T> Function($$FlightsTableTableAnnotationComposer a) f,
  ) {
    final $$FlightsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.iataCode,
      referencedTable: $db.flightsTable,
      getReferencedColumn: (t) => t.destinationIata,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlightsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.flightsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AirportsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AirportsTableTable,
          AirportRow,
          $$AirportsTableTableFilterComposer,
          $$AirportsTableTableOrderingComposer,
          $$AirportsTableTableAnnotationComposer,
          $$AirportsTableTableCreateCompanionBuilder,
          $$AirportsTableTableUpdateCompanionBuilder,
          (AirportRow, $$AirportsTableTableReferences),
          AirportRow,
          PrefetchHooks Function({bool departingFlights, bool arrivingFlights})
        > {
  $$AirportsTableTableTableManager(_$AppDatabase db, $AirportsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AirportsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AirportsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AirportsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> iataCode = const Value.absent(),
                Value<String?> icaoCode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> city = const Value.absent(),
                Value<String> countryCode = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<String> timezoneId = const Value.absent(),
                Value<int?> utcOffsetMinutes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AirportsTableCompanion(
                iataCode: iataCode,
                icaoCode: icaoCode,
                name: name,
                city: city,
                countryCode: countryCode,
                latitude: latitude,
                longitude: longitude,
                timezoneId: timezoneId,
                utcOffsetMinutes: utcOffsetMinutes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String iataCode,
                Value<String?> icaoCode = const Value.absent(),
                required String name,
                required String city,
                required String countryCode,
                required double latitude,
                required double longitude,
                required String timezoneId,
                Value<int?> utcOffsetMinutes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AirportsTableCompanion.insert(
                iataCode: iataCode,
                icaoCode: icaoCode,
                name: name,
                city: city,
                countryCode: countryCode,
                latitude: latitude,
                longitude: longitude,
                timezoneId: timezoneId,
                utcOffsetMinutes: utcOffsetMinutes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AirportsTableTable, AirportRow>(table),
                  $$AirportsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({departingFlights = false, arrivingFlights = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (departingFlights) db.flightsTable,
                    if (arrivingFlights) db.flightsTable,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (departingFlights)
                        await $_getPrefetchedDataByColumns<
                          AirportRow,
                          $AirportsTableTable,
                          FlightRow,
                          $FlightsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$AirportsTableTableReferences
                              ._departingFlightsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AirportsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).departingFlights,
                          currentColumn: 'iata_code',
                          referencedColumn: 'origin_iata',
                          typedResults: items,
                        ),
                      if (arrivingFlights)
                        await $_getPrefetchedDataByColumns<
                          AirportRow,
                          $AirportsTableTable,
                          FlightRow,
                          $FlightsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$AirportsTableTableReferences
                              ._arrivingFlightsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AirportsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).arrivingFlights,
                          currentColumn: 'iata_code',
                          referencedColumn: 'destination_iata',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AirportsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AirportsTableTable,
      AirportRow,
      $$AirportsTableTableFilterComposer,
      $$AirportsTableTableOrderingComposer,
      $$AirportsTableTableAnnotationComposer,
      $$AirportsTableTableCreateCompanionBuilder,
      $$AirportsTableTableUpdateCompanionBuilder,
      (AirportRow, $$AirportsTableTableReferences),
      AirportRow,
      PrefetchHooks Function({bool departingFlights, bool arrivingFlights})
    >;
typedef $$FlightsTableTableCreateCompanionBuilder =
    FlightsTableCompanion Function({
      required String id,
      required String airlineCode,
      required String flightNumber,
      required String originIata,
      required String destinationIata,
      required DateTime scheduledDepartureUtc,
      required DateTime scheduledArrivalUtc,
      required String phase,
      required String severity,
      Value<double?> distanceMiles,
      Value<bool> isArchived,
      Value<bool> isDeleted,
      required DateTime createdAtUtc,
      required DateTime updatedAtUtc,
      required DateTime syncModifiedAtUtc,
      required String syncDeviceId,
      Value<int> syncRevision,
      required String payloadJson,
      Value<int> rowid,
    });
typedef $$FlightsTableTableUpdateCompanionBuilder =
    FlightsTableCompanion Function({
      Value<String> id,
      Value<String> airlineCode,
      Value<String> flightNumber,
      Value<String> originIata,
      Value<String> destinationIata,
      Value<DateTime> scheduledDepartureUtc,
      Value<DateTime> scheduledArrivalUtc,
      Value<String> phase,
      Value<String> severity,
      Value<double?> distanceMiles,
      Value<bool> isArchived,
      Value<bool> isDeleted,
      Value<DateTime> createdAtUtc,
      Value<DateTime> updatedAtUtc,
      Value<DateTime> syncModifiedAtUtc,
      Value<String> syncDeviceId,
      Value<int> syncRevision,
      Value<String> payloadJson,
      Value<int> rowid,
    });

final class $$FlightsTableTableReferences
    extends BaseReferences<_$AppDatabase, $FlightsTableTable, FlightRow> {
  $$FlightsTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AirportsTableTable _originIataTable(_$AppDatabase db) =>
      db.airportsTable.createAlias('flights__origin_iata__airports__iata_code');

  $$AirportsTableTableProcessedTableManager get originIata {
    final $_column = $_itemColumn<String>('origin_iata')!;

    final manager = $$AirportsTableTableTableManager(
      $_db,
      $_db.airportsTable,
    ).filter((f) => f.iataCode.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_originIataTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AirportsTableTable _destinationIataTable(_$AppDatabase db) => db
      .airportsTable
      .createAlias('flights__destination_iata__airports__iata_code');

  $$AirportsTableTableProcessedTableManager get destinationIata {
    final $_column = $_itemColumn<String>('destination_iata')!;

    final manager = $$AirportsTableTableTableManager(
      $_db,
      $_db.airportsTable,
    ).filter((f) => f.iataCode.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_destinationIataTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FlightsTableTableFilterComposer
    extends Composer<_$AppDatabase, $FlightsTableTable> {
  $$FlightsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get airlineCode => $composableBuilder(
    column: $table.airlineCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get flightNumber => $composableBuilder(
    column: $table.flightNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scheduledDepartureUtc => $composableBuilder(
    column: $table.scheduledDepartureUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scheduledArrivalUtc => $composableBuilder(
    column: $table.scheduledArrivalUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phase => $composableBuilder(
    column: $table.phase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get distanceMiles => $composableBuilder(
    column: $table.distanceMiles,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncModifiedAtUtc => $composableBuilder(
    column: $table.syncModifiedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncDeviceId => $composableBuilder(
    column: $table.syncDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncRevision => $composableBuilder(
    column: $table.syncRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  $$AirportsTableTableFilterComposer get originIata {
    final $$AirportsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.originIata,
      referencedTable: $db.airportsTable,
      getReferencedColumn: (t) => t.iataCode,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AirportsTableTableFilterComposer(
            $db: $db,
            $table: $db.airportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AirportsTableTableFilterComposer get destinationIata {
    final $$AirportsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.destinationIata,
      referencedTable: $db.airportsTable,
      getReferencedColumn: (t) => t.iataCode,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AirportsTableTableFilterComposer(
            $db: $db,
            $table: $db.airportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlightsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FlightsTableTable> {
  $$FlightsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get airlineCode => $composableBuilder(
    column: $table.airlineCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get flightNumber => $composableBuilder(
    column: $table.flightNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scheduledDepartureUtc => $composableBuilder(
    column: $table.scheduledDepartureUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scheduledArrivalUtc => $composableBuilder(
    column: $table.scheduledArrivalUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phase => $composableBuilder(
    column: $table.phase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get distanceMiles => $composableBuilder(
    column: $table.distanceMiles,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncModifiedAtUtc => $composableBuilder(
    column: $table.syncModifiedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncDeviceId => $composableBuilder(
    column: $table.syncDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncRevision => $composableBuilder(
    column: $table.syncRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$AirportsTableTableOrderingComposer get originIata {
    final $$AirportsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.originIata,
      referencedTable: $db.airportsTable,
      getReferencedColumn: (t) => t.iataCode,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AirportsTableTableOrderingComposer(
            $db: $db,
            $table: $db.airportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AirportsTableTableOrderingComposer get destinationIata {
    final $$AirportsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.destinationIata,
      referencedTable: $db.airportsTable,
      getReferencedColumn: (t) => t.iataCode,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AirportsTableTableOrderingComposer(
            $db: $db,
            $table: $db.airportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlightsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FlightsTableTable> {
  $$FlightsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get airlineCode => $composableBuilder(
    column: $table.airlineCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get flightNumber => $composableBuilder(
    column: $table.flightNumber,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get scheduledDepartureUtc => $composableBuilder(
    column: $table.scheduledDepartureUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get scheduledArrivalUtc => $composableBuilder(
    column: $table.scheduledArrivalUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get phase =>
      $composableBuilder(column: $table.phase, builder: (column) => column);

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<double> get distanceMiles => $composableBuilder(
    column: $table.distanceMiles,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAtUtc => $composableBuilder(
    column: $table.createdAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncModifiedAtUtc => $composableBuilder(
    column: $table.syncModifiedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncDeviceId => $composableBuilder(
    column: $table.syncDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncRevision => $composableBuilder(
    column: $table.syncRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  $$AirportsTableTableAnnotationComposer get originIata {
    final $$AirportsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.originIata,
      referencedTable: $db.airportsTable,
      getReferencedColumn: (t) => t.iataCode,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AirportsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.airportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AirportsTableTableAnnotationComposer get destinationIata {
    final $$AirportsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.destinationIata,
      referencedTable: $db.airportsTable,
      getReferencedColumn: (t) => t.iataCode,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AirportsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.airportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlightsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FlightsTableTable,
          FlightRow,
          $$FlightsTableTableFilterComposer,
          $$FlightsTableTableOrderingComposer,
          $$FlightsTableTableAnnotationComposer,
          $$FlightsTableTableCreateCompanionBuilder,
          $$FlightsTableTableUpdateCompanionBuilder,
          (FlightRow, $$FlightsTableTableReferences),
          FlightRow,
          PrefetchHooks Function({bool originIata, bool destinationIata})
        > {
  $$FlightsTableTableTableManager(_$AppDatabase db, $FlightsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FlightsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FlightsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FlightsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> airlineCode = const Value.absent(),
                Value<String> flightNumber = const Value.absent(),
                Value<String> originIata = const Value.absent(),
                Value<String> destinationIata = const Value.absent(),
                Value<DateTime> scheduledDepartureUtc = const Value.absent(),
                Value<DateTime> scheduledArrivalUtc = const Value.absent(),
                Value<String> phase = const Value.absent(),
                Value<String> severity = const Value.absent(),
                Value<double?> distanceMiles = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<DateTime> createdAtUtc = const Value.absent(),
                Value<DateTime> updatedAtUtc = const Value.absent(),
                Value<DateTime> syncModifiedAtUtc = const Value.absent(),
                Value<String> syncDeviceId = const Value.absent(),
                Value<int> syncRevision = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FlightsTableCompanion(
                id: id,
                airlineCode: airlineCode,
                flightNumber: flightNumber,
                originIata: originIata,
                destinationIata: destinationIata,
                scheduledDepartureUtc: scheduledDepartureUtc,
                scheduledArrivalUtc: scheduledArrivalUtc,
                phase: phase,
                severity: severity,
                distanceMiles: distanceMiles,
                isArchived: isArchived,
                isDeleted: isDeleted,
                createdAtUtc: createdAtUtc,
                updatedAtUtc: updatedAtUtc,
                syncModifiedAtUtc: syncModifiedAtUtc,
                syncDeviceId: syncDeviceId,
                syncRevision: syncRevision,
                payloadJson: payloadJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String airlineCode,
                required String flightNumber,
                required String originIata,
                required String destinationIata,
                required DateTime scheduledDepartureUtc,
                required DateTime scheduledArrivalUtc,
                required String phase,
                required String severity,
                Value<double?> distanceMiles = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                required DateTime createdAtUtc,
                required DateTime updatedAtUtc,
                required DateTime syncModifiedAtUtc,
                required String syncDeviceId,
                Value<int> syncRevision = const Value.absent(),
                required String payloadJson,
                Value<int> rowid = const Value.absent(),
              }) => FlightsTableCompanion.insert(
                id: id,
                airlineCode: airlineCode,
                flightNumber: flightNumber,
                originIata: originIata,
                destinationIata: destinationIata,
                scheduledDepartureUtc: scheduledDepartureUtc,
                scheduledArrivalUtc: scheduledArrivalUtc,
                phase: phase,
                severity: severity,
                distanceMiles: distanceMiles,
                isArchived: isArchived,
                isDeleted: isDeleted,
                createdAtUtc: createdAtUtc,
                updatedAtUtc: updatedAtUtc,
                syncModifiedAtUtc: syncModifiedAtUtc,
                syncDeviceId: syncDeviceId,
                syncRevision: syncRevision,
                payloadJson: payloadJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FlightsTableTable, FlightRow>(table),
                  $$FlightsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({originIata = false, destinationIata = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (originIata) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.originIata,
                                    referencedTable:
                                        $$FlightsTableTableReferences
                                            ._originIataTable(db),
                                    referencedColumn:
                                        $$FlightsTableTableReferences
                                            ._originIataTable(db)
                                            .iataCode,
                                  )
                                  as T;
                        }
                        if (destinationIata) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.destinationIata,
                                    referencedTable:
                                        $$FlightsTableTableReferences
                                            ._destinationIataTable(db),
                                    referencedColumn:
                                        $$FlightsTableTableReferences
                                            ._destinationIataTable(db)
                                            .iataCode,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$FlightsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FlightsTableTable,
      FlightRow,
      $$FlightsTableTableFilterComposer,
      $$FlightsTableTableOrderingComposer,
      $$FlightsTableTableAnnotationComposer,
      $$FlightsTableTableCreateCompanionBuilder,
      $$FlightsTableTableUpdateCompanionBuilder,
      (FlightRow, $$FlightsTableTableReferences),
      FlightRow,
      PrefetchHooks Function({bool originIata, bool destinationIata})
    >;
typedef $$SyncMetadataTableTableCreateCompanionBuilder =
    SyncMetadataTableCompanion Function({
      required String key,
      required String value,
      required DateTime updatedAtUtc,
      Value<int> rowid,
    });
typedef $$SyncMetadataTableTableUpdateCompanionBuilder =
    SyncMetadataTableCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<DateTime> updatedAtUtc,
      Value<int> rowid,
    });

class $$SyncMetadataTableTableFilterComposer
    extends Composer<_$AppDatabase, $SyncMetadataTableTable> {
  $$SyncMetadataTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncMetadataTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncMetadataTableTable> {
  $$SyncMetadataTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncMetadataTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncMetadataTableTable> {
  $$SyncMetadataTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => column,
  );
}

class $$SyncMetadataTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncMetadataTableTable,
          SyncMetadataRow,
          $$SyncMetadataTableTableFilterComposer,
          $$SyncMetadataTableTableOrderingComposer,
          $$SyncMetadataTableTableAnnotationComposer,
          $$SyncMetadataTableTableCreateCompanionBuilder,
          $$SyncMetadataTableTableUpdateCompanionBuilder,
          (
            SyncMetadataRow,
            BaseReferences<
              _$AppDatabase,
              $SyncMetadataTableTable,
              SyncMetadataRow
            >,
          ),
          SyncMetadataRow,
          PrefetchHooks Function()
        > {
  $$SyncMetadataTableTableTableManager(
    _$AppDatabase db,
    $SyncMetadataTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetadataTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetadataTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncMetadataTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetadataTableCompanion(
                key: key,
                value: value,
                updatedAtUtc: updatedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                required DateTime updatedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => SyncMetadataTableCompanion.insert(
                key: key,
                value: value,
                updatedAtUtc: updatedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncMetadataTableTable, SyncMetadataRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncMetadataTableTable,
                    SyncMetadataRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncMetadataTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncMetadataTableTable,
      SyncMetadataRow,
      $$SyncMetadataTableTableFilterComposer,
      $$SyncMetadataTableTableOrderingComposer,
      $$SyncMetadataTableTableAnnotationComposer,
      $$SyncMetadataTableTableCreateCompanionBuilder,
      $$SyncMetadataTableTableUpdateCompanionBuilder,
      (
        SyncMetadataRow,
        BaseReferences<_$AppDatabase, $SyncMetadataTableTable, SyncMetadataRow>,
      ),
      SyncMetadataRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AirportsTableTableTableManager get airportsTable =>
      $$AirportsTableTableTableManager(_db, _db.airportsTable);
  $$FlightsTableTableTableManager get flightsTable =>
      $$FlightsTableTableTableManager(_db, _db.flightsTable);
  $$SyncMetadataTableTableTableManager get syncMetadataTable =>
      $$SyncMetadataTableTableTableManager(_db, _db.syncMetadataTable);
}
