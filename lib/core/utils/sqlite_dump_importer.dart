import 'dart:convert';

import '../../domain/models/models.dart';
import '../constants/aviation_constants.dart';
import '../data/airport_directory.dart';
import '../math/geo_point.dart';
import '../math/great_circle_engine.dart';
import 'flight_notes_importer.dart';

/// Parses and exports SQLite dumps (`.sql` text dumps and rows read from
/// binary `.sqlite`/`.db` databases) into immutable domain [Flight] entities.
class SqliteDumpImporter {
  const SqliteDumpImporter({
    this.greatCircle = const GreatCircleEngine(),
  });

  final GreatCircleEngine greatCircle;

  static final RegExp _insertPattern = RegExp(
    r'INSERT\s+(?:OR\s+(?:REPLACE|IGNORE|ABORT|ROLLBACK|FAIL)\s+)?INTO\s+["`\[]?([A-Za-z0-9_]+)["`\]]?\s*(?:\(([^)]*)\))?\s*VALUES\s*(.+?)\s*;',
    caseSensitive: false,
    dotAll: true,
  );

  /// Default column order for our own `flights` table when an `INSERT INTO flights VALUES (...)`
  /// statement omits an explicit column list (standard `sqlite3 .dump` output!).
  static const List<String> _defaultFlightsColumns = <String>[
    'id',
    'airline_code',
    'flight_number',
    'origin_iata',
    'destination_iata',
    'scheduled_departure_utc',
    'scheduled_arrival_utc',
    'phase',
    'severity',
    'distance_miles',
    'is_archived',
    'is_deleted',
    'created_at_utc',
    'updated_at_utc',
    'sync_modified_at_utc',
    'sync_device_id',
    'sync_revision',
    'payload_json',
  ];

  /// Heuristic check for SQLite `.sql` text dump payloads.
  static bool looksLikeSqlDump(String rawInput) {
    final head = rawInput.trimLeft();
    if (head.isEmpty) return false;
    final sample = head.length > 4000
        ? head.substring(0, 4000).toUpperCase()
        : head.toUpperCase();
    return sample.contains('INSERT INTO ') ||
        sample.contains('INSERT OR REPLACE INTO ') ||
        sample.contains('INSERT OR IGNORE INTO ') ||
        (sample.contains('CREATE TABLE') &&
            (sample.contains('BEGIN TRANSACTION') ||
                sample.contains('VALUES')));
  }

  /// Parses a SQLite `.sql` text dump (`sqlite3 db.sqlite .dump` or custom SQL).
  FlightImportResult parseSqlDump(
    String sql, {
    required DateTime nowUtc,
    bool includeNotTaken = false,
    String deviceId = 'sqlite-import',
  }) {
    final rows = <Map<String, Object?>>[];

    for (final match in _insertPattern.allMatches(sql)) {
      final tableName = match.group(1)!.toLowerCase();
      // Skip non-flight tables like `airports`, `sync_metadata`, `sqlite_sequence`.
      if (tableName == 'airports' ||
          tableName == 'sync_metadata' ||
          tableName.startsWith('sqlite_')) {
        continue;
      }

      final rawCols = match.group(2);
      final columns = rawCols != null && rawCols.trim().isNotEmpty
          ? rawCols
              .split(',')
              .map((c) => c.trim().replaceAll(RegExp(r'^["`\[]|["`\]]$'), '').toLowerCase())
              .toList(growable: false)
          : _defaultFlightsColumns;

      final valuesClause = match.group(3)!;
      final tuples = _parseValuesTuples(valuesClause);
      for (final values in tuples) {
        final row = <String, Object?>{};
        for (var i = 0; i < values.length && i < columns.length; i++) {
          row[columns[i]] = values[i];
        }
        if (row.isNotEmpty) {
          rows.add(row);
        }
      }
    }

    return parseRows(
      rows,
      nowUtc: nowUtc,
      includeNotTaken: includeNotTaken,
      deviceId: deviceId,
    );
  }

