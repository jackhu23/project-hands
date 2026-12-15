import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/session.dart';
import 'package:hands/database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'test_app.dart';

/// Tables shared by the historic level builds and the newer pairing build.
/// Their dates use the same text format as the v2 database migration fixture.
void createLegacyCore(sqlite.Database raw, {required bool hasHold}) {
  for (final sql in [
    'CREATE TABLE patients (id TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL)',
    'CREATE TABLE sessions (id TEXT NOT NULL PRIMARY KEY, patient_id TEXT NOT NULL REFERENCES patients(id), started_at TEXT NOT NULL, ended_at TEXT)',
    'CREATE TABLE exercise_runs (id TEXT NOT NULL PRIMARY KEY, session_id TEXT NOT NULL REFERENCES sessions(id), exercise TEXT NOT NULL, difficulty_level INTEGER NOT NULL, balloon_count INTEGER NOT NULL, area_width REAL NOT NULL, area_height REAL NOT NULL, started_at TEXT NOT NULL, ended_at TEXT, outcome TEXT, progression_level INTEGER, unlocked_level INTEGER${hasHold ? ', hold_milliseconds INTEGER NOT NULL DEFAULT 0' : ''})',
    'CREATE TABLE trials (id TEXT NOT NULL PRIMARY KEY, exercise_run_id TEXT NOT NULL REFERENCES exercise_runs(id), number INTEGER NOT NULL, center_x REAL NOT NULL, center_y REAL NOT NULL, body_width REAL NOT NULL, body_height REAL NOT NULL, zone INTEGER NOT NULL, presented_at TEXT NOT NULL, completed_at TEXT, status TEXT NOT NULL)',
    'CREATE TABLE pauses (exercise_run_id TEXT NOT NULL REFERENCES exercise_runs(id), number INTEGER NOT NULL, paused_at TEXT NOT NULL, resumed_at TEXT, PRIMARY KEY (exercise_run_id, number))',
    'CREATE TABLE actions (id TEXT NOT NULL PRIMARY KEY, trial_id TEXT NOT NULL REFERENCES trials(id), touchdown_at TEXT NOT NULL, lift_off_at TEXT NOT NULL, outcome TEXT NOT NULL)',
    'CREATE TABLE touch_samples (action_id TEXT NOT NULL REFERENCES actions(id), sequence INTEGER NOT NULL, time TEXT NOT NULL, x REAL NOT NULL, y REAL NOT NULL, pressure REAL NOT NULL, kind TEXT NOT NULL, PRIMARY KEY (action_id, sequence))',
    'CREATE TABLE balloon_levels (patient_id TEXT NOT NULL REFERENCES patients(id), level INTEGER NOT NULL, difficulty_level INTEGER NOT NULL, unlocked INTEGER NOT NULL${hasHold ? ', hold_milliseconds INTEGER NOT NULL DEFAULT 0' : ''}, PRIMARY KEY (patient_id, level))',
    "INSERT INTO patients VALUES ('old', '2026-11-01T09:00:00.000')",
    "INSERT INTO sessions VALUES ('s1', 'old', '2026-11-27T14:05:00.000', '2026-11-27T14:05:31.000')",
    "INSERT INTO exercise_runs (id, session_id, exercise, difficulty_level, balloon_count, area_width, area_height, started_at, ended_at, outcome, progression_level, unlocked_level) VALUES ('r1', 's1', 'Balloon Touch', 2, 1, 1000, 600, '2026-11-27T14:05:00.000', '2026-11-27T14:05:31.000', 'completed', 2, 3)",
    "INSERT INTO trials VALUES ('t1', 'r1', 1, 500, 300, 80, 100, 2, '2026-11-27T14:05:01.000', '2026-11-27T14:05:02.000', 'completed')",
    "INSERT INTO balloon_levels (patient_id, level, difficulty_level, unlocked) VALUES ('old', 2, 3, 1)",
    if (hasHold)
      "UPDATE exercise_runs SET hold_milliseconds = 1200 WHERE id = 'r1'",
    if (hasHold) "UPDATE balloon_levels SET hold_milliseconds = 1200 WHERE patient_id = 'old'",
  ]) {
    raw.execute(sql);
  }
}

