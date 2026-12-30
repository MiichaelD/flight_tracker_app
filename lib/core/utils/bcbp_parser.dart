import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/models.dart';
import '../constants/aviation_constants.dart';
import '../data/airport_directory.dart';
import '../math/geo_point.dart';
import '../math/great_circle_engine.dart';

/// A single parsed flight leg extracted from an IATA Resolution 792 Bar Coded
/// Boarding Pass (BCBP) payload or an Apple/Google `.pkpass` archive.
class ParsedBoardingPassLeg {
  const ParsedBoardingPassLeg({
    required this.originIata,
    required this.destinationIata,
    required this.airlineCode,
    required this.flightNumber,
    required this.departureDateUtc,
    required this.rawBarcode,
    this.hasExplicitTime = false,
    this.passengerName,
    this.confirmationCode,
    this.cabinClass,
    this.seatNumber,
    this.sequenceNumber,
    this.boardingZone,
    this.departureTerminal,
    this.departureGate,
    this.frequentFlyerAirline,
    this.frequentFlyerNumber,
  });

  final String originIata;
  final String destinationIata;
  final String airlineCode;
  final String flightNumber;
  final DateTime departureDateUtc;
  final bool hasExplicitTime;
  final String? passengerName;
  final String? confirmationCode;
  final String? cabinClass;
  final String? seatNumber;
  final String? sequenceNumber;
  final String? boardingZone;
  final String? departureTerminal;
  final String? departureGate;
  final String? frequentFlyerAirline;
  final String? frequentFlyerNumber;
  final String rawBarcode;

  String get designator => '$airlineCode $flightNumber'.trim();
  String get routeLabel => '$originIata → $destinationIata';

  ParsedBoardingPassLeg copyWith({
    DateTime? departureDateUtc,
    bool? hasExplicitTime,
    String? seatNumber,
    String? boardingZone,
    String? departureTerminal,
    String? departureGate,
    String? confirmationCode,
  }) {
    return ParsedBoardingPassLeg(
      originIata: originIata,
      destinationIata: destinationIata,
      airlineCode: airlineCode,
      flightNumber: flightNumber,
      departureDateUtc: departureDateUtc ?? this.departureDateUtc,
      hasExplicitTime: hasExplicitTime ?? this.hasExplicitTime,
      passengerName: passengerName,
      confirmationCode: confirmationCode ?? this.confirmationCode,
      cabinClass: cabinClass,
      seatNumber: seatNumber ?? this.seatNumber,
      sequenceNumber: sequenceNumber,
      boardingZone: boardingZone ?? this.boardingZone,
      departureTerminal: departureTerminal ?? this.departureTerminal,
      departureGate: departureGate ?? this.departureGate,
      frequentFlyerAirline: frequentFlyerAirline,
      frequentFlyerNumber: frequentFlyerNumber,
      rawBarcode: rawBarcode,
    );
  }

  /// Converts this confirmed boarding pass leg into a full [Flight] domain
  /// record with resolved airports, great-circle distance, and estimated ETA.
  Flight toFlight({
    required DateTime nowUtc,
    DateTime? overrideDepartureUtc,
    GreatCircleEngine greatCircle = const GreatCircleEngine(),
    String deviceId = 'boarding-pass',
  }) {
    final origin = AirportDirectory.resolve(originIata);
    final destination = AirportDirectory.resolve(destinationIata);

    final distanceMiles = (origin.countryCode == 'XX' ||
            destination.countryCode == 'XX')
        ? 0.0
        : greatCircle.distanceMiles(
            GeoPoint.fromAirport(origin),
            GeoPoint.fromAirport(destination),
          );
    final durationMinutes = distanceMiles > 0
        ? ((distanceMiles / (AviationConstants.defaultCruiseSpeedMph * 0.9)) *
                    60)
                .round() +
            35
        : 120;

    final dep = (overrideDepartureUtc ?? departureDateUtc).toUtc();
    final arr = dep.add(Duration(minutes: durationMinutes.clamp(45, 1140)));
    final isPast = arr.isBefore(nowUtc.toUtc());
    final phase = isPast ? FlightPhase.tripCompleted : FlightPhase.farOut;

    final noteParts = <String>[
      if (passengerName != null && passengerName!.isNotEmpty)
        'Pax: $passengerName',
      if (frequentFlyerNumber != null && frequentFlyerNumber!.isNotEmpty)
        'FF: ${frequentFlyerAirline ?? ''} $frequentFlyerNumber'.trim(),
    ];

    final utcNow = nowUtc.toUtc();
    return Flight(
      id: const Uuid().v4(),
      airlineCode: airlineCode.isEmpty ? 'LOG' : airlineCode,
      flightNumber: flightNumber.isEmpty ? '000' : flightNumber,
      origin: origin,
      destination: destination,
      schedule: FlightSchedule(
        scheduledDeparture: dep,
        scheduledArrival: arr,
      ),
      logistics: AirportLogistics(
        departureTerminal: departureTerminal,
        departureGate: departureGate,
        boardingZone: boardingZone,
      ),
      status: OperationalStatus.forPhase(
        phase,
        updatedAt: utcNow,
        pillLabel: phase.defaultPillLabel,
      ),
      passenger: PassengerInfo(
        seatNumber: seatNumber,
        cabinClass: cabinClass,
        confirmationCode: confirmationCode,
        boardingPassBarcode: rawBarcode,
        notes: noteParts.isEmpty ? null : noteParts.join(' · '),
      ),
      distanceMiles: distanceMiles,
      isArchived: isPast,
      createdAt: utcNow,
      updatedAt: utcNow,
      syncVersion: VectorTimestamp(
        modifiedAtUtc: utcNow,
        deviceId: deviceId,
        revision: 1,
      ),
    );
  }
}

