import 'dart:convert';
import 'dart:ui';

import 'package:drift/drift.dart';

import '../balloon_touch/session.dart' show SessionStatus, TrialStatus;
import '../database.dart';
import 'path_geometry.dart';
import 'session.dart';

/// Saves only the sample suffixes since the most recent successful checkpoint.
/// The screen serializes calls, and the transaction commits metadata and
/// samples together so an interrupted write can be retried.
class TraceRecorder {
  TraceRecorder(this.database);

  final HandsDatabase database;
  final _written = <String, int>{};
  final _finished = <String>{};

  Future<void> save(TracingSession session) async {
    final sessionRow = SessionRow(
      id: session.id,
      patientId: session.patientId,
      startedAt: session.startedAt,
      endedAt: session.endedAt,
    );
    final run = ExerciseRunRow(
      id: session.runId,
      sessionId: session.id,
      exercise: tracingExercise,
      difficultyLevel: session.difficulty,
      requestedPaths: session.requested,
      attemptedPaths: session.attempted,
      completedPaths: session.completed,
      areaWidth: session.area.width,
      areaHeight: session.area.height,
      startedAt: session.startedAt,
      endedAt: session.endedAt,
      outcome: switch (session.status) {
        SessionStatus.completed => RunOutcome.completed,
        SessionStatus.stopped => RunOutcome.stopped,
        _ => null,
      },
    );
    final trials = [
      for (final t in session.trials)
        TrialRow(
          id: t.id,
          exerciseRunId: run.id,
          number: t.number,
          presentedAt: t.presentedAt,
          completedAt: t.completedAt,
          status: t.completedAt != null
              ? TrialStatus.completed
              : session.ended
              ? TrialStatus.unfinished
              : TrialStatus.active,
          traceGeometry: jsonEncode(t.path.toJson()),
          firstTracingAt: t.firstContact,
          traceCoverage: t.coverage,
        ),
    ];
    final pauses = [
      for (final (i, p) in session.pauses.indexed)
        PauseRow(
          exerciseRunId: run.id,
          number: i + 1,
          pausedAt: p.pausedAt,
          resumedAt: p.resumedAt,
        ),
    ];
    final actions = <ActionRow>[];
    final samples = <TouchSampleRow>[];
    final lengths = <String, int>{};
    for (final t in session.trials) {
      for (final a in t.actions) {
        if (_finished.contains(a.id)) continue;
        actions.add(
          ActionRow(
            id: a.id,
            trialId: t.id,
            touchdownAt: a.touchdown,
            liftOffAt: a.endedAt ?? a.samples.last.time,
            traceContact: a.contact,
            traceTermination: a.termination ?? TraceTermination.recording,
          ),
        );
        lengths[a.id] = a.samples.length;
        for (var i = _written[a.id] ?? 0; i < a.samples.length; i++) {
          final s = a.samples[i];
          samples.add(
            TouchSampleRow(
              actionId: a.id,
              sequence: i,
              time: s.time,
              x: s.position.dx,
              y: s.position.dy,
              pressure: s.pressure,
              kind: s.kind,
            ),
          );
        }
      }
    }
    await database.transaction(() async {
      await database
          .into(database.patients)
          .insert(
            PatientRow(
              id: sessionRow.patientId,
              createdAt: sessionRow.startedAt,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      await database.into(database.sessions).insertOnConflictUpdate(sessionRow);
      await database.into(database.exerciseRuns).insertOnConflictUpdate(run);
      await database.batch((b) {
        b.insertAllOnConflictUpdate(database.trials, trials);
        b.insertAllOnConflictUpdate(database.pauses, pauses);
        b.insertAllOnConflictUpdate(database.actions, actions);
        b.insertAllOnConflictUpdate(database.touchSamples, samples);
      });
    });
    _written.addAll(lengths);
    for (final a in actions) {
      if (a.traceTermination != TraceTermination.recording) {
        _finished.add(a.id);
        _written.remove(a.id);
      }
    }
  }
}

typedef RecordedTraceTrial = ({
  TrialRow row,
  TracePath path,
  List<RecordedTraceAction> actions,
});

Future<List<RecordedTraceTrial>> loadTraceTrials(
  HandsDatabase database,
  RunRecord record,
) async {
  final samplesOf = <String, List<TraceSample>>{};
  for (final row in await database.orderedTouchSamples(record.run.id)) {
    (samplesOf[row.actionId] ??= []).add((
      time: row.time,
      position: Offset(row.x, row.y),
      pressure: row.pressure,
      kind: row.kind,
    ));
  }
  final actionsOf = <String, List<RecordedTraceAction>>{};
  final ordered = [...record.actions]
    ..sort((a, b) => a.touchdownAt.compareTo(b.touchdownAt));
  for (final a in ordered) {
    (actionsOf[a.trialId] ??= []).add((
      contact: a.traceContact!,
      termination: a.traceTermination!,
      samples: samplesOf[a.id] ?? [],
    ));
  }
  return [
    for (final t in record.trials)
      (
        row: t,
        path: TracePath.fromJson(
          jsonDecode(t.traceGeometry!) as Map<String, dynamic>,
        ),
        actions: actionsOf[t.id] ?? [],
      ),
  ];
}
