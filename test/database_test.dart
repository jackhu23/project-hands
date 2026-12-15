import 'dart:io';
import 'dart:ui';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/session.dart';
import 'package:hands/database.dart';
import 'package:hands/models.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'test_app.dart';

HandsDatabase openTestDatabase() {
  final db = HandsDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

/// A Session with one popped balloon and one still showing.
Session playedSession(String patientId) {
  final session = Session(patientId: patientId, balloonCount: 3);
  session.presentNextTrial(const Size(1000, 800));
  session.completeTrial(session.exerciseRun.activeTrial!);
  session.presentNextTrial(const Size(1000, 800));
  return session;
}

/// Checks [actual] holds everything in [expected], field by field, since
/// records compare their lists by identity.
void expectSameState(PatientState? actual, PatientState expected) {
  expect(actual, isNotNull);
  expect(actual!.profile, expected.profile);
  expect(actual.paired, expected.paired);
  expect(actual.planHistory, expected.planHistory);
  expect(actual.otNote, expected.otNote);
  expect(actual.nextAppointment, expected.nextAppointment);
  expect(actual.ot, expected.ot);
}

/// A second synthetic Patient, with nothing set but a cleared Plan.
PatientState marcusState() => (
  profile: PatientProfile(
    patientId: 'P-002',
    fullName: 'Marcus Bell',
    birthday: DateTime(1961, 7, 30),
    startDate: DateTime(2026, 11, 18),
  ),
  paired: true,
  planHistory: [
    (effectiveFrom: DateTime(2026, 12, 1), plan: Plan(weekdays: {}, items: [])),
  ],
  otNote: null,
  nextAppointment: null,
  ot: evelynState().ot,
);

void main() {
  test('what the OT sets is cached and read back', () async {
    final db = openTestDatabase();

    await db.cachePatientState(evelynState());

    expectSameState(await db.cachedPatientState(), evelynState());
  });

  test('a newer download replaces the cache, cleared parts included', () async {
    final db = openTestDatabase();
    await db.cachePatientState(evelynState());

    await db.cachePatientState(marcusState());

    expectSameState(await db.cachedPatientState(), marcusState());
  });

  test('the cache is always of the paired Patient', () async {
    final db = openTestDatabase();
    final s = evelynState();

    await db.cachePatientState((
      profile: s.profile,
      paired: false,
      planHistory: s.planHistory,
      otNote: s.otNote,
      nextAppointment: s.nextAppointment,
      ot: s.ot,
    ));

    expect((await db.cachedPatientState())!.paired, isTrue);
  });

  test('a read during a refresh sees one download, never a mix', () async {
    final db = openTestDatabase();
    await db.cachePatientState(evelynState());

    final read = db.cachedPatientState();
    await db.cachePatientState(marcusState());
    final state = (await read)!;

    expectSameState(
      state,
      state.profile.patientId == 'P-001' ? evelynState() : marcusState(),
    );
  });

  test('nothing is cached before Pairing', () async {
    final db = openTestDatabase();

    expect(await db.cachedPatientState(), isNull);
  });

  test('first launch with no Pairing creates no Patient', () async {
    final db = openTestDatabase();

    expect(await db.launch(), isNull);
    expect(await db.select(db.patients).get(), isEmpty);
  });

  test('launch returns the paired Patient', () async {
    final db = openTestDatabase();
    await db.cachePatientState(evelynState());

    expect(await db.launch(), 'P-001');
    expect(await db.select(db.patients).get(), hasLength(1));
  });

  test('a version 2 database keeps its runs on upgrade', () async {
    final db = HandsDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          // The version 2 schema, as drift created it.
          for (final sql in [
            'CREATE TABLE "patients" ("id" TEXT NOT NULL, "created_at" TEXT NOT NULL, PRIMARY KEY ("id"))',
            'CREATE TABLE "sessions" ("id" TEXT NOT NULL, "patient_id" TEXT NOT NULL REFERENCES patients (id), "started_at" TEXT NOT NULL, "ended_at" TEXT NULL, PRIMARY KEY ("id"))',
            'CREATE TABLE "exercise_runs" ("id" TEXT NOT NULL, "session_id" TEXT NOT NULL REFERENCES sessions (id), "exercise" TEXT NOT NULL, "difficulty_level" INTEGER NOT NULL, "balloon_count" INTEGER NOT NULL, "area_width" REAL NOT NULL, "area_height" REAL NOT NULL, "started_at" TEXT NOT NULL, "ended_at" TEXT NULL, "outcome" TEXT NULL, PRIMARY KEY ("id"))',
            'CREATE TABLE "trials" ("id" TEXT NOT NULL, "exercise_run_id" TEXT NOT NULL REFERENCES exercise_runs (id), "number" INTEGER NOT NULL, "center_x" REAL NOT NULL, "center_y" REAL NOT NULL, "body_width" REAL NOT NULL, "body_height" REAL NOT NULL, "zone" INTEGER NOT NULL, "presented_at" TEXT NOT NULL, "completed_at" TEXT NULL, "status" TEXT NOT NULL, PRIMARY KEY ("id"))',
            'CREATE TABLE "pauses" ("exercise_run_id" TEXT NOT NULL REFERENCES exercise_runs (id), "number" INTEGER NOT NULL, "paused_at" TEXT NOT NULL, "resumed_at" TEXT NULL, PRIMARY KEY ("exercise_run_id", "number"))',
            'CREATE TABLE "actions" ("id" TEXT NOT NULL, "trial_id" TEXT NOT NULL REFERENCES trials (id), "touchdown_at" TEXT NOT NULL, "lift_off_at" TEXT NOT NULL, "outcome" TEXT NOT NULL, PRIMARY KEY ("id"))',
            'CREATE TABLE "touch_samples" ("action_id" TEXT NOT NULL REFERENCES actions (id), "sequence" INTEGER NOT NULL, "time" TEXT NOT NULL, "x" REAL NOT NULL, "y" REAL NOT NULL, "pressure" REAL NOT NULL, "kind" TEXT NOT NULL, PRIMARY KEY ("action_id", "sequence"))',
            "INSERT INTO patients VALUES ('old', '2026-11-01T09:00:00.000')",
            "INSERT INTO sessions VALUES ('s1', 'old', '2026-11-27T14:05:00.000', '2026-11-27T14:05:31.000')",
            "INSERT INTO exercise_runs VALUES ('r1', 's1', 'Balloon Touch', 2, 1, 1000, 600, '2026-11-27T14:05:00.000', '2026-11-27T14:05:31.000', 'completed')",
            "INSERT INTO trials VALUES ('t1', 'r1', 1, 500, 300, 80, 100, 2, '2026-11-27T14:05:01.000', '2026-11-27T14:05:02.000', 'completed')",
            'PRAGMA user_version = 2',
          ]) {
            raw.execute(sql);
          }
        },
      ),
    );
    addTearDown(db.close);

    expect(await db.launch(), isNull);
    final record = (await db.runs()).single;
    expect(record.run.id, 'r1');
    expect(record.trials.single.id, 't1');
    await db.cachePatientState(evelynState());
    expect(await db.cachedPatientState(), isNotNull);
  });

  test('a version 3 database keeps its Patient and Plan on upgrade', () async {
    final db = HandsDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          // The version 3 schema: patients without plus_one_played_on.
          for (final sql in [
            'CREATE TABLE "patients" ("id" TEXT NOT NULL, "created_at" TEXT NOT NULL, PRIMARY KEY ("id"))',
            'CREATE TABLE "plan_versions" ("patient_id" TEXT NOT NULL REFERENCES patients (id), "number" INTEGER NOT NULL, "effective_from" TEXT NOT NULL, "weekdays" INTEGER NOT NULL, PRIMARY KEY ("patient_id", "number"))',
            'CREATE TABLE "exercise_runs" ("id" TEXT NOT NULL, "session_id" TEXT NOT NULL REFERENCES sessions (id), "exercise" TEXT NOT NULL, "difficulty_level" INTEGER NOT NULL, "balloon_count" INTEGER NOT NULL, "area_width" REAL NOT NULL, "area_height" REAL NOT NULL, "started_at" TEXT NOT NULL, "ended_at" TEXT NULL, "outcome" TEXT NULL, PRIMARY KEY ("id"))',
            "INSERT INTO patients VALUES ('P-001', '2026-11-01T09:00:00.000')",
            "INSERT INTO plan_versions VALUES ('P-001', 1, '2026-11-01T09:00:00.000', 62)",
            'PRAGMA user_version = 3',
          ]) {
            raw.execute(sql);
          }
        },
      ),
    );
    addTearDown(db.close);

    final row = await db.select(db.patients).getSingle();
    expect(row.id, 'P-001');
    expect(row.plusOnePlayedOn, isNull);
    expect((await db.select(db.planVersions).get()).single.weekdays, 62);
    final today = DateTime(2026, 12, 10);
    expect(await db.claimPlusOne('P-001', today), isTrue);
    expect(await db.claimPlusOne('P-001', today), isFalse);
  });

  test('a version 4 database queues its ended runs for upload', () async {
    final dir = Directory.systemTemp.createTempSync('hands-v4');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/hands.sqlite');
    // Built now, then taken back to version 4, which had no outbox.
    var db = HandsDatabase(NativeDatabase(file));
    await pairTablet(db);
    final ended = playedSession('P-001');
    await db.saveSession(ended);
    ended.stop();
    await db.saveSession(ended);
    await db.saveSession(playedSession('P-001'));
    await db.customStatement('DROP TABLE outbox');
    await db.customStatement('PRAGMA user_version = 4');
    await db.close();

    db = HandsDatabase(NativeDatabase(file));
    addTearDown(db.close);

    expect(await db.queuedRunIds(), [ended.exerciseRun.id]);
  });

  test('saves the Session, its Exercise Run and its Trials', () async {
    final db = openTestDatabase();
    final session = playedSession(await pairTablet(db));

    await db.saveSession(session);
    session.stop();
    await db.saveSession(session);

    final saved = await db.select(db.sessions).getSingle();
    expect(saved.id, session.id);
    expect(saved.endedAt, session.endedAt);

    final run = await db.select(db.exerciseRuns).getSingle();
    expect(run.sessionId, session.id);
    expect(run.exercise, 'Balloon Touch');
    expect(run.balloonCount, 3);
    expect((run.areaWidth, run.areaHeight), (1000.0, 800.0));
    expect(run.startedAt, session.startedAt);
    expect(run.endedAt, session.endedAt);
    expect(run.outcome, RunOutcome.stopped);

    final trials = await (db.select(
      db.trials,
    )..orderBy([(t) => OrderingTerm(expression: t.number)])).get();
    expect(trials, hasLength(2));
    final popped = session.exerciseRun.trials.first;
    expect(trials[0].exerciseRunId, run.id);
    expect(trials[0].number, 1);
    expect(
      (trials[0].centerX, trials[0].centerY),
      (popped.center.dx, popped.center.dy),
    );
    expect((trials[0].bodyWidth, trials[0].bodyHeight), (120.0, 150.0));
    expect(trials[0].presentedAt, popped.presentedAt);
    expect(trials[0].completedAt, popped.completedAt);
    expect(trials[0].status, TrialStatus.completed);
    expect(trials[1].status, TrialStatus.unfinished);
    expect(trials[1].completedAt, isNull);
  });

  test('saves the Difficulty Level and each Trial\'s Zone', () async {
    final db = openTestDatabase();
    final session = Session(
      patientId: await pairTablet(db),
      balloonCount: 3,
      difficultyLevel: 3,
    )..presentNextTrial(const Size(1000, 800));

    await db.saveSession(session);

    expect((await db.select(db.exerciseRuns).getSingle()).difficultyLevel, 3);
    expect(
      (await db.select(db.trials).getSingle()).zone,
      session.exerciseRun.trials.single.zone,
    );
  });

  test('a run still open at launch is stopped at its last activity', () async {
    final db = openTestDatabase();
    final session = playedSession(await pairTablet(db));
    await db.saveSession(session);
    final lastActivity = session.exerciseRun.trials.last.presentedAt;

    await db.launch();

    final run = await db.select(db.exerciseRuns).getSingle();
    expect(run.outcome, RunOutcome.stopped);
    expect(run.endedAt, lastActivity);
    expect((await db.select(db.sessions).getSingle()).endedAt, lastActivity);
    // The balloon still showing ends unfinished, as Session.stop leaves it.
    final statuses = (await db.select(db.trials).get()).map((t) => t.status);
    expect(
      statuses,
      unorderedEquals([TrialStatus.completed, TrialStatus.unfinished]),
    );
  });

  test('runs lists ended runs newest first', () async {
    final db = openTestDatabase();
    final patient = await pairTablet(db);
    final older = playedSession(patient)..stop();
    final open = playedSession(patient);
    final newer = Session(patientId: patient, balloonCount: 1)
      ..presentNextTrial(const Size(1000, 800));
    newer.completeTrial(newer.exerciseRun.activeTrial!);
    for (final s in [older, open, newer]) {
      await db.saveSession(s);
    }

    final records = await db.runs();

    expect(records.map((r) => r.run.id), [
      newer.exerciseRun.id,
      older.exerciseRun.id,
    ]);
    final o = records[1];
    expect(o.run.outcome, RunOutcome.stopped);
    expect(o.trials.map((t) => t.number), [1, 2]);
    expect(o.actions, isEmpty);
    expect(o.pauses, isEmpty);
  });

  test('runs carry their Actions and pauses', () async {
    final db = openTestDatabase();
    final session = Session(patientId: await pairTablet(db), balloonCount: 1)
      ..presentNextTrial(const Size(1000, 800));
    const input = (
      timeStamp: Duration.zero,
      position: Offset.zero,
      pressure: 1.0,
      kind: TouchKind.finger,
    );
    session
      ..touchDown(1, input, onBody: false)
      ..touchUp(1, input, onBody: false)
      ..pause()
      ..resume()
      ..touchDown(1, input, onBody: true)
      ..touchUp(1, input, onBody: true);
    await db.saveSession(session);

    final record = (await db.runs()).single;

    expect(record.actions.map((a) => a.outcome), [
      ActionOutcome.miss,
      ActionOutcome.pop,
    ]);
    expect(record.pauses.single.resumedAt, isNotNull);
  });

  test('Actions from a failed save are kept for the next one', () async {
    final db = HandsDatabase(NativeDatabase.memory());
    final session = Session(patientId: await pairTablet(db), balloonCount: 1)
      ..presentNextTrial(const Size(1000, 800));
    const input = (
      timeStamp: Duration.zero,
      position: Offset.zero,
      pressure: 1.0,
      kind: TouchKind.finger,
    );
    session
      ..touchDown(1, input, onBody: false)
      ..touchUp(1, input, onBody: false);
    await db.close();

    await expectLater(db.saveSession(session), throwsA(anything));

    expect(session.unsavedActions, hasLength(1));
  });

  test('an unrecognised version 1 database is not deleted', () async {
    final raw = sqlite.sqlite3.openInMemory();
    raw.execute('CREATE TABLE exercise_runs (id TEXT NOT NULL PRIMARY KEY)');
    raw.execute("INSERT INTO exercise_runs VALUES ('keep-me')");
    raw.execute('PRAGMA user_version = 1');
    final db = HandsDatabase(
      NativeDatabase.opened(raw, closeUnderlyingOnClose: false),
    );
    addTearDown(raw.close);
    addTearDown(db.close);

    await expectLater(db.launch(), throwsStateError);
    expect(raw.select('SELECT id FROM exercise_runs').single['id'], 'keep-me');
    expect(raw.select('PRAGMA user_version').single.values.single, 1);
  });

  test('clearAll deletes every row, including the Patient', () async {
    final db = openTestDatabase();
    final session = playedSession(await pairTablet(db))..stop();
    await db.saveSession(session);

    await db.clearAll();

    expect(await db.runs(), isEmpty);
    expect(await db.select(db.patients).get(), isEmpty);
    expect(await db.select(db.trials).get(), isEmpty);
    expect(await db.cachedPatientState(), isNull);
  });
}
