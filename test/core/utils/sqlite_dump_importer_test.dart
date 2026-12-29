import 'dart:io';

import 'package:flight_tracker/core/utils/flight_notes_importer.dart';
import 'package:flight_tracker/core/utils/sqlite_binary_reader.dart';
import 'package:flight_tracker/core/utils/sqlite_dump_importer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  const notesImporter = FlightNotesImporter();
  const sqlImporter = SqliteDumpImporter();
  final now = DateTime.utc(2026, 12, 27, 20, 0);

  group('SqliteDumpImporter (.sql text dumps)', () {
    test('round-trips exported SQLite .sql dump losslessly including quotes in comments', () {
      final seeded = notesImporter.parse(
        '''
SFO - ORD 2025 Nov - O'Hare layover, smooth ride
SFO - PTY 2026 Nov
''',
        nowUtc: now,
      );
      expect(seeded.flights, hasLength(2));

      final sqlDump = SqliteDumpImporter.exportSqlDump(seeded.flights);
      expect(SqliteDumpImporter.looksLikeSqlDump(sqlDump), isTrue);

      // Re-importing through FlightNotesImporter should auto-detect SQL dump!
      final reimported = notesImporter.parse(sqlDump, nowUtc: now);
      expect(reimported.flights, hasLength(2));
      expect(
        reimported.flights.first.passenger?.notes,
        "O'Hare layover, smooth ride",
      );
      expect(reimported.flights.last.destination.iataCode, 'PTY');
    });

    test('imports third-party relational SQLite .sql dump without payload_json', () {
      const genericSql = '''
BEGIN TRANSACTION;
CREATE TABLE flights (origin TEXT, dest TEXT, date TEXT, airline TEXT, flight_number TEXT, comment TEXT);
INSERT INTO flights (origin, dest, date, airline, flight_number, comment) VALUES
  ('SFO', 'LHR', '2026-09-12T19:30:00Z', 'BA', '286', 'Upper deck window'),
  ('JKF', 'SAN', '2025-06-01T14:00:00Z', 'DL', '410', NULL);
COMMIT;
''';

      final result = sqlImporter.parseSqlDump(genericSql, nowUtc: now);
      expect(result.flights, hasLength(2));
      expect(result.flights.first.designator, 'BA 286');
      expect(result.flights.first.passenger?.notes, 'Upper deck window');
      expect(result.flights.last.origin.iataCode, 'JFK');
      expect(result.normalizedAliases, contains('JKF → JFK'));
    });
  });

  group('SqliteBinaryReader (binary .sqlite / .db files)', () {
    test('reads flights directly from a real binary SQLite 3 database file', () async {
      final tempDir = await Directory.systemTemp.createTemp('flight_sqlite_test_');
      addTearDown(() => tempDir.delete(recursive: true));
      final dbPath = '${tempDir.path}/sample_export.sqlite';

      final db = sqlite3.open(dbPath);
      try {
        db.execute('''
          CREATE TABLE flights (
            origin_iata TEXT,
            destination_iata TEXT,
            departure_date TEXT,
            airline_code TEXT,
            flight_number TEXT,
            notes TEXT
          );
        ''');
        db.execute(
          "INSERT INTO flights VALUES ('SFO', 'NRT', '2025-12-18T11:00:00Z', 'JL', '001', 'Great ramen');",
        );
        db.execute(
          "INSERT INTO flights VALUES ('NRT', 'SFO', '2025-12-29T17:00:00Z', 'JL', '002', NULL);",
        );
      } finally {
        db.close();
      }

      final bytes = await File(dbPath).readAsBytes();
      expect(
        SqliteBinaryReader.isSqliteBinary(bytes, fileName: 'sample_export.sqlite'),
        isTrue,
      );

      final rows = await SqliteBinaryReader.readFlightRows(bytes);
      expect(rows, hasLength(2));

      final imported = sqlImporter.parseRows(rows, nowUtc: now);
      expect(imported.flights, hasLength(2));
      expect(imported.flights.first.designator, 'JL 001');
      expect(imported.flights.first.passenger?.notes, 'Great ramen');
      expect(imported.flights.first.distanceMiles, greaterThan(5000));
    });
  });
}
