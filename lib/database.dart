import 'dart:ui' show Offset;

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'balloon_touch/session.dart';
import 'tracing/session.dart'
    show TraceContact, TraceTermination, tracingExercise;

part 'database.g.dart';

/// How an Exercise Run ended.
enum RunOutcome { completed, stopped }

@DataClassName('PatientRow')
class Patients extends Table {
  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime()();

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
  IntColumn get balloonCount => integer().nullable()();
  IntColumn get requestedPaths => integer().nullable()();
  IntColumn get attemptedPaths => integer().nullable()();
  IntColumn get completedPaths => integer().nullable()();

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
  RealColumn get centerX => real().nullable()();
  RealColumn get centerY => real().nullable()();
  RealColumn get bodyWidth => real().nullable()();
  RealColumn get bodyHeight => real().nullable()();
  IntColumn get zone => integer().nullable()();
  // The actual geometry and thresholds used, in play-area logical pixels.
  TextColumn get traceGeometry => text().nullable()();
  DateTimeColumn get firstTracingAt => dateTime().nullable()();
  RealColumn get traceCoverage => real().nullable()();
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
  TextColumn get outcome => textEnum<ActionOutcome>().nullable()();
  TextColumn get traceContact => textEnum<TraceContact>().nullable()();
  TextColumn get traceTermination => textEnum<TraceTermination>().nullable()();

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
  RealColumn get pressure => real().nullable()();
  TextColumn get kind => textEnum<TouchKind>()();

  @override
  Set<Column> get primaryKey => {actionId, sequence};
}

/// An ended Exercise Run with its Trials (by number), Actions and pauses.
typedef RunRecord = ({
  ExerciseRunRow run,
  List<TrialRow> trials,
  List<ActionRow> actions,
  List<PauseRow> pauses,
});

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
  ],
)
class HandsDatabase extends _$HandsDatabase {
  HandsDatabase(super.e);

  /// The app's database file, in the app's sandbox.
  HandsDatabase.onDevice() : super(driftDatabase(name: 'hands'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      final foreignKeys = (await customSelect(
        'PRAGMA foreign_keys',
      ).getSingle()).read<bool>('foreign_keys');
      if (foreignKeys) await customStatement('PRAGMA foreign_keys = OFF');
      try {
        await transaction(() async {
          await m.alterTable(
            TableMigration(
              exerciseRuns,
              newColumns: [
                exerciseRuns.requestedPaths,
                exerciseRuns.attemptedPaths,
                exerciseRuns.completedPaths,
                if (from == 1) exerciseRuns.difficultyLevel,
              ],
              columnTransformer: {
                // Version 1 did not record the selected Difficulty Level.
                if (from == 1) exerciseRuns.difficultyLevel: const Constant(1),
              },
            ),
          );
          await m.alterTable(
            TableMigration(
              trials,
              newColumns: [
                trials.traceGeometry,
                trials.firstTracingAt,
                trials.traceCoverage,
                if (from == 1) trials.zone,
              ],
            ),
          );
          if (from == 1) {
            await m.createTable(pauses);
            await m.createTable(actions);
            await m.createTable(touchSamples);
          } else {
            await m.alterTable(
              TableMigration(
                actions,
                newColumns: [actions.traceContact, actions.traceTermination],
              ),
            );
            await m.alterTable(TableMigration(touchSamples));
          }
        });
      } finally {
        if (foreignKeys) await customStatement('PRAGMA foreign_keys = ON');
      }
    },
  );