/// Offline, keyless parser for:
/// 1. **IATA Resolution 792 Bar Coded Boarding Passes (BCBP)** — Aztec, QR, and
///    PDF417 payloads starting with `M1...`, `M2...`, etc.
/// 2. **`.pkpass` Wallet archives** (ZIP containing `pass.json` with BCBP
///    barcode + rich gate/terminal/departure timestamp fields).
abstract final class BcbpParser {
  /// Generic opt-in sample BCBP string (non-personal `DOE/JANE` SFO→PTY) for
  /// previewing the boarding pass parser without any user data bundled.
  static const String sampleBcbp =
      'M1DOE/JANE            EABC123 SFOPTYCM 0209 320Y014A0024 100';

  /// Fast heuristic check whether [raw] contains an IATA BCBP string.
  static bool looksLikeBcbp(String raw) {
    final cleaned = _normalizeBarcode(raw);
    return cleaned.length >= 58 &&
        cleaned.startsWith('M') &&
        RegExp(r'^M[1-9]').hasMatch(cleaned);
  }

  /// Checks whether [bytes] represent a `.pkpass` ZIP archive.
  static bool isPkpassBytes(Uint8List bytes, {String? fileName}) {
    final lower = (fileName ?? '').toLowerCase();
    if (lower.endsWith('.pkpass')) return true;
    // ZIP magic bytes: PK\x03\x04
    if (bytes.length < 4 ||
        bytes[0] != 0x50 ||
        bytes[1] != 0x4B ||
        bytes[2] != 0x03 ||
        bytes[3] != 0x04) {
      return false;
    }
    try {
      final archive = ZipDecoder().decodeBytes(bytes, verify: false);
      return archive.files.any((f) => f.name.toLowerCase() == 'pass.json');
    } catch (_) {
      return false;
    }
  }

