import 'dart:convert';

import '../../data/remote/google_feed_parser.dart';
import '../../domain/models/models.dart';
import '../constants/aviation_constants.dart';
import '../data/airport_directory.dart';
import '../math/geo_point.dart';
import '../math/great_circle_engine.dart';
import 'sqlite_dump_importer.dart';

/// Result summary returned after parsing user-supplied flight notes or JSON.
class FlightImportResult {
  const FlightImportResult({
    required this.flights,
    required this.skippedNotTakenCount,
    required this.normalizedAliases,
    required this.unparsedLines,
  });

  final List<Flight> flights;
  final int skippedNotTakenCount;
  final List<String> normalizedAliases;
  final List<String> unparsedLines;

  double get totalMiles =>
      flights.fold<double>(0.0, (sum, f) => sum + (f.distanceMiles ?? 0.0));
}

/// Parses user-supplied flight history either from:
/// 1. Versioned JSON (`flighty_backup_v1.json` / `FlightBackupPayload`), OR
/// 2. Plain-text notes such as:
///    - `TIJ - CUN 2008 jul`
///    - `SFO - MEX - 2024 Sep`
///    - `SFO - JFK 2020 April - Not taken, Coronavirus`
///
/// Keeps user data 100% separate from the application bundle so any user can
/// load, import, and export their own logbook.
class FlightNotesImporter {
  const FlightNotesImporter({
    this.greatCircle = const GreatCircleEngine(),
  });

  final GreatCircleEngine greatCircle;

  static const Map<String, int> _monthMap = <String, int>{
    'jan': 1,
    'january': 1,
    'ene': 1,
    'enero': 1,
    'feb': 2,
    'february': 2,
    'febrero': 2,
    'mar': 3,
    'march': 3,
    'marzo': 3,
    'apr': 4,
    'april': 4,
    'abr': 4,
    'abril': 4,
    'may': 5,
    'mayo': 5,
    'jun': 6,
    'june': 6,
    'junio': 6,
    'jul': 7,
    'july': 7,
    'julio': 7,
    'aug': 8,
    'august': 8,
    'ago': 8,
    'agosto': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'septiembre': 9,
    'oct': 10,
    'october': 10,
    'octubre': 10,
    'nov': 11,
    'november': 11,
    'noviembre': 11,
    'dec': 12,
    'december': 12,
    'dic': 12,
    'diciembre': 12,
  };

  /// Matches formats like:
  /// `SFO - LHR 2024 Sep`
  /// `SFO - MEX - 2024 Sept`
  /// `DEN - DTW 2014 Sep - not taken, flat tire`
  static final RegExp _linePattern = RegExp(
    r'^\s*([A-Za-z]{3})\s*[-–—→>]+\s*([A-Za-z]{3})\s*(?:[-–—]\s*)?(\d{4})\s+([A-Za-z]+)(?:\s*[-–—]\s*(.*))?$',
  );

