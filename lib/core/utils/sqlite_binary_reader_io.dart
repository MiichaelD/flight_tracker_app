import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

/// Native FFI implementation reading a binary `.sqlite`/`.db` payload purely
/// in memory via [InMemoryFileSystem] (zero temp files on disk).
Future<List<Map<String, Object?>>> readFlightRowsFromSqliteBytes(
  Uint8List bytes,
) async {
  final vfsName = 'flight-import-${DateTime.now().microsecondsSinceEpoch}';
  final vfs = InMemoryFileSystem(name: vfsName);
  const path = '/import.sqlite';

  final openResult = vfs.xOpen(
    Sqlite3Filename(path),
    SqlFlag.SQLITE_OPEN_CREATE | SqlFlag.SQLITE_OPEN_READWRITE,
  );
  openResult.file.xWrite(bytes, 0);
  openResult.file.xClose();

  sqlite3.registerVirtualFileSystem(vfs);
  Database? db;
  try {
    db = sqlite3.open(path, vfs: vfsName, mode: OpenMode.readOnly);
    return _extractFlightRows(db);
  } finally {
    db?.close();
    sqlite3.unregisterVirtualFileSystem(vfs);
  }
}

List<Map<String, Object?>> _extractFlightRows(Database db) {
  final tablesResult = db.select(
    "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
  );
  final tableNames =
      tablesResult.map((r) => r['name'] as String).toList(growable: false);

  String? targetTable;
  for (final name in tableNames) {
    if (name.toLowerCase() == 'flights') {
      targetTable = name;
      break;
    }
  }
  final resolvedTable = targetTable ??
      tableNames.firstWhere(
        (name) => name.toLowerCase().contains('flight'),
        orElse: () => tableNames.isNotEmpty ? tableNames.first : '',
      );

  if (resolvedTable.isEmpty) {
    throw const FormatException(
      'This SQLite database does not contain any tables.',
    );
  }

  final escaped = resolvedTable.replaceAll('"', '""');
  final result = db.select('SELECT * FROM "$escaped"');
  final rows = <Map<String, Object?>>[];
  for (final row in result) {
    final map = <String, Object?>{};
    for (var i = 0; i < result.columnNames.length; i++) {
      map[result.columnNames[i]] = row.columnAt(i);
    }
    rows.add(map);
  }
  return rows;
}