  /// Parses an IATA Resolution 792 BCBP payload into one or more flight legs.
  /// Returns an empty list if [raw] is not a valid BCBP barcode.
  static List<ParsedBoardingPassLeg> parseBarcode(
    String raw, {
    DateTime? nowUtc,
  }) {
    final cleaned = _normalizeBarcode(raw);
    if (!looksLikeBcbp(cleaned)) return const <ParsedBoardingPassLeg>[];

    final refNow = (nowUtc ?? DateTime.now()).toUtc();
    final legCount = int.tryParse(cleaned.substring(1, 2)) ?? 1;
    if (legCount < 1 || legCount > 9) return const <ParsedBoardingPassLeg>[];

    // Mandatory Unique Fields (positions 0..22):
    // 0: Format Code ('M')
    // 1: Number of Legs Encoded ('1'..'9')
    // 2..22: Passenger Name (20 chars, SURNAME/GIVEN)
    // 22: Electronic Ticket Indicator ('E' or space)
    final passengerName = _prettifyName(cleaned.substring(2, 22));

    final legs = <ParsedBoardingPassLeg>[];
    var cursor = 23;

    for (var legIdx = 0; legIdx < legCount; legIdx++) {
      // Each repeated mandatory leg block is 37 chars (positions 23..60 for leg 1):
      // +0..7:   Operating Carrier PNR Code (7)
      // +7..10:  From City Airport Code (3)
      // +10..13: To City Airport Code (3)
      // +13..16: Operating Carrier Designator (3)
      // +16..21: Flight Number (5)
      // +21..24: Date of Flight - Julian Day of Year (3, '001'..'366')
      // +24..25: Compartment Code (1)
      // +25..29: Seat Number (4)
      // +29..34: Check-in Sequence Number (5)
      // +34..35: Passenger Status (1)
      // +35..37: Field Size of following variable-size field (2 hex digits)
      if (cursor + 35 > cleaned.length) break;

      final pnr = cleaned.substring(cursor, cursor + 7).trim();
      final origin = cleaned.substring(cursor + 7, cursor + 10).trim().toUpperCase();
      final dest = cleaned.substring(cursor + 10, cursor + 13).trim().toUpperCase();
      final carrier = cleaned.substring(cursor + 13, cursor + 16).trim().toUpperCase();
      final flightNumRaw = cleaned.substring(cursor + 16, cursor + 21).trim().toUpperCase();
      final julianRaw = cleaned.substring(cursor + 21, cursor + 24).trim();
      final compartment = cleaned.substring(cursor + 24, cursor + 25).trim().toUpperCase();
      final seatRaw = cleaned.substring(cursor + 25, cursor + 29).trim().toUpperCase();
      final seqRaw = cleaned.substring(cursor + 29, cursor + 34).trim();

      var variableSize = 0;
      if (cursor + 37 <= cleaned.length) {
        final sizeHex = cleaned.substring(cursor + 35, cursor + 37).trim();
        variableSize = int.tryParse(sizeHex, radix: 16) ?? 0;
      }

      final variableStart = cursor + 37;
      final variableEnd = (variableStart + variableSize) <= cleaned.length
          ? (variableStart + variableSize)
          : cleaned.length;
      final variableBlock = variableStart < cleaned.length
          ? cleaned.substring(variableStart, variableEnd)
          : '';

      // Advance cursor past mandatory leg block + variable conditional block
      cursor = variableEnd;

      // Validate IATA airport codes
      if (!RegExp(r'^[A-Z]{3}$').hasMatch(origin) ||
          !RegExp(r'^[A-Z]{3}$').hasMatch(dest)) {
        continue;
      }

      final julianDay = int.tryParse(julianRaw);
      final departureDate = julianDay != null && julianDay >= 1 && julianDay <= 366
          ? resolveJulianDate(julianDay, referenceUtc: refNow)
          : DateTime.utc(refNow.year, refNow.month, refNow.day, 12);

      // Extract optional Frequent Flyer info from conditional variable block
      final ff = _extractFrequentFlyer(variableBlock, isFirstLeg: legIdx == 0);

      legs.add(
        ParsedBoardingPassLeg(
          originIata: origin,
          destinationIata: dest,
          airlineCode: carrier,
          flightNumber: _normalizeFlightNumber(flightNumRaw),
          departureDateUtc: departureDate,
          hasExplicitTime: false,
          passengerName: passengerName,
          confirmationCode: pnr.isEmpty ? null : pnr,
          cabinClass: _decodeCabin(compartment),
          seatNumber: _normalizeSeat(seatRaw),
          sequenceNumber: seqRaw.isEmpty ? null : seqRaw.replaceFirst(RegExp(r'^0+'), ''),
          frequentFlyerAirline: ff?.$1,
          frequentFlyerNumber: ff?.$2,
          rawBarcode: cleaned,
        ),
      );
    }

    return legs;
  }

  /// Parses an Apple/Google `.pkpass` ZIP archive, decoding both the embedded
  /// IATA BCBP barcode and rich `pass.json` fields (gate, terminal, departure
  /// time, boarding group).
  static List<ParsedBoardingPassLeg> parsePkpassBytes(
    Uint8List bytes, {
    DateTime? nowUtc,
  }) {
    final archive = ZipDecoder().decodeBytes(bytes, verify: false);
    ArchiveFile? passFile;
    for (final file in archive.files) {
      if (file.name.toLowerCase() == 'pass.json') {
        passFile = file;
        break;
      }
    }
    if (passFile == null) {
      throw const FormatException('Archive does not contain pass.json.');
    }

    final rawJson = utf8.decode(
      passFile.content as List<int>,
      allowMalformed: true,
    );
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('pass.json is not a JSON object.');
    }

    final refNow = (nowUtc ?? DateTime.now()).toUtc();
    String? barcodeMessage;

    final barcodes = decoded['barcodes'];
    if (barcodes is List) {
      for (final entry in barcodes) {
        if (entry is Map && entry['message'] is String) {
          final msg = (entry['message'] as String).trim();
          if (msg.isNotEmpty) {
            barcodeMessage = msg;
            if (looksLikeBcbp(msg)) break;
          }
        }
      }
    }
    if (barcodeMessage == null) {
      final legacyBarcode = decoded['barcode'];
      if (legacyBarcode is Map && legacyBarcode['message'] is String) {
        barcodeMessage = (legacyBarcode['message'] as String).trim();
      }
    }

