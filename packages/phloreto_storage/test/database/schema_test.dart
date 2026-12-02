import 'dart:io';

import 'package:phloreto_storage/src/constants.dart';
import 'package:phloreto_storage/src/storage_database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

import '../helpers.dart';

void main() {
  configureSqliteForTests();

  test('Given the checked-in schema snapshot When compared Then it matches the Drift schema', () async {
    final snapshot = _schemaFile().readAsStringSync();
    final snapshotDb = sqlite.sqlite3.openInMemory();
    addTearDown(snapshotDb.close);
    snapshotDb.execute(snapshot);

    final database = await openTestStorage();
    addTearDown(database.close);

    expect(_sqliteObjectNames(snapshotDb, 'table'), await _driftObjectNames(database, 'table'));
    expect(_sqliteObjectNames(snapshotDb, 'index'), await _driftObjectNames(database, 'index'));

    for (final table in _sqliteObjectNames(snapshotDb, 'table')) {
      expect(_sqliteColumns(snapshotDb, table), await _driftColumns(database, table), reason: 'columns of $table');
    }
  });

  test('Given a new database When inspected Then the schema version is in user_version', () async {
    final database = await openTestStorage();
    addTearDown(database.close);

    final row = await database.customSelect('PRAGMA user_version').getSingle();
    expect(row.read<int>('user_version'), storageSchemaVersion);
  });

  test('Given a schema version Then its Drift snapshot is checked in', () {
    expect(File('drift_schemas/drift_schema_v$storageSchemaVersion.json').existsSync(), isTrue);
  });
}

Set<String> _sqliteObjectNames(sqlite.Database db, String type) {
  return db
      .select(
        "SELECT name FROM sqlite_master "
        "WHERE type = ? AND name NOT LIKE 'sqlite_%'",
        <Object?>[type],
      )
      .map((row) => row['name'] as String)
      .toSet();
}

Future<Set<String>> _driftObjectNames(StorageDatabase db, String type) async {
  final rows = await db
      .customSelect(
        "SELECT name FROM sqlite_master "
        "WHERE type = '$type' AND name NOT LIKE 'sqlite_%'",
      )
      .get();
  return {for (final row in rows) row.read<String>('name')};
}

List<String> _sqliteColumns(sqlite.Database db, String table) {
  return db
      .select('PRAGMA table_info("$table")')
      .map((row) => '${row['name']}|${row['type']}|${row['notnull']}|${row['pk']}')
      .toList();
}

Future<List<String>> _driftColumns(StorageDatabase db, String table) async {
  final rows = await db.customSelect('PRAGMA table_info("$table")').get();
  return [
    for (final row in rows)
      '${row.read<String>('name')}|${row.read<String>('type')}|'
          '${row.read<int>('notnull')}|${row.read<int>('pk')}',
  ];
}

File _schemaFile() {
  final candidates = <File>[
    File('schema/current.sql'),
    File('../schema/current.sql'),
    File('packages/phloreto_storage/schema/current.sql'),
  ];
  for (final file in candidates) {
    if (file.existsSync()) return file;
  }
  throw StateError('schema/current.sql not found from ${Directory.current.path}');
}
