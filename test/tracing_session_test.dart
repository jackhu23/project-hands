import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/session.dart' show SessionStatus, TouchKind;
import 'package:hands/tracing/session.dart';

class TraceFixture {
  TraceFixture({this.level = 1});

  final int level;
  DateTime now = DateTime.utc(2026);
  Duration stamp = Duration.zero;
  late final session = TracingSession(
    patientId: 'synthetic-patient',
    difficulty: level,
    requested: 2,
    area: const Size(1000, 600),
    clock: () => now,
  );
  TraceInput at(Offset point) {
    const step = Duration(milliseconds: 100);
    stamp += step;
    now = now.add(step);
    return (
      stamp: stamp,
      position: point,
      pressure: null,
      kind: TouchKind.finger,
    );
  }
}

void main() {
  for (var level = 1; level <= 4; level++) {
    test('both Level $level templates can be traced in order', () {
      final f = TraceFixture(level: level);
      final run = f.session;
      for (var i = 1; i <= 2; i++) {
        final path = run.trial.path;
        run.down(i, f.at(path.start));
        for (final p in path.checkpoints.skip(1)) {
          run.move(i, f.at(p));
        }
        run.up(i, f.at(path.end));
        expect(run.completed, i);
      }
      expect(run.status, SessionStatus.completed);
    });
  }

  test('an on-track trajectory can follow the edge of a wide corridor', () {
    final f = TraceFixture();
    final run = f.session;
    final path = run.trial.path;
    run.down(1, f.at(path.start));
    for (final point in path.checkpoints.skip(1)) {
      run.move(1, f.at(point + const Offset(0, 38)));
    }
    run.move(1, f.at(path.end));
    expect(run.completed, 1);
  });

  test('invalid start and endpoint shortcuts cannot advance a Trial', () {
    final f = TraceFixture();
    final run = f.session;
    final trial = run.trial;
    final path = trial.path;
    run.down(1, f.at(path.end));
    run.up(1, f.at(path.start));
    expect(trial.firstContact, isNull);
    expect(trial.actions.single.contact, TraceContact.outsideEntry);

    run.down(2, f.at(path.start));
    expect(run.move(2, f.at(path.end)), isFalse);
    expect(run.move(2, f.at(path.checkpoints[3])), isFalse);
    expect(trial.coverage, 0);
    run.move(2, f.at(path.checkpoints[1]));
    expect(trial.coverage, greaterThan(0));
    run.up(2, f.at(path.checkpoints[1]));
    final coverage = trial.coverage;
    run.down(3, f.at(path.end));
    run.up(3, f.at(path.end));
    expect(trial.coverage, coverage);
    expect(run.completed, 0);
  });

  test(
    'off-track movement, backwards correction and lift-off preserve progress',
    () {
      final f = TraceFixture();
      final run = f.session;
      final trial = run.trial;
      final path = trial.path;
      run.down(1, f.at(path.start));
      for (final p in path.checkpoints.skip(1).take(6)) {
        run.move(1, f.at(p));
      }
      final progress = trial.coverage;
      final resume = trial.reentry;
      final outside = resume + const Offset(0, 100);
      run.move(1, f.at(outside));
      run.move(1, f.at(path.start));
      run.up(1, f.at(outside));
      expect(trial.coverage, progress);
      expect(trial.actions.single.termination, TraceTermination.liftOff);
      expect(trial.actions.single.samples.last.position, outside);

      run.down(2, f.at(resume));
      for (final p in path.checkpoints.skip(7)) {
        run.move(2, f.at(p));
      }
      expect(run.completed, 1);
      expect(trial.actions.last.termination, TraceTermination.completed);
      run.up(2, f.at(path.end));
      expect(trial.actions, hasLength(2));
      expect(trial.coverage, 1);
      final next = run.trial.path;
      run.down(3, f.at(next.start));
      for (final p in next.checkpoints.skip(1)) {
        run.move(3, f.at(p));
      }
      expect(run.completed, 2);
      expect(run.status, SessionStatus.completed);
    },
  );

  test(
    'overlapping contact, cancellation and pause keep distinct terminations',
    () {
      final f = TraceFixture();
      final run = f.session;
      final trial = run.trial;
      final checkpoints = trial.path.checkpoints;
      run.down(1, f.at(checkpoints.first));
      run.down(2, f.at(checkpoints.first));
      for (final p in checkpoints.skip(1)) {
        run.move(2, f.at(p));
      }
      expect(trial.coverage, 0);
      run.cancel(2);
      run.move(1, f.at(checkpoints[1]));
      final coverage = trial.coverage;
      run.pause();
      f.now = f.now.add(const Duration(seconds: 5));
      run.resume();
      run.move(1, f.at(checkpoints[2]));
      run.up(1, f.at(checkpoints[3]));
      expect(trial.coverage, coverage);
      expect(trial.actions.map((a) => a.termination), [
        TraceTermination.paused,
        TraceTermination.canceled,
      ]);
      expect(trial.actions.last.contact, TraceContact.overlapping);
      expect(
        run.pauses.single.resumedAt!.difference(run.pauses.single.pausedAt),
        const Duration(seconds: 5),
      );
      run.down(3, f.at(trial.reentry));
      run.stop();
      expect(run.status, SessionStatus.stopped);
      expect(trial.completedAt, isNull);
      expect(trial.actions.last.termination, TraceTermination.stopped);
    },
  );
}