    // Extract supplemental pass.json boardingPass fields
    final relevantDateRaw = decoded['relevantDate'] as String?;
    final relevantDateUtc = relevantDateRaw != null
        ? DateTime.tryParse(relevantDateRaw)?.toUtc()
        : null;

    final fieldMap = _extractPassFieldMap(decoded['boardingPass']);
    final gate = _firstNonEmpty(fieldMap, const <String>['gate', 'boardinggate', 'departuregate']);
    final terminal = _firstNonEmpty(fieldMap, const <String>['terminal', 'departureterminal']);
    final zone = _firstNonEmpty(fieldMap, const <String>['zone', 'group', 'boardinggroup', 'boardingzone']);
    final seatFromPass = _firstNonEmpty(fieldMap, const <String>['seat', 'seatnumber']);
    final pnrFromPass = _firstNonEmpty(fieldMap, const <String>['pnr', 'confirmation', 'confirmationcode', 'recordlocator', 'bookingref']);

    if (barcodeMessage != null && looksLikeBcbp(barcodeMessage)) {
      final legs = parseBarcode(barcodeMessage, nowUtc: relevantDateUtc ?? refNow);
      if (legs.isNotEmpty) {
        return <ParsedBoardingPassLeg>[
          for (var i = 0; i < legs.length; i++)
            i == 0
                ? legs[i].copyWith(
                    departureDateUtc: relevantDateUtc ?? legs[i].departureDateUtc,
                    hasExplicitTime: relevantDateUtc != null,
                    departureGate: gate ?? legs[i].departureGate,
                    departureTerminal: terminal ?? legs[i].departureTerminal,
                    boardingZone: zone ?? legs[i].boardingZone,
                    seatNumber: legs[i].seatNumber ?? seatFromPass,
                    confirmationCode: legs[i].confirmationCode ?? pnrFromPass,
                  )
                : legs[i],
        ];
      }
    }

    // Fallback: synthesize from pass.json primary/secondary fields if no BCBP barcode
    final orig = _firstIata(fieldMap, const <String>['origin', 'from', 'departure', 'depart']);
    final dest = _firstIata(fieldMap, const <String>['destination', 'to', 'arrival', 'arrive']);
    if (orig != null && dest != null) {
      final flightStr = _firstNonEmpty(fieldMap, const <String>['flight', 'flightnumber', 'flightno']) ?? '';
      final match = RegExp(r'^([A-Za-z0-9]{2})\s*0*(\d{1,4})$').firstMatch(flightStr.trim());
      return <ParsedBoardingPassLeg>[
        ParsedBoardingPassLeg(
          originIata: orig,
          destinationIata: dest,
          airlineCode: match?.group(1)?.toUpperCase() ?? 'LOG',
          flightNumber: match?.group(2) ?? '000',
          departureDateUtc: relevantDateUtc ?? DateTime.utc(refNow.year, refNow.month, refNow.day, 12),
          hasExplicitTime: relevantDateUtc != null,
          seatNumber: seatFromPass,
          confirmationCode: pnrFromPass,
          departureGate: gate,
          departureTerminal: terminal,
          boardingZone: zone,
          rawBarcode: barcodeMessage ?? 'pkpass',
        ),
      ];
    }

