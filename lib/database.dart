import 'dart:ui' show Offset;

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'balloon_touch/session.dart';
import 'models.dart';
import 'plan_rules.dart';

part 'database.g.dart';

/// How an Exercise Run ended.
enum RunOutcome { completed, stopped }

@DataClassName('PatientRow')
class Patients extends Table {
  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime()();

  /// The local day (yyyy-MM-dd) the Home "+1" last played, so it plays once
  /// per day even across restarts.
  TextColumn get plusOnePlayedOn => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SessionRow')
class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get patientId => text().references(Patients, #id)();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ExerciseRunRow')
class ExerciseRuns extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(Sessions, #id)();
  TextColumn get exercise => text()();
  IntColumn get difficultyLevel => integer()();
  IntColumn get balloonCount => integer()();

  /// The play area in logical pixels; Trial positions are relative to its
  /// top-left.
  RealColumn get areaWidth => real()();
  RealColumn get areaHeight => real()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();

  /// Null while the run is running or paused.
  TextColumn get outcome => textEnum<RunOutcome>().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TrialRow')
class Trials extends Table {
  TextColumn get id => text()();
  TextColumn get exerciseRunId => text().references(ExerciseRuns, #id)();
  IntColumn get number => integer()();
  RealColumn get centerX => real()();
  RealColumn get centerY => real()();
  RealColumn get bodyWidth => real()();
  RealColumn get bodyHeight => real()();
  IntColumn get zone => integer()();
  DateTimeColumn get presentedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get status => textEnum<TrialStatus>()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PauseRow')
class Pauses extends Table {
  TextColumn get exerciseRunId => text().references(ExerciseRuns, #id)();
  IntColumn get number => integer()();
  DateTimeColumn get pausedAt => dateTime()();
  DateTimeColumn get resumedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {exerciseRunId, number};
}

@DataClassName('ActionRow')
class Actions extends Table {
  TextColumn get id => text()();
  TextColumn get trialId => text().references(Trials, #id)();
  DateTimeColumn get touchdownAt => dateTime()();
  DateTimeColumn get liftOffAt => dateTime()();
  TextColumn get outcome => textEnum<ActionOutcome>()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Positions are raw logical pixels from the play area's top-left.
@DataClassName('TouchSampleRow')
class TouchSamples extends Table {
  TextColumn get actionId => text().references(Actions, #id)();
  IntColumn get sequence => integer()();
  DateTimeColumn get time => dateTime()();
  RealColumn get x => real()();
  RealColumn get y => real()();
  RealColumn get pressure => real()();
  TextColumn get kind => textEnum<TouchKind>()();

  @override
  Set<Column> get primaryKey => {actionId, sequence};
}

// What the OT sets, cached for the paired Patient so the tablet works
// offline (ADR 0003). It holds one Patient at a time.

@DataClassName('PatientProfileRow')
class PatientProfiles extends Table {
  TextColumn get patientId => text().references(Patients, #id)();
  TextColumn get fullName => text()();
  DateTimeColumn get birthday => dateTime()();
  DateTimeColumn get startDate => dateTime()();
  BlobColumn get photo => blob().nullable()();
  DateTimeColumn get photoChangedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {patientId};
}

@DataClassName('PlanVersionRow')
class PlanVersions extends Table {
  TextColumn get patientId => text()();

  /// 1 for the oldest version.
  IntColumn get number => integer()();
  DateTimeColumn get effectiveFrom => dateTime()();

  /// Bit `1 << d` is set for each weekday d, `DateTime.monday` to
  /// `DateTime.sunday`.
  IntColumn get weekdays => integer()();

  @override
  Set<Column> get primaryKey => {patientId, number};
}

@DataClassName('PlanItemRow')
class PlanItems extends Table {
  TextColumn get patientId => text()();
  IntColumn get planVersion => integer()();
  IntColumn get position => integer()();
  TextColumn get exercise => text()();
  IntColumn get difficultyLevel => integer()();
  IntColumn get trials => integer()();
  IntColumn get runs => integer()();

  @override
  Set<Column> get primaryKey => {patientId, planVersion, position};
}

@DataClassName('OtNoteRow')
class OtNotes extends Table {
  TextColumn get patientId => text()();
  TextColumn get content => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {patientId};
}

/// The next appointment; no row means none.
@DataClassName('AppointmentRow')
class Appointments extends Table {
  TextColumn get patientId => text()();
  DateTimeColumn get startsAt => dateTime()();

  @override
  Set<Column> get primaryKey => {patientId};
}

/// The Patient's OT, with their Clinic.
@DataClassName('OtRow')
class Ots extends Table {
  TextColumn get patientId => text()();
  TextColumn get fullName => text()();
  TextColumn get credentials => text()();
  TextColumn get phone => text()();
  TextColumn get email => text()();
  BlobColumn get photo => blob().nullable()();
  TextColumn get clinic => text()();

  @override
  Set<Column> get primaryKey => {patientId};
}

/// The upload outbox (ADR 0003): ended Exercise Runs not yet stored in the
/// cloud. A run leaves it only once its upload succeeds.
@DataClassName('OutboxRow')
class Outbox extends Table {
  TextColumn get runId => text().references(ExerciseRuns, #id)();

  @override
  Set<Column> get primaryKey => {runId};
}

/// An ended Exercise Run with its Trials (by number), Actions and pauses.
typedef RunRecord = ({
  ExerciseRunRow run,
  List<TrialRow> trials,
  List<ActionRow> actions,
  List<PauseRow> pauses,
});

/// Current plan-day streak; a missing plan is distinct from zero days.
typedef PatientPlanStreak = ({bool hasPlan, int? days});

/// The on-device database (ADR 0002).
@DriftDatabase(
  tables: [
    Patients,
    Sessions,
    ExerciseRuns,
    Trials,
    Pauses,
    Actions,
    TouchSamples,
    PatientProfiles,
    PlanVersions,
    PlanItems,
    OtNotes,
    Appointments,
    Ots,
    Outbox,
  ],
)
class HandsDatabase extends _$HandsDatabase {
  HandsDatabase(super.e);

  /// The app's database file, in the app's sandbox.
  HandsDatabase.onDevice() : super(driftDatabase(name: 'hands'));

  /// Current streak for the cached patient only. Runs are joined to their
  /// Sessions so a previous patient's local runs cannot affect this result.
  Future<PatientPlanStreak?> currentPlanStreak(
    String patientId, {
    DateTime? today,
  }) async {
    final state = await cachedPatientState();
    if (state == null || state.profile.patientId != patientId) return null;
    final runs = await runsForPatient(patientId);
    final now = today ?? DateTime.now();
    final progress = planProgress(state.planHistory, runs, now);
    if (progress.day == PlanDay.noPlan) return (hasPlan: false, days: null);
    return (hasPlan: true, days: streak(state.planHistory, runs, now).days);
  }

  /// Only runs belonging to this patient can contribute to their progress.
  Future<List<ExerciseRunRow>> runsForPatient(String patientId) async {
    final query = select(exerciseRuns).join([
      innerJoin(sessions, sessions.id.equalsExp(exerciseRuns.sessionId)),
    ])..where(sessions.patientId.equals(patientId));
    return [for (final row in await query.get()) row.readTable(exerciseRuns)];
  }

  @override
  // Earlier releases used version 5 for two different schemas.
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Do not destroy older records without a validated migration.
        throw StateError('Database version $from needs a safe migration.');
      }
      if (from > to) {
        throw StateError('Cannot open a newer database version $from.');
      }
      // A levels prototype also used versions 3 and 4, without the pairing
      // tables. Preserve its tables and data; add only what is missing.
      await transaction(() async {
        for (final table in _otSetTables) {
          final existing = await customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
            variables: [Variable.withString(table.actualTableName)],
          ).getSingleOrNull();
          if (existing == null) await m.createTable(table);
        }
        final columns = await customSelect('PRAGMA table_info(patients)').get();
        if (!columns.any(
          (column) => column.read<String>('name') == 'plus_one_played_on',
        )) {
          await m.addColumn(patients, patients.plusOnePlayedOn);
        }
        final existingOutbox = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
          variables: [Variable.withString(outbox.actualTableName)],
        ).getSingleOrNull();
        if (existingOutbox == null) {
          await m.createTable(outbox);
          // Older databases had only locally recorded runs. Queue their ended
          // runs once; a database with an outbox can also hold cloud history.
          await customStatement(
            'INSERT INTO outbox (run_id) '
            'SELECT id FROM exercise_runs WHERE outcome IS NOT NULL',
          );
        }
      });
    },
  );

  List<TableInfo> get _otSetTables => [
    patientProfiles,
    planVersions,
    planItems,
    otNotes,
    appointments,
    ots,
  ];

  /// Runs at startup: stops any run the app closed on, and returns the
  /// paired Patient's ID, or null before Pairing.
  Future<String?> launch() => transaction(() async {
    await _stopOpenRuns();
    return (await select(patientProfiles).getSingleOrNull())?.patientId;
  });

  /// Replaces the cache of what the OT sets with [state], for the Patient
  /// this tablet is paired to, except a photo changed here after the
  /// cloud's: the latest change wins (ADR 0003). With [onlyIfHeld] it
  /// writes nothing once the Patient is gone, as after Un-pair.
  Future<void> cachePatientState(
    PatientState state, {
    bool onlyIfHeld = false,
  }) => transaction(() async {
    final p = state.profile;
    final id = p.patientId;
    final held = await (select(
      patientProfiles,
    )..where((r) => r.patientId.equals(id))).getSingleOrNull();
    if (onlyIfHeld && held == null) return;
    final heldAt = held?.photoChangedAt;
    final keepHeld =
        heldAt != null &&
        (p.photoChangedAt == null || heldAt.isAfter(p.photoChangedAt!));
    for (final table in _otSetTables) {
      await delete(table).go();
    }
    await into(patients).insert(
      PatientRow(id: id, createdAt: DateTime.now()),
      mode: InsertMode.insertOrIgnore,
    );
    await batch((b) {
      b.insert(
        patientProfiles,
        PatientProfileRow(
          patientId: id,
          fullName: p.fullName,
          birthday: p.birthday,
          startDate: p.startDate,
          photo: keepHeld ? held!.photo : p.photo,
          photoChangedAt: keepHeld ? heldAt : p.photoChangedAt,
        ),
      );
      for (final (i, v) in state.planHistory.indexed) {
        b.insert(
          planVersions,
          PlanVersionRow(
            patientId: id,
            number: i + 1,
            effectiveFrom: v.effectiveFrom,
            weekdays: v.plan.weekdays.fold(0, (bits, d) => bits | 1 << d),
          ),
        );
        b.insertAll(planItems, [
          for (final (position, item) in v.plan.items.indexed)
            PlanItemRow(
              patientId: id,
              planVersion: i + 1,
              position: position,
              exercise: item.exercise,
              difficultyLevel: item.difficultyLevel,
              trials: item.trials,
              runs: item.runs,
            ),
        ]);
      }
      if (state.otNote case final note?) {
        b.insert(
          otNotes,
          OtNoteRow(
            patientId: id,
            content: note.text,
            updatedAt: note.updatedAt,
          ),
        );
      }
      if (state.nextAppointment case final startsAt?) {
        b.insert(
          appointments,
          AppointmentRow(patientId: id, startsAt: startsAt),
        );
      }
      final ot = state.ot;
      b.insert(
        ots,
        OtRow(
          patientId: id,
          fullName: ot.fullName,
          credentials: ot.credentials,
          phone: ot.phone,
          email: ot.email,
          photo: ot.photo,
          clinic: ot.clinic,
        ),
      );
    });
  });

  /// Stores the Patient's recorded history as downloaded on Pairing; runs
  /// already here are left as they are, as ended runs never change.
  ///
  /// These runs are already in the cloud: the upload outbox must never
  /// queue them, only runs this tablet recorded.
  Future<void> cacheRuns(List<RecordedRun> runs) => batch((b) {
    for (final r in runs) {
      b.insertAll(sessions, [r.session], mode: InsertMode.insertOrIgnore);
      b.insertAll(exerciseRuns, [r.run], mode: InsertMode.insertOrIgnore);
      b.insertAll(trials, r.trials, mode: InsertMode.insertOrIgnore);
      b.insertAll(pauses, r.pauses, mode: InsertMode.insertOrIgnore);
      b.insertAll(actions, r.actions, mode: InsertMode.insertOrIgnore);
      b.insertAll(
        touchSamples,
        r.touchSamples,
        mode: InsertMode.insertOrIgnore,
      );
    }
  });

  /// What the OT set for the paired Patient, as last cached, or null before
  /// Pairing. In one transaction, so a refresh can't land mid-read.
  Future<PatientState?> cachedPatientState() => transaction(() async {
    final p = await select(patientProfiles).getSingleOrNull();
    if (p == null) return null;
    final versions = await (select(
      planVersions,
    )..orderBy([(v) => OrderingTerm(expression: v.number)])).get();
    final items = await (select(
      planItems,
    )..orderBy([(i) => OrderingTerm(expression: i.position)])).get();
    final note = await select(otNotes).getSingleOrNull();
    final ot = await select(ots).getSingle();
    return (
      profile: PatientProfile(
        patientId: p.patientId,
        fullName: p.fullName,
        birthday: p.birthday,
        startDate: p.startDate,
        photo: p.photo,
        photoChangedAt: p.photoChangedAt,
      ),
      // The tablet only downloads a PatientState while paired.
      paired: true,
      planHistory: [
        for (final v in versions)
          (
            effectiveFrom: v.effectiveFrom,
            plan: Plan(
              weekdays: {
                for (var d = DateTime.monday; d <= DateTime.sunday; d++)
                  if (v.weekdays & (1 << d) != 0) d,
              },
              items: [
                for (final i in items)
                  if (i.planVersion == v.number)
                    (
                      exercise: i.exercise,
                      difficultyLevel: i.difficultyLevel,
                      trials: i.trials,
                      runs: i.runs,
                    ),
              ],
            ),
          ),
      ],
      otNote: note == null
          ? null
          : (text: note.content, updatedAt: note.updatedAt),
      nextAppointment: (await select(appointments).getSingleOrNull())?.startsAt,
      ot: OtDetails(
        fullName: ot.fullName,
        credentials: ot.credentials,
        phone: ot.phone,
        email: ot.email,
        photo: ot.photo,
        clinic: ot.clinic,
      ),
    );
  });

  /// Ends each open run at its last recorded activity.
  Future<void> _stopOpenRuns() async {
    final open = await (select(
      exerciseRuns,
    )..where((r) => r.outcome.isNull())).get();
    for (final run in open) {
      // Compared in Dart: SQL max() over these dates drops microseconds.
      final runTrials = await (select(
        trials,
      )..where((t) => t.exerciseRunId.equals(run.id))).get();
      final runActions = await (select(
        actions,
      )..where((a) => a.trialId.isIn(runTrials.map((t) => t.id)))).get();
      final runPauses = await (select(
        pauses,
      )..where((p) => p.exerciseRunId.equals(run.id))).get();
      final endedAt = [
        run.startedAt,
        for (final t in runTrials) ...[t.presentedAt, ?t.completedAt],
        for (final a in runActions) a.liftOffAt,
        for (final p in runPauses) ...[p.pausedAt, ?p.resumedAt],
      ].reduce((a, b) => a.isAfter(b) ? a : b);
      await (update(exerciseRuns)..where((r) => r.id.equals(run.id))).write(
        ExerciseRunsCompanion(
          endedAt: Value(endedAt),
          outcome: const Value(RunOutcome.stopped),
        ),
      );
      // As Session.stop leaves it.
      await (update(trials)..where(
            (t) =>
                t.exerciseRunId.equals(run.id) &
                t.status.equalsValue(TrialStatus.active),
          ))
          .write(const TrialsCompanion(status: Value(TrialStatus.unfinished)));
      await (update(sessions)..where((s) => s.id.equals(run.sessionId))).write(
        SessionsCompanion(endedAt: Value(endedAt)),
      );
      await _queueUpload(run.id);
    }
  }

  /// Saves a snapshot of [session], its Exercise Run, Trials and pauses,
  /// replacing any earlier snapshot, and the Actions finished since the last
  /// save with their Touch Samples.
  Future<void> saveSession(Session session) async {
    // Taken now, as later calls may run before this transaction does, and
    // put back if it fails so the next save retries them.
    final newActions = [...session.unsavedActions];
    session.unsavedActions.clear();
    try {
      await _save(session, newActions);
    } catch (_) {
      session.unsavedActions.insertAll(0, newActions);
      rethrow;
    }
  }

  Future<void> _save(
    Session session,
    List<Action> newActions,
  ) => transaction(() async {
    final run = session.exerciseRun;
    // Recreates the Patient if "Clear all data" removed it during this launch.
    await into(patients).insert(
      PatientRow(id: session.patientId, createdAt: DateTime.now()),
      mode: InsertMode.insertOrIgnore,
    );
    await into(sessions).insertOnConflictUpdate(
      SessionRow(
        id: session.id,
        patientId: session.patientId,
        startedAt: session.startedAt,
        endedAt: session.endedAt,
      ),
    );
    final outcome = switch (session.status) {
      SessionStatus.completed => RunOutcome.completed,
      SessionStatus.stopped => RunOutcome.stopped,
      _ => null,
    };
    await into(exerciseRuns).insertOnConflictUpdate(
      ExerciseRunRow(
        id: run.id,
        sessionId: session.id,
        exercise: 'Balloon Touch',
        difficultyLevel: run.difficultyLevel,
        balloonCount: run.balloonCount,
        areaWidth: run.area.width,
        areaHeight: run.area.height,
        startedAt: session.startedAt,
        endedAt: session.endedAt,
        outcome: outcome,
      ),
    );
    // In the same transaction, so an ended run is always queued.
    if (outcome != null) await _queueUpload(run.id);
    await batch((b) {
      b.insertAllOnConflictUpdate(trials, [
        for (final t in run.trials)
          TrialRow(
            id: t.id,
            exerciseRunId: run.id,
            number: t.number,
            centerX: t.center.dx,
            centerY: t.center.dy,
            bodyWidth: t.bodyWidth,
            bodyHeight: t.bodyHeight,
            zone: t.zone,
            presentedAt: t.presentedAt,
            completedAt: t.completedAt,
            status: t.status,
          ),
      ]);
      b.insertAllOnConflictUpdate(pauses, [
        for (final (i, p) in run.pauses.indexed)
          PauseRow(
            exerciseRunId: run.id,
            number: i + 1,
            pausedAt: p.pausedAt,
            resumedAt: p.resumedAt,
          ),
      ]);
      b.insertAllOnConflictUpdate(actions, [
        for (final a in newActions)
          ActionRow(
            id: a.id,
            trialId: a.trial.id,
            touchdownAt: a.touchdownAt,
            liftOffAt: a.liftOffAt,
            outcome: a.outcome,
          ),
      ]);
      b.insertAllOnConflictUpdate(touchSamples, [
        for (final a in newActions)
          for (final s in a.samples)
            TouchSampleRow(
              actionId: a.id,
              sequence: s.sequence,
              time: s.time,
              x: s.position.dx,
              y: s.position.dy,
              pressure: s.pressure,
              kind: s.kind,
            ),
      ]);
    });
  });

  Future<void> _queueUpload(String runId) => into(outbox).insert(
    OutboxCompanion.insert(runId: runId),
    mode: InsertMode.insertOrIgnore,
  );

  /// How many ended runs haven't reached the cloud yet.
  Future<int> unsentRuns() async => (await queuedRunIds()).length;

  /// The IDs of the runs waiting in the outbox, oldest first.
  Future<List<String>> queuedRunIds() async {
    final queued =
        await (select(exerciseRuns)..where(
              (r) => r.id.isInQuery(
                selectOnly(outbox)..addColumns([outbox.runId]),
              ),
            ))
            .get();
    // Sorted in Dart, as in runs.
    queued.sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return [for (final r in queued) r.id];
  }

  /// Everything recorded in the run, Touch Samples included, for upload;
  /// null if it's gone, as after "Clear all data".
  Future<RecordedRun?> recordedRun(String runId) => transaction(() async {
    final run = await (select(
      exerciseRuns,
    )..where((r) => r.id.equals(runId))).getSingleOrNull();
    if (run == null) return null;
    final runTrials =
        await (select(trials)
              ..where((t) => t.exerciseRunId.equals(runId))
              ..orderBy([(t) => OrderingTerm(expression: t.number)]))
            .get();
    final runActions = await (select(
      actions,
    )..where((a) => a.trialId.isIn(runTrials.map((t) => t.id)))).get();
    return (
      session: await (select(
        sessions,
      )..where((s) => s.id.equals(run.sessionId))).getSingle(),
      run: run,
      trials: runTrials,
      pauses:
          await (select(pauses)
                ..where((p) => p.exerciseRunId.equals(runId))
                ..orderBy([(p) => OrderingTerm(expression: p.number)]))
              .get(),
      actions: runActions,
      touchSamples:
          await (select(touchSamples)
                ..where((s) => s.actionId.isIn(runActions.map((a) => a.id)))
                ..orderBy([
                  (s) => OrderingTerm(expression: s.actionId),
                  (s) => OrderingTerm(expression: s.sequence),
                ]))
              .get(),
    );
  });

  /// Takes an uploaded run off the outbox.
  Future<void> dequeueRun(String runId) =>
      (delete(outbox)..where((o) => o.runId.equals(runId))).go();

  /// The Difficulty Level of the newest Exercise Run, if any.
  Future<int?> lastDifficultyLevel() async {
    final runs = await select(exerciseRuns).get();
    // Compared in Dart, as in runs.
    return runs.isEmpty
        ? null
        : runs
              .reduce((a, b) => a.startedAt.isAfter(b.startedAt) ? a : b)
              .difficultyLevel;
  }

  /// Ended Exercise Runs with their Trials, Actions and pauses, newest
  /// first. Touch Samples are left in the database.
  /// Patient recorded on the selected run's Session.
  Future<String?> patientForRun(String sessionId) async => (await (select(
    sessions,
  )..where((s) => s.id.equals(sessionId))).getSingleOrNull())?.patientId;

  Future<List<RunRecord>> runs() async {
    // shortcut: loads every Trial, Action and pause on the device; query
    // per run once histories run to thousands of Exercise Runs.
    final ended = await (select(
      exerciseRuns,
    )..where((r) => r.outcome.isNotNull())).get();
    final trialsOf = <String, List<TrialRow>>{};
    final runOfTrial = <String, String>{};
    for (final t in await (select(
      trials,
    )..orderBy([(t) => OrderingTerm(expression: t.number)])).get()) {
      (trialsOf[t.exerciseRunId] ??= []).add(t);
      runOfTrial[t.id] = t.exerciseRunId;
    }
    final actionsOf = <String, List<ActionRow>>{};
    for (final a in await select(actions).get()) {
      (actionsOf[runOfTrial[a.trialId]!] ??= []).add(a);
    }
    final pausesOf = <String, List<PauseRow>>{};
    for (final p in await select(pauses).get()) {
      (pausesOf[p.exerciseRunId] ??= []).add(p);
    }
    return [
        for (final run in ended)
          (
            run: run,
            trials: trialsOf[run.id] ?? [],
            actions: actionsOf[run.id] ?? [],
            pauses: pausesOf[run.id] ?? [],
          ),
      ]
      // Sorted in Dart, which compares instants; the stored text follows the
      // wall clock, so a daylight-saving change could misorder it in SQL.
      ..sort((a, b) => b.run.startedAt.compareTo(a.run.startedAt));
  }

  /// Where each Miss in the run lifted off: its last Touch Sample, in
  /// logical pixels from the play area's top-left, with its Trial's number.
  Future<List<({int trial, Offset at})>> missLiftOffs(String runId) async {
    final rows = await customSelect(
      'SELECT t.number, s.x, s.y FROM touch_samples s '
      'JOIN actions a ON a.id = s.action_id '
      'JOIN trials t ON t.id = a.trial_id '
      "WHERE t.exercise_run_id = ? AND a.outcome = 'miss' AND s.sequence = "
      '(SELECT MAX(sequence) FROM touch_samples WHERE action_id = a.id)',
      variables: [Variable(runId)],
      readsFrom: {touchSamples, actions, trials},
    ).get();
    return [
      for (final r in rows)
        (
          trial: r.read<int>('number'),
          at: Offset(r.read<double>('x'), r.read<double>('y')),
        ),
    ];
  }

  /// True the first time it's called on the local day of [day] for
  /// [patientId], and records that; false after, so the "+1" plays once a day.
  Future<bool> claimPlusOne(String patientId, DateTime day) async {
    final d = day.toLocal();
    final today =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    // One UPDATE, so overlapping loads can't both win.
    final changed =
        await (update(patients)..where(
              (p) =>
                  p.id.equals(patientId) & p.plusOnePlayedOn.isNotValue(today) |
                  p.id.equals(patientId) & p.plusOnePlayedOn.isNull(),
            ))
            .write(PatientsCompanion(plusOnePlayedOn: Value(today)));
    return changed == 1;
  }

  /// Deletes every row, including the Patient: the debug "Clear all data"
  /// and Un-pair, once every run is uploaded.
  Future<void> clearAll() => transaction(() async {
    for (final table in allTables.toList().reversed) {
      await delete(table).go();
    }
  });
}
