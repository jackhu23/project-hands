import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/database.dart';

/// The cloud schema: every migration, in the order Supabase applies them.
String migrations() {
  final files =
      Directory('supabase/migrations')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.sql'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return files.map((f) => f.readAsStringSync()).join('\n');
}

/// A cloud table's columns as `name type [not null]`, and its primary key,
/// read from its `create table` statement.
// shortcut: reads only the first `create table`, so a later migration that
// alters a recorded-data table goes unchecked; read information_schema from
// a migrated database instead once one does.
({List<String> columns, List<String> primaryKey}) cloudTable(
  String sql,
  String name,
) {
  final body = RegExp(
    'create table public\\.$name \\((.*?)\\n\\);',
    dotAll: true,
  ).firstMatch(sql)?.group(1);
  if (body == null) fail('No create table public.$name in the migrations');
  final columns = <String>[];
  var primaryKey = <String>[];
  for (final line in body.split('\n').map((l) => l.trim())) {
    final pk = RegExp(r'^primary key \((.*)\)').firstMatch(line);
    if (pk != null) {
      primaryKey = pk.group(1)!.split(',').map((c) => c.trim()).toList();
      continue;
    }
    final column = RegExp(
      r'^([a-z_]+) (text|bigint|double precision|timestamptz)( not null)?',
    ).firstMatch(line);
    if (column != null) columns.add(column.group(0)!);
  }
  return (columns: columns, primaryKey: primaryKey);
}

String postgresType(Object type) => switch (type) {
  DriftSqlType.string => 'text',
  DriftSqlType.int => 'bigint',
  DriftSqlType.double => 'double precision',
  DriftSqlType.dateTime => 'timestamptz',
  _ => throw UnsupportedError('No cloud type for $type'),
};

void main() {
  test('recorded-data tables mirror the drift tables one-to-one', () {
    final db = HandsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final sql = migrations();
    final recorded = <TableInfo>[
      db.sessions,
      db.exerciseRuns,
      db.trials,
      db.pauses,
      db.actions,
      db.touchSamples,
    ];

    for (final table in recorded) {
      final cloud = cloudTable(sql, table.actualTableName);
      expect(cloud.columns, [
        for (final c in table.$columns)
          '${c.name} ${postgresType(c.type)}${c.$nullable ? '' : ' not null'}',
      ], reason: table.actualTableName);
      expect(cloud.primaryKey, [
        for (final c in table.$primaryKey) c.name,
      ], reason: table.actualTableName);
    }
  });
}