  /// Converts SQLite table rows (from either `.sql` text dumps or binary
  /// `.sqlite`/`.db` files) into a [FlightImportResult].
  FlightImportResult parseRows(
    List<Map<String, Object?>> rows, {
    required DateTime nowUtc,
    bool includeNotTaken = false,
    String deviceId = 'sqlite-import',
  }) {
    final flights = <Flight>[];
    final aliases = <String>{};
    final unparsed = <String>[];
    var skippedNotTaken = 0;
    var seq = 0;

    for (final rawRow in rows) {
      final row = <String, Object?>{
        for (final entry in rawRow.entries) entry.key.toLowerCase(): entry.value,
      };

      // 1. Lossless native `flight_tracker` payload_json column
      final rawPayload = row['payload_json'];
      if (rawPayload is String && rawPayload.trim().startsWith('{')) {
        try {
          final decoded = jsonDecode(rawPayload) as Map<String, dynamic>;
          final flight = Flight.fromJson(decoded);
          if (flight.isDeleted) continue;
          if (flight.status.isCanceled && !includeNotTaken) {
            skippedNotTaken++;
            continue;
          }
          flights.add(flight);
          continue;
        } catch (_) {
          // Fall through to relational column reconstruction if JSON is malformed.
        }
      }

      // 2. Relational column fallback (works for both native dumps without JSON
      //    and third-party flight SQLite databases).
      final isDeleted = _asBool(row['is_deleted']);
      if (isDeleted) continue;

      final rawOrigin = _firstString(row, const <String>[
        'origin_iata',
        'origin',
        'from_iata',
        'from_airport',
        'departure_airport',
        'dep_iata',
        'dep',
      ]);
      final rawDest = _firstString(row, const <String>[
        'destination_iata',
        'destination',
        'dest_iata',
        'dest',
        'to_iata',
        'to_airport',
        'arrival_airport',
        'arr_iata',
        'arr',
      ]);

      if (rawOrigin == null ||
          rawDest == null ||
          rawOrigin.trim().length < 3 ||
          rawDest.trim().length < 3) {
        unparsed.add(row.toString());
        continue;
      }

      final cleanOrigin = rawOrigin.trim().substring(0, 3).toUpperCase();
      final cleanDest = rawDest.trim().substring(0, 3).toUpperCase();

      if (AirportDirectory.isAlias(cleanOrigin)) {
        aliases.add('$cleanOrigin → ${AirportDirectory.normalizeCode(cleanOrigin)}');
      }
      if (AirportDirectory.isAlias(cleanDest)) {
        aliases.add('$cleanDest → ${AirportDirectory.normalizeCode(cleanDest)}');
      }

      final origin = AirportDirectory.resolve(cleanOrigin);
      final dest = AirportDirectory.resolve(cleanDest);

      final notes = _firstString(row, const <String>[
        'notes',
        'comment',
        'comments',
        'memo',
      ]);
      final isNotTaken = _asBool(row['is_canceled']) ||
          (notes != null && notes.toLowerCase().contains('not taken'));
      if (isNotTaken && !includeNotTaken) {
        skippedNotTaken++;
        continue;
      }

      final distanceMiles = _asDouble(row['distance_miles']) ??
          ((origin.countryCode == 'XX' || dest.countryCode == 'XX')
              ? 0.0
              : greatCircle.distanceMiles(
                  GeoPoint.fromAirport(origin),
                  GeoPoint.fromAirport(dest),
                ));

      final estimatedMinutes = distanceMiles > 0
          ? ((distanceMiles / (AviationConstants.defaultCruiseSpeedMph * 0.9)) *
                      60)
                  .round() +
              35
          : 120;

      final depUtc = _parseTimestamp(
            _firstValue(row, const <String>[
              'scheduled_departure_utc',
              'departure_utc',
              'departure_time',
              'departure_date',
              'date',
            ]),
          ) ??
          nowUtc.toUtc();

      final arrUtc = _parseTimestamp(
            _firstValue(row, const <String>[
              'scheduled_arrival_utc',
              'arrival_utc',
              'arrival_time',
              'arrival_date',
            ]),
          ) ??
          depUtc.add(Duration(minutes: estimatedMinutes));

      seq++;
      final airline = _firstString(row, const <String>[
            'airline_code',
            'airline',
            'carrier',
          ])?.toUpperCase() ??
          'LOG';
      final number = _firstString(row, const <String>[
            'flight_number',
            'number',
            'flight_no',
          ]) ??
          seq.toString().padLeft(3, '0');
      final id = _firstString(row, const <String>['id', 'uuid']) ??
          'sqlite-${depUtc.year}-${depUtc.month.toString().padLeft(2, '0')}-${origin.iataCode}-${dest.iataCode}-$seq';

      final isPast = arrUtc.isBefore(nowUtc.toUtc());
      final isArchived = row.containsKey('is_archived')
          ? _asBool(row['is_archived'])
          : (isPast && !isNotTaken);

      final phaseName = _firstString(row, const <String>['phase']);
      final phase = isNotTaken
          ? FlightPhase.delayOrCancellation
          : (phaseName != null
              ? FlightPhase.fromName(phaseName)
              : (isArchived ? FlightPhase.tripCompleted : FlightPhase.farOut));

      flights.add(
        Flight(
          id: id,
          airlineCode: airline,
          flightNumber: number,
          origin: origin,
          destination: dest,
          schedule: FlightSchedule(
            scheduledDeparture: depUtc,
            scheduledArrival: arrUtc,
          ),
          status: OperationalStatus.forPhase(
            phase,
            updatedAt: nowUtc.toUtc(),
            isCanceled: isNotTaken,
            pillLabel: isNotTaken ? 'Not Taken' : phase.defaultPillLabel,
            disruptionDetails: notes,
          ),
          passenger: (notes != null && notes.isNotEmpty)
              ? PassengerInfo(notes: notes)
              : null,
          distanceMiles: distanceMiles,
          isArchived: isArchived,
          createdAt: _parseTimestamp(row['created_at_utc']) ?? nowUtc.toUtc(),
          updatedAt: _parseTimestamp(row['updated_at_utc']) ?? nowUtc.toUtc(),
          syncVersion: VectorTimestamp(
            modifiedAtUtc:
                _parseTimestamp(row['sync_modified_at_utc']) ?? nowUtc.toUtc(),
            deviceId: _firstString(row, const <String>['sync_device_id']) ??
                deviceId,
            revision: _asInt(row['sync_revision']) ?? 1,
          ),
        ),
      );
    }

    return FlightImportResult(
      flights: flights,
      skippedNotTakenCount: skippedNotTaken,
      normalizedAliases: aliases.toList()..sort(),
      unparsedLines: unparsed,
    );
  }

