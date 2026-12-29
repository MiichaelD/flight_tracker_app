import 'dart:typed_data';

import 'sqlite_binary_reader_stub.dart'
    if (dart.library.io) 'sqlite_binary_reader_io.dart'
    if (dart.library.js_interop) 'sqlite_binary_reader_web.dart' as impl;

/// Reads flight rows directly from a binary SQLite 3 database file (`.sqlite`,
/// `.sqlite3`, `.db`) across both Native FFI (Android/iOS/Desktop) and Web WASM.
abstract final class SqliteBinaryReader {
  /// Standard 16-byte ASCII header `"SQLite format 3\0"`.
  static const List<int> _sqliteMagic = <int>[
    0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66,
    0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00,
  ];

  /// Returns `true` if [bytes] start with the SQLite 3 file header or
  /// [fileName] ends with `.sqlite`, `.sqlite3`, or `.db`.
  static bool isSqliteBinary(Uint8List bytes, {String? fileName}) {
    if (bytes.length >= _sqliteMagic.length) {
      var matches = true;
      for (var i = 0; i < _sqliteMagic.length; i++) {
        if (bytes[i] != _sqliteMagic[i]) {
          matches = false;
          break;
        }
      }
      if (matches) return true;
    }
    if (fileName != null) {
      final lower = fileName.toLowerCase();
      return lower.endsWith('.sqlite') ||
          lower.endsWith('.sqlite3') ||
          lower.endsWith('.db');
    }
    return false;
  }

  /// Opens [bytes] read-only in memory and extracts rows from the `flights`
  /// table (or the first table containing flight-route columns).
  static Future<List<Map<String, Object?>>> readFlightRows(Uint8List bytes) {
    return impl.readFlightRowsFromSqliteBytes(bytes);
  }
}
