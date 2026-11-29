import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/session.dart';
import 'package:hands/database.dart';

TouchInput input(int ms) => (
  timeStamp: Duration(milliseconds: ms),
  position: const Offset(200, 200),
  pressure: 1.0,
  kind: TouchKind.finger,
);

void main() {
  test('OT rule is saved per level and snapshots into each run', () async {
    final db = HandsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.setBalloonLevelSettings('P01', [2, 2, 3, 4], [500, 0, 1000, 1500]);
    final run = await db.startBalloonLevel(
      patientId: 'P01',
      level: 1,
      balloonCount: 1,
    );
    expect((run.exerciseRun.difficultyLevel, run.holdMilliseconds), (2, 500));
    await db.setBalloonLevelSettings('P01', [1, 2, 3, 4], [0, 0, 0, 0]);
    expect(run.holdMilliseconds, 500);
    run.presentNextTrial(const Size(1000, 800));
    run.touchDown(1, input(0), onBody: true);
    expect(run.touchUp(1, input(300), onBody: true), ActionOutcome.miss);
    expect(run.status, SessionStatus.running);
    run.touchDown(2, input(400), onBody: true);
    expect(run.touchUp(2, input(950), onBody: true), ActionOutcome.pop);
    await db.saveSession(run);
    expect((await db.runs()).single.run.holdMilliseconds, 500);
    expect((await db.balloonPlan('P01'))[1].unlocked, isTrue);
    final next = await db.startBalloonLevel(
      patientId: 'P01',
      level: 2,
      balloonCount: 1,
    );
    expect(next.holdMilliseconds, 0);
  });

  test(
    'moving off the balloon or overlapping cannot complete a held touch',
    () {
      final run = Session(
        patientId: 'P01',
        balloonCount: 1,
        holdMilliseconds: 500,
      );
      run.presentNextTrial(const Size(1000, 800));
      run.touchDown(1, input(0), onBody: true);
      run.touchMove(1, input(200), onBody: false);
      expect(run.touchUp(1, input(600), onBody: true), ActionOutcome.miss);
      run.touchDown(2, input(700), onBody: true);
      run.touchDown(3, input(710), onBody: true);
      expect(
        run.touchUp(3, input(1300), onBody: true),
        ActionOutcome.overlappingTouch,
      );
      run.touchCancel(2);
      expect(run.status, SessionStatus.running);
    },
  );
}