  /// Generates a portable, standard SQLite `.sql` dump containing the
  /// `airports` and `flights` tables matching our Drift schema.
  static String exportSqlDump(List<Flight> flights) {
    final buf = StringBuffer()
      ..writeln('-- Flight Tracker SQLite Dump (Schema v1)')
      ..writeln('-- Exported UTC: ${DateTime.now().toUtc().toIso8601String()}')
      ..writeln('PRAGMA foreign_keys=OFF;')
      ..writeln('BEGIN TRANSACTION;')
      ..writeln('''
CREATE TABLE IF NOT EXISTS airports (
  iata_code TEXT NOT NULL PRIMARY KEY,
  icao_code TEXT,
  name TEXT NOT NULL,
  city TEXT NOT NULL,
  country_code TEXT NOT NULL,
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  timezone_id TEXT NOT NULL,
  utc_offset_minutes INTEGER
);
CREATE TABLE IF NOT EXISTS flights (
  id TEXT NOT NULL PRIMARY KEY,
  airline_code TEXT NOT NULL,
  flight_number TEXT NOT NULL,
  origin_iata TEXT NOT NULL REFERENCES airports(iata_code),
  destination_iata TEXT NOT NULL REFERENCES airports(iata_code),
  scheduled_departure_utc INTEGER NOT NULL,
  scheduled_arrival_utc INTEGER NOT NULL,
  phase TEXT NOT NULL,
  severity TEXT NOT NULL,
  distance_miles REAL,
  is_archived INTEGER NOT NULL DEFAULT 0,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  created_at_utc INTEGER NOT NULL,
  updated_at_utc INTEGER NOT NULL,
  sync_modified_at_utc INTEGER NOT NULL,
  sync_device_id TEXT NOT NULL,
  sync_revision INTEGER NOT NULL DEFAULT 1,
  payload_json TEXT NOT NULL
);''');

    final seenAirports = <String>{};
    for (final f in flights) {
      for (final a in <Airport>[f.origin, f.destination]) {
        if (!seenAirports.add(a.iataCode)) continue;
        buf.writeln(
          'INSERT OR REPLACE INTO airports '
          '(iata_code, icao_code, name, city, country_code, latitude, longitude, timezone_id, utc_offset_minutes) '
          'VALUES ('
          '${_sqlStr(a.iataCode)}, '
          '${_sqlNullableStr(a.icaoCode)}, '
          '${_sqlStr(a.name)}, '
          '${_sqlStr(a.city)}, '
          '${_sqlStr(a.countryCode)}, '
          '${a.latitude}, '
          '${a.longitude}, '
          '${_sqlStr(a.timezoneId)}, '
          '${a.utcOffsetMinutes ?? 'NULL'});',
        );
      }
    }

    for (final f in flights) {
      final depSec = f.schedule.scheduledDeparture.toUtc().millisecondsSinceEpoch ~/ 1000;
      final arrSec = f.schedule.scheduledArrival.toUtc().millisecondsSinceEpoch ~/ 1000;
      final createdSec = f.createdAt.toUtc().millisecondsSinceEpoch ~/ 1000;
      final updatedSec = f.updatedAt.toUtc().millisecondsSinceEpoch ~/ 1000;
      final syncSec = f.syncVersion.modifiedAtUtc.toUtc().millisecondsSinceEpoch ~/ 1000;
      final payload = jsonEncode(f.toJson());

      buf.writeln(
        'INSERT OR REPLACE INTO flights '
        '(id, airline_code, flight_number, origin_iata, destination_iata, '
        'scheduled_departure_utc, scheduled_arrival_utc, phase, severity, '
        'distance_miles, is_archived, is_deleted, created_at_utc, updated_at_utc, '
        'sync_modified_at_utc, sync_device_id, sync_revision, payload_json) '
        'VALUES ('
        '${_sqlStr(f.id)}, '
        '${_sqlStr(f.airlineCode)}, '
        '${_sqlStr(f.flightNumber)}, '
        '${_sqlStr(f.origin.iataCode)}, '
        '${_sqlStr(f.destination.iataCode)}, '
        '$depSec, '
        '$arrSec, '
        '${_sqlStr(f.status.phase.name)}, '
        '${_sqlStr(f.status.severity.name)}, '
        '${f.distanceMiles ?? 'NULL'}, '
        '${f.isArchived ? 1 : 0}, '
        '${f.isDeleted ? 1 : 0}, '
        '$createdSec, '
        '$updatedSec, '
        '$syncSec, '
        '${_sqlStr(f.syncVersion.deviceId)}, '
        '${f.syncVersion.revision}, '
        '${_sqlStr(payload)});',
      );
    }

    buf
      ..writeln('COMMIT;')
      ..writeln('PRAGMA foreign_keys=ON;');
    return buf.toString();
  }

