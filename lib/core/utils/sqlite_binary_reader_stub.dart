import 'dart:typed_data';

Future<List<Map<String, Object?>>> readFlightRowsFromSqliteBytes(
  Uint8List bytes,
) {
  throw UnsupportedError(
    'Reading binary SQLite databases is not supported on this platform.',
  );
}