  FlightImportResult parse(
    String rawInput, {
    required DateTime nowUtc,
    bool includeNotTaken = false,
    String deviceId = 'local-import',
  }) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return const FlightImportResult(
        flights: <Flight>[],
        skippedNotTakenCount: 0,
        normalizedAliases: <String>[],
        unparsedLines: <String>[],
      );
    }

    // Detect SQLite .sql text dumps (e.g. output of `sqlite3 db.sqlite .dump`).
    if (SqliteDumpImporter.looksLikeSqlDump(trimmed)) {
      return SqliteDumpImporter(greatCircle: greatCircle).parseSqlDump(
        rawInput,
        nowUtc: nowUtc,
        includeNotTaken: includeNotTaken,
        deviceId: deviceId,
      );
    }

    // Attempt JSON backup envelope, Google Keep Takeout JSON, or raw JSON flight list first.
    var effectiveText = rawInput;
    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic> && decoded.containsKey('flights')) {
          final payload = FlightBackupPayload.fromJson(decoded);
          return FlightImportResult(
            flights: payload.flights,
            skippedNotTakenCount: 0,
            normalizedAliases: const <String>[],
            unparsedLines: const <String>[],
          );
        }
        if (decoded is Map<String, dynamic> &&
            (decoded.containsKey('textContent') ||
                decoded.containsKey('listContent') ||
                decoded.containsKey('body'))) {
          final extracted =
              GoogleFeedParser.extractPlainTextFromKeepJson(decoded);
          if (extracted.trim().isNotEmpty) {
            effectiveText = extracted;
          }
        } else if (decoded is List<dynamic>) {
          final flights = decoded
              .cast<Map<String, dynamic>>()
              .map(Flight.fromJson)
              .toList(growable: false);
          return FlightImportResult(
            flights: flights,
            skippedNotTakenCount: 0,
            normalizedAliases: const <String>[],
            unparsedLines: const <String>[],
          );
        }
      } catch (_) {
        // Fall through to plain-text line parsing if not valid JSON.
      }
    }

    final flights = <Flight>[];
    final aliases = <String>{};
    final unparsed = <String>[];
    var skippedNotTaken = 0;

    final lines = const LineSplitter().convert(effectiveText);
    var sequence = 0;

    for (final rawLine in lines) {
      // Normalize non-breaking spaces commonly copied from Google Docs/Keep.
      final line = rawLine.replaceAll('\u00A0', ' ').trim();
      if (line.isEmpty) continue;

      // Ignore markdown headings and source footer links.
      if (line.startsWith('#') ||
          line.toLowerCase().startsWith('from:') ||
          line.toLowerCase() == 'flights') {
        continue;
      }

      final match = _linePattern.firstMatch(line);
      if (match == null) {
        unparsed.add(line);
        continue;
      }

      final rawOrigin = match.group(1)!.toUpperCase();
      final rawDest = match.group(2)!.toUpperCase();
      final year = int.parse(match.group(3)!);
      final monthToken = match.group(4)!.toLowerCase();
      final note = match.group(5)?.trim();

      final month = _monthMap[monthToken];
      if (month == null) {
        unparsed.add(line);
        continue;
      }

      final isNotTaken =
          note != null && note.toLowerCase().contains('not taken');
      if (isNotTaken && !includeNotTaken) {
        skippedNotTaken++;
        continue;
      }

      if (AirportDirectory.isAlias(rawOrigin)) {
        aliases.add('$rawOrigin → ${AirportDirectory.normalizeCode(rawOrigin)}');
      }
      if (AirportDirectory.isAlias(rawDest)) {
        aliases.add('$rawDest → ${AirportDirectory.normalizeCode(rawDest)}');
      }

      final origin = AirportDirectory.resolve(rawOrigin);
      final dest = AirportDirectory.resolve(rawDest);

      final distanceMiles = (origin.countryCode == 'XX' || dest.countryCode == 'XX')
          ? 0.0
          : greatCircle.distanceMiles(
              GeoPoint.fromAirport(origin),
              GeoPoint.fromAirport(dest),
            );

      // Estimate block duration from great-circle distance (~500 mph avg + 35m taxi/climb).
      final estimatedMinutes = distanceMiles > 0
          ? ((distanceMiles / (AviationConstants.defaultCruiseSpeedMph * 0.9)) *
                      60)
                  .round() +
              35
          : 120;

      // Spread flights within the same month slightly so chronological ordering stays stable.
      sequence++;
      final day = 1 + ((sequence - 1) % 27);
      final scheduledDep = DateTime.utc(year, month, day, 15, 0);
      final scheduledArr = scheduledDep.add(Duration(minutes: estimatedMinutes));
      final isPast = scheduledArr.isBefore(nowUtc.toUtc());

      final phase = isNotTaken
          ? FlightPhase.delayOrCancellation
          : (isPast ? FlightPhase.tripCompleted : FlightPhase.farOut);

      flights.add(
        Flight(
          id: 'import-$year-${month.toString().padLeft(2, '0')}-${origin.iataCode}-${dest.iataCode}-$sequence',
          airlineCode: 'LOG',
          flightNumber: sequence.toString().padLeft(3, '0'),
          origin: origin,
          destination: dest,
          schedule: FlightSchedule(
            scheduledDeparture: scheduledDep,
            scheduledArrival: scheduledArr,
          ),
          status: OperationalStatus.forPhase(
            phase,
            updatedAt: nowUtc.toUtc(),
            isCanceled: isNotTaken,
            pillLabel: isNotTaken ? 'Not Taken' : phase.defaultPillLabel,
            disruptionReason:
                isNotTaken ? DisruptionReason.unknown : DisruptionReason.none,
            disruptionDetails: note,
          ),
          passenger: note != null && note.isNotEmpty
              ? PassengerInfo(notes: note)
              : null,
          distanceMiles: distanceMiles,
          isArchived: isPast && !isNotTaken,
          createdAt: nowUtc.toUtc(),
          updatedAt: nowUtc.toUtc(),
          syncVersion: VectorTimestamp(
            modifiedAtUtc: nowUtc.toUtc(),
            deviceId: deviceId,
            revision: 1,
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
}