  static String _sqlStr(String value) => "'${value.replaceAll("'", "''")}'";

  static String _sqlNullableStr(String? value) =>
      value == null ? 'NULL' : _sqlStr(value);

  /// Parses one or more SQL `VALUES (...), (...)` tuples safely respecting
  /// single-quoted strings and escaped `''` apostrophes.
  static List<List<Object?>> _parseValuesTuples(String clause) {
    final tuples = <List<Object?>>[];
    var i = 0;
    final len = clause.length;

    while (i < len) {
      while (i < len && clause[i] != '(') {
        i++;
      }
      if (i >= len) break;
      i++; // skip '('

      final tuple = <Object?>[];
      while (i < len) {
        while (i < len && _isWhitespace(clause[i])) {
          i++;
        }
        if (i >= len) break;
        if (clause[i] == ')') {
          i++;
          break;
        }

        if (clause[i] == "'") {
          i++; // skip opening quote
          final sb = StringBuffer();
          while (i < len) {
            if (clause[i] == "'") {
              if (i + 1 < len && clause[i + 1] == "'") {
                sb.write("'");
                i += 2;
              } else {
                i++;
                break;
              }
            } else {
              sb.write(clause[i]);
              i++;
            }
          }
          tuple.add(sb.toString());
        } else {
          final start = i;
          while (i < len && clause[i] != ',' && clause[i] != ')') {
            i++;
          }
          final token = clause.substring(start, i).trim();
          tuple.add(_parseScalarToken(token));
        }

        while (i < len && _isWhitespace(clause[i])) {
          i++;
        }
        if (i < len && clause[i] == ',') {
          i++;
        } else if (i < len && clause[i] == ')') {
          i++;
          break;
        }
      }

      if (tuple.isNotEmpty) {
        tuples.add(tuple);
      }
    }

    return tuples;
  }

  static bool _isWhitespace(String ch) =>
      ch == ' ' || ch == '\n' || ch == '\r' || ch == '\t';

  static Object? _parseScalarToken(String token) {
    final upper = token.toUpperCase();
    if (upper == 'NULL' || upper.isEmpty) return null;
    if (upper == 'TRUE') return true;
    if (upper == 'FALSE') return false;
    final intVal = int.tryParse(token);
    if (intVal != null) return intVal;
    final doubleVal = double.tryParse(token);
    if (doubleVal != null) return doubleVal;
    return token;
  }

  static Object? _firstValue(Map<String, Object?> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v != null) return v;
    }
    return null;
  }

  static String? _firstString(Map<String, Object?> row, List<String> keys) {
    for (final k in keys) {
      final v = row[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
      if (v is num) return v.toString();
    }
    return null;
  }

  static bool _asBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      return lower == '1' || lower == 'true' || lower == 'yes';
    }
    return false;
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static double? _asDouble(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static DateTime? _parseTimestamp(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value.toUtc();
    if (value is num) {
      final raw = value.toInt();
      // Distinguish Unix seconds (~1.7e9) vs Unix milliseconds (~1.7e12).
      if (raw.abs() > 100000000000) {
        return DateTime.fromMillisecondsSinceEpoch(raw, isUtc: true);
      }
      return DateTime.fromMillisecondsSinceEpoch(raw * 1000, isUtc: true);
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return null;
      final asNum = int.tryParse(trimmed);
      if (asNum != null) return _parseTimestamp(asNum);
      return DateTime.tryParse(trimmed)?.toUtc();
    }
    return null;
  }
}