void main() {
  for (final variant in [
    (name: 'levels v3', version: 3, hasHold: false),
    (name: 'levels v4', version: 4, hasHold: true),
    // A current app opening v4 as v3 could leave the levels tables intact
    // while recording version 3, without ever creating the pairing tables.
    (name: 'levels v4 already opened as v3', version: 3, hasHold: true),
    (name: 'coastal v5 with missing tables', version: 5, hasHold: true),
  ]) {
    test(
      '${variant.name} is repaired without losing exercise or level data',
      () async {
        final db = HandsDatabase(
          NativeDatabase.memory(
            setup: (raw) {
              createLegacyCore(raw, hasHold: variant.hasHold);
              raw.execute('PRAGMA user_version = ${variant.version}');
            },
          ),
        );
        addTearDown(db.close);

        expect(await db.launch(), isNull);
        final oldRun = (await db.runs()).single;
        expect(oldRun.run.id, 'r1');
        expect(oldRun.run.sessionId, 's1');
        expect(oldRun.trials.single.id, 't1');
        final level = await db
            .customSelect('SELECT * FROM balloon_levels')
            .getSingle();
        expect(level.read<String>('patient_id'), 'old');
        expect(level.read<int>('level'), 2);
        expect(level.read<int>('difficulty_level'), 3);
        final extraRun = await db
            .customSelect('SELECT * FROM exercise_runs WHERE id = \'r1\'')
            .getSingle();
        expect(extraRun.read<int>('progression_level'), 2);
        expect(extraRun.read<int>('unlocked_level'), 3);
        if (variant.hasHold) {
          expect(level.read<int>('hold_milliseconds'), 1200);
          expect(extraRun.read<int>('hold_milliseconds'), 1200);
        }

        await db.cachePatientState(evelynState());
        expect(await db.launch(), 'P-001');
        expect((await db.cachedPatientState())!.profile.patientId, 'P-001');
        expect((await db.runs()).single.run.id, 'r1');
        expect(await db.queuedRunIds(), ['r1']);

        // A new run must still be writable alongside legacy extra columns.
        final session = Session(patientId: 'P-001', balloonCount: 1)
          ..presentNextTrial(const Size(1000, 800));
        await db.saveSession(session);
        expect(await db.select(db.exerciseRuns).get(), hasLength(2));
      },
    );
  }

  test('an intact v3 pairing cache survives the repair', () async {
    // First create an actual current-schema cache with the app's own code.
    // Reopening the same SQLite connection at version 3 emulates a tablet
    // that successfully paired before this schema repair existed.
    final raw = sqlite.sqlite3.openInMemory();
    final original = HandsDatabase(
      NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
    );
    await original.cachePatientState(evelynState());
    await original.close();
    raw.execute('PRAGMA user_version = 3');
    final reopened = HandsDatabase(NativeDatabase.opened(raw));
    addTearDown(reopened.close);

    expect(await reopened.launch(), 'P-001');
    final cached = await reopened.cachedPatientState();
    expect(cached!.profile.fullName, evelynState().profile.fullName);
    expect(cached.planHistory, evelynState().planHistory);
    expect(cached.otNote, evelynState().otNote);
  });

  test(
    'coastal v5 keeps the pairing cache and queues completed runs',
    () async {
      final raw = sqlite.sqlite3.openInMemory();
      final original = HandsDatabase(
        NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
      );
      await original.cachePatientState(evelynState());
      await original.close();
      raw.execute('DROP TABLE outbox');
      raw.execute('ALTER TABLE patients DROP COLUMN plus_one_played_on');
      raw.execute(
        "INSERT INTO sessions (id, patient_id, started_at, ended_at) VALUES ('s1', 'P-001', '2026-12-10T10:00:00.000', '2026-12-10T10:01:00.000')",
      );
      raw.execute(
        "INSERT INTO exercise_runs (id, session_id, exercise, difficulty_level, balloon_count, area_width, area_height, started_at, ended_at, outcome) VALUES ('old', 's1', 'Balloon Touch', 1, 1, 800, 600, '2026-12-10T10:00:00.000', '2026-12-10T10:01:00.000', 'completed')",
      );
      raw.execute('PRAGMA user_version = 5');
      final reopened = HandsDatabase(NativeDatabase.opened(raw));
      addTearDown(reopened.close);

      expect(await reopened.launch(), 'P-001');
      expect(
        (await reopened.cachedPatientState())!.profile.fullName,
        evelynState().profile.fullName,
      );
      expect(await reopened.queuedRunIds(), ['old']);
      final patient = await reopened.select(reopened.patients).getSingle();
      expect(patient.plusOnePlayedOn, isNull);
    },
  );

  test(
    'main v5 keeps existing outbox and does not requeue synced runs',
    () async {
      final raw = sqlite.sqlite3.openInMemory();
      final original = HandsDatabase(
        NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
      );
      await original.cachePatientState(evelynState());
      await original.close();
      raw.execute(
        "UPDATE patients SET plus_one_played_on = '2026-12-10' WHERE id = 'P-001'",
      );
      raw.execute(
        "INSERT INTO sessions (id, patient_id, started_at, ended_at) VALUES ('s1', 'P-001', '2026-12-10T10:00:00.000', '2026-12-10T10:01:00.000')",
      );
      for (final id in ['queued', 'synced']) {
        raw.execute(
          "INSERT INTO exercise_runs (id, session_id, exercise, difficulty_level, balloon_count, area_width, area_height, started_at, ended_at, outcome) VALUES (?, 's1', 'Balloon Touch', 1, 1, 800, 600, '2026-12-10T10:00:00.000', '2026-12-10T10:01:00.000', 'completed')",
          [id],
        );
      }
      raw.execute("INSERT INTO outbox (run_id) VALUES ('queued')");
      raw.execute('PRAGMA user_version = 5');
      final reopened = HandsDatabase(NativeDatabase.opened(raw));
      addTearDown(reopened.close);

      expect(await reopened.launch(), 'P-001');
      expect(await reopened.queuedRunIds(), ['queued']);
      final patient = await reopened.select(reopened.patients).getSingle();
      expect(patient.plusOnePlayedOn, '2026-12-10');
      expect((await reopened.runs()).map((r) => r.run.id).toSet(), {
        'queued',
        'synced',
      });
    },
  );
}
