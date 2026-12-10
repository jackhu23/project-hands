import 'dart:io';
import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/session.dart'
    show Session, TouchKind, TrialStatus;
import 'package:hands/database.dart';
import 'package:hands/tracing/recording.dart';
import 'package:hands/tracing/run_summary_screen.dart';
import 'package:hands/tracing/session.dart';

void main() {
  test(
    'completed and stopped Tracing runs reopen with raw samples and metrics',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'hands-trace-test',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/hands.sqlite');
      const size = Size(1000, 600);
      var db = HandsDatabase(NativeDatabase(file));
      addTearDown(() => db.close());
      final patient = await db.launch();
      final balloon =
          Session(patientId: patient, balloonCount: 1, difficultyLevel: 2)
            ..presentNextTrial(size)
            ..stop();
      await db.saveSession(balloon);

      var clock = DateTime.now().add(const Duration(seconds: 1));
      var stamp = Duration.zero;
      TraceInput input(Offset point) {
        const step = Duration(milliseconds: 100);
        clock = clock.add(step);
        stamp += step;
        return (
          stamp: stamp,
          position: point,
          pressure: .5,
          kind: TouchKind.stylus,
        );
      }

      TracingSession session(int level) => TracingSession(
        patientId: patient,
        difficulty: level,
        requested: 1,
        area: size,
        clock: () => clock,
      );

      final completed = session(1);
      final recorder = TraceRecorder(db);
      final path = completed.trial.path;
      final resume = path.checkpoints[1];
      completed.down(1, input(path.start));
      await recorder.save(completed);
      completed.move(1, input(resume));
      completed.up(1, input(resume + const Offset(0, 50)));
      completed.pause();
      clock = clock.add(const Duration(seconds: 5));
      completed.resume();
      completed.down(2, input(resume));
      for (final point in path.checkpoints.skip(2)) {
        completed.move(2, input(point));
      }
      await recorder.save(completed);

      final stopped = session(4);
      final stopRecorder = TraceRecorder(db);
      stopped.down(1, input(stopped.trial.path.start));
      await stopRecorder.save(
        stopped,
      ); // Simulate termination before another checkpoint.

      await db.close();
      db = HandsDatabase(NativeDatabase(file));
      expect(await db.launch(), patient);
      expect(await db.lastDifficultyLevel(), 2);
      expect(await db.lastTracingDifficulty(), 4);
      expect((await db.runs()).single.run.id, balloon.exerciseRun.id);
      final historical = await db.tracingRuns();
      expect(historical.map((r) => r.run.id), [stopped.runId, completed.runId]);
      final reopenedStopped = historical.first;
      expect(reopenedStopped.run.outcome, RunOutcome.stopped);
      expect(reopenedStopped.run.completedPaths, 0);
      expect(reopenedStopped.trials.single.status, TrialStatus.unfinished);
      expect(
        reopenedStopped.actions.single.traceTermination,
        TraceTermination.interrupted,
      );

      final record = historical.last;
      expect(record.run.outcome, RunOutcome.completed);
      expect(record.run.balloonCount, isNull);
      expect(record.run.requestedPaths, 1);
      expect(record.run.attemptedPaths, 1);
      expect(record.run.completedPaths, 1);
      expect(record.trials.single.centerX, isNull);
      expect(record.trials.single.traceCoverage, 1);
      expect(
        record.pauses.single.resumedAt!.difference(
          record.pauses.single.pausedAt,
        ),
        const Duration(seconds: 5),
      );
      final saved = await db.orderedTouchSamples(record.run.id);
      expect(
        saved.length,
        completed.trial.actions.fold(0, (n, a) => n + a.samples.length),
      );
      expect(
        saved.every((s) => s.pressure == .5 && s.kind == TouchKind.stylus),
        isTrue,
      );
      for (final action in record.actions) {
        final sequences = saved
            .where((s) => s.actionId == action.id)
            .map((s) => s.sequence)
            .toList();
        expect(sequences, List.generate(sequences.length, (i) => i));
      }
      final reconstructed = await loadTraceReport(db, record);
      expect(reconstructed.totals.completed, 1);
      expect(reconstructed.totals.deviation, greaterThan(0));
      expect(
        reconstructed.totals.onTrack,
        100,
      ); // The first lift ended outside.
      expect(reconstructed.metrics.single.excursions, 1);
      expect(reconstructed.metrics.single.interruptions, 1);
      expect(reconstructed.trials.single.path.points, path.points);
    },
  );
}