    return const <ParsedBoardingPassLeg>[];
  }

  /// Resolves an IATA Julian day-of-year (`1` = Jan 1, `365/366` = Dec 31) to
  /// the nearest plausible UTC date relative to [referenceUtc].
  static DateTime resolveJulianDate(
    int julianDay, {
    required DateTime referenceUtc,
  }) {
    final ref = referenceUtc.toUtc();
    DateTime best = DateTime.utc(ref.year, 1, 1).add(Duration(days: julianDay - 1));
    var bestDiff = best.difference(ref).abs();

    for (final candidateYear in <int>[ref.year - 1, ref.year, ref.year + 1]) {
      final candidate = DateTime.utc(candidateYear, 1, 1, 12)
          .add(Duration(days: julianDay - 1));
      final diff = candidate.difference(ref).abs();
      if (diff < bestDiff) {
        best = candidate;
        bestDiff = diff;
      }
    }
    return DateTime.utc(best.year, best.month, best.day, 12);
  }

  static String _normalizeBarcode(String raw) {
    // Preserve internal spacing (fixed-width BCBP fields depend on spaces!)
    // while removing leading/trailing newlines and stray carriage returns.
    return raw.replaceAll('\r', '').replaceAll('\n', '').trimRight();
  }

  static String? _prettifyName(String rawField) {
    final trimmed = rawField.trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split('/');
    String titleCase(String s) {
      return s
          .trim()
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
          .join(' ');
    }

    if (parts.length >= 2) {
      final surname = titleCase(parts[0]);
      final given = titleCase(parts[1]);
      return '$given $surname'.trim();
    }
    return titleCase(trimmed);
  }

  static String _normalizeFlightNumber(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '000';
    final stripped = trimmed.replaceFirst(RegExp(r'^0+'), '');
    return stripped.isEmpty ? '0' : stripped;
  }

  static String? _normalizeSeat(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '0000') return null;
    final stripped = trimmed.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    return stripped.isEmpty ? null : stripped;
  }

  static String? _decodeCabin(String code) {
    switch (code) {
      case 'F':
      case 'A':
      case 'P':
        return 'First';
      case 'J':
      case 'C':
      case 'D':
      case 'I':
      case 'Z':
        return 'Business';
      case 'W':
      case 'E':
        return 'Premium Economy';
      case 'Y':
      case 'B':
      case 'H':
      case 'K':
      case 'L':
      case 'M':
      case 'N':
      case 'O':
      case 'Q':
      case 'S':
      case 'T':
      case 'U':
      case 'V':
      case 'X':
        return 'Economy';
      default:
        return null;
    }
  }

  /// Extracts frequent flyer airline & number from IATA Res 792 conditional
  /// structured variable block when present.
  static (String, String)? _extractFrequentFlyer(
    String variableBlock, {
    required bool isFirstLeg,
  }) {
    if (variableBlock.length < 10) return null;
    var offset = 0;

    // On leg 1, conditional unique block starts with '>' + version + 2-hex-digit size
    if (isFirstLeg && variableBlock.startsWith('>')) {
      if (variableBlock.length < 4) return null;
      final uniqueSize = int.tryParse(variableBlock.substring(2, 4), radix: 16) ?? 0;
      offset = 4 + uniqueSize;
    }

    // Leg-level conditional block starts with 2-hex-digit size:
    // +0..2:   size (hex)
    // +2..5:   airline numeric code (3)
    // +5..15:  document/ticket number (10)
    // +15..16: selectee indicator (1)
    // +16..17: international doc verification (1)
    // +17..20: marketing carrier (3)
    // +20..23: frequent flyer airline designator (3)
    // +23..39: frequent flyer number (16)
    if (offset + 2 > variableBlock.length) return null;
    final legCondSize =
        int.tryParse(variableBlock.substring(offset, offset + 2), radix: 16) ?? 0;
    if (legCondSize < 25 || offset + 2 + 25 > variableBlock.length) return null;

    final start = offset + 2;
    final ffAirline = variableBlock.substring(start + 18, start + 21).trim().toUpperCase();
    final ffEnd = (start + 37 <= variableBlock.length)
        ? start + 37
        : variableBlock.length;
    final ffNumber = variableBlock.substring(start + 21, ffEnd).trim();
    if (ffNumber.isEmpty) return null;
    return (ffAirline, ffNumber);
  }

  static Map<String, String> _extractPassFieldMap(Object? boardingPassSection) {
    final result = <String, String>{};
    if (boardingPassSection is! Map) return result;
    const buckets = <String>[
      'headerFields',
      'primaryFields',
      'secondaryFields',
      'auxiliaryFields',
      'backFields',
    ];
    for (final bucket in buckets) {
      final list = boardingPassSection[bucket];
      if (list is! List) continue;
      for (final item in list) {
        if (item is! Map) continue;
        final key = (item['key'] as String? ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
        final label = (item['label'] as String? ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
        final value = '${item['value'] ?? ''}'.trim();
        if (value.isEmpty) continue;
        if (key.isNotEmpty) result.putIfAbsent(key, () => value);
        if (label.isNotEmpty) result.putIfAbsent(label, () => value);
      }
    }
    return result;
  }

  static String? _firstNonEmpty(Map<String, String> map, List<String> keys) {
    for (final k in keys) {
      final direct = map[k];
      if (direct != null && direct.isNotEmpty) return direct;
      for (final entry in map.entries) {
        if (entry.key.contains(k) && entry.value.isNotEmpty) {
          return entry.value;
        }
      }
    }
    return null;
  }

  static String? _firstIata(Map<String, String> map, List<String> keys) {
    final raw = _firstNonEmpty(map, keys);
    if (raw == null) return null;
    final upper = raw.trim().toUpperCase();
    if (RegExp(r'^[A-Z]{3}$').hasMatch(upper)) return upper;
    return null;
  }
}
