import 'dart:typed_data';

import 'package:sqlite3/wasm.dart';

/// Web WASM implementation reading a binary `.sqlite`/`.db` payload in-memory
/// using the bundled `web/sqlite3.wasm` module.
Future<List<Map<String, Object?>>> readFlightRowsFromSqliteBytes(
  Uint8List bytes,
) async {
  final sqlite = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3.wasm'));
  final vfsName = 'flight-import-${DateTime.now().microsecondsSinceEpoch}';
  final vfs = InMemoryFileSystem(name: vfsName);
  const path = '/import.sqlite';

  final openResult = vfs.xOpen(
    Sqlite3Filename(path),
    SqlFlag.SQLITE_OPEN_CREATE | SqlFlag.SQLITE_OPEN_READWRITE,
  );
  openResult.file.xWrite(bytes, 0);
  openResult.file.xClose();

  sqlite.registerVirtualFileSystem(vfs);
  CommonDatabase? db;
  try {
    db = sqlite.open(path, vfs: vfsName, mode: OpenMode.readOnly);
    return _extractFlightRows(db);
  } finally {
    db?.close();
    sqlite.unregisterVirtualFileSystem(vfs);
  }
}

List<Map<String, Object?>> _extractFlightRows(CommonDatabase db) {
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