  /// Runs at startup: stops any run the app closed on, and returns the
  /// temporary Patient's ID, saving one on first launch.
  Future<String> launch() => transaction(() async {
    await _stopOpenRuns();
    final patient = await select(patients).getSingleOrNull();
    if (patient != null) return patient.id;
    final id = randomId();
    await into(patients).insert(PatientRow(id: id, createdAt: DateTime.now()));
    return id;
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
      if (run.exercise == tracingExercise) {
        await (update(actions)..where(
              (a) =>
                  a.trialId.isIn(runTrials.map((t) => t.id)) &
                  a.traceTermination.equalsValue(TraceTermination.recording),
            ))
            .write(
              const ActionsCompanion(
                traceTermination: Value(TraceTermination.interrupted),
              ),
            );
      }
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
        outcome: switch (session.status) {
          SessionStatus.completed => RunOutcome.completed,
          SessionStatus.stopped => RunOutcome.stopped,
          _ => null,
        },
      ),
    );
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

  /// The Difficulty Level of the newest Exercise Run, if any.
  Future<int?> lastDifficultyLevel() => _lastDifficulty('Balloon Touch');
  Future<int?> lastTracingDifficulty() => _lastDifficulty(tracingExercise);

  Future<int?> _lastDifficulty(String exercise) async {
    final runs = await (select(
      exerciseRuns,
    )..where((r) => r.exercise.equals(exercise))).get();
    // Compared in Dart, as in runs.
    return runs.isEmpty
        ? null
        : runs
              .reduce((a, b) => a.startedAt.isAfter(b.startedAt) ? a : b)
              .difficultyLevel;
  }

  /// Ended Exercise Runs with their Trials, Actions and pauses, newest
  /// first. Touch Samples are left in the database.
  Future<List<RunRecord>> runs() => _runsFor('Balloon Touch');

  Future<List<RunRecord>> tracingRuns() => _runsFor(tracingExercise);

  Future<RunRecord?> tracingRun(String id) async =>
      (await _runsFor(tracingExercise, id: id)).singleOrNull;

  Future<List<RunRecord>> _runsFor(String exercise, {String? id}) async {
    final ended =
        await (select(exerciseRuns)..where(
              (r) =>
                  r.exercise.equals(exercise) &
                  r.outcome.isNotNull() &
                  (id == null ? const Constant(true) : r.id.equals(id)),
            ))
            .get();
    if (ended.isEmpty) return [];
    final ids = ended.map((r) => r.id);
    final trialsOf = <String, List<TrialRow>>{};
    final runOfTrial = <String, String>{};
    for (final t
        in await (select(trials)
              ..where((t) => t.exerciseRunId.isIn(ids))
              ..orderBy([(t) => OrderingTerm(expression: t.number)]))
            .get()) {
      (trialsOf[t.exerciseRunId] ??= []).add(t);
      runOfTrial[t.id] = t.exerciseRunId;
    }
    final actionsOf = <String, List<ActionRow>>{};
    for (final a in await (select(
      actions,
    )..where((a) => a.trialId.isIn(runOfTrial.keys))).get()) {
      (actionsOf[runOfTrial[a.trialId]!] ??= []).add(a);
    }
    final pausesOf = <String, List<PauseRow>>{};
    for (final p
        in await (select(pauses)
              ..where((p) => p.exerciseRunId.isIn(ids))
              ..orderBy([(p) => OrderingTerm(expression: p.number)]))
            .get()) {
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

  /// Touch Samples by Action ID and ascending sequence within each Action.
  Future<List<TouchSampleRow>> orderedTouchSamples(String runId) {
    final trialIds = selectOnly(trials)
      ..addColumns([trials.id])
      ..where(trials.exerciseRunId.equals(runId));
    final actionIds = selectOnly(actions)
      ..addColumns([actions.id])
      ..where(actions.trialId.isInQuery(trialIds));
    return (select(touchSamples)
          ..where((s) => s.actionId.isInQuery(actionIds))
          ..orderBy([
            (s) => OrderingTerm(expression: s.actionId),
            (s) => OrderingTerm(expression: s.sequence),
          ]))
        .get();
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

  /// Deletes every row, including the Patient. Debug builds only.
  Future<void> clearAll() => transaction(() async {
    for (final table in allTables.toList().reversed) {
      await delete(table).go();
    }
  });
}
