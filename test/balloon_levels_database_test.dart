import 'dart:io';
import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/session.dart';
import 'package:hands/database.dart';

Future<Session> start(HandsDatabase db, String patient, int level) =>
    db.startBalloonLevel(patientId: patient, level: level, balloonCount: 1);

void finishBalloon(Session session) {
  session.presentNextTrial(const Size(1000, 800));
  session.completeTrial(session.exerciseRun.activeTrial!);
}

Future<List<int>> unlocked(HandsDatabase db, String patient) async =>
    (await db.balloonPlan(patient))
        .where((row) => row.unlocked)
        .map((row) => row.level)
        .toList();

void main() {
  test(
    'a failed completion save grants no level until the retry succeeds',
    () async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final run = await start(db, 'P01', 1);
      finishBalloon(run);
      await db.customStatement("""
      CREATE TRIGGER reject_run BEFORE INSERT ON exercise_runs
      BEGIN SELECT RAISE(ABORT, 'simulated write failure'); END
    """);
      await expectLater(db.saveSession(run), throwsA(anything));
      expect(await unlocked(db, 'P01'), [1]);
      expect(await db.runs(), isEmpty);

      await db.customStatement('DROP TRIGGER reject_run');
      await db.saveSession(run);
      expect(await unlocked(db, 'P01'), [1, 2]);
      expect((await db.runs()).single.run.unlockedLevel, 2);
    },
  );

  test('only completion unlocks the next level for that patient', () async {
    final db = HandsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await unlocked(db, 'P01'), [1]);
    await expectLater(start(db, 'P01', 2), throwsStateError);

    final stopped = await start(db, 'P01', 1);
    stopped.pause();
    await db.saveSession(stopped);
    expect(await unlocked(db, 'P01'), [1]);
    stopped.stop();
    await db.saveSession(stopped);
    expect(await unlocked(db, 'P01'), [1]);

    final completed = await start(db, 'P01', 1);
    finishBalloon(completed);
    await db.saveSession(completed);
    await db.saveSession(completed);
    final replay = await start(db, 'P01', 1);
    finishBalloon(replay);
    await db.saveSession(replay);

    expect(await unlocked(db, 'P01'), [1, 2]);
    expect(await unlocked(db, 'P02'), [1]);
    final rows = await db.select(db.exerciseRuns).get();
    expect(
      rows.where((r) => r.unlockedLevel != null).single.id,
      completed.exerciseRun.id,
    );
    expect(
      rows.singleWhere((r) => r.id == completed.exerciseRun.id).unlockedLevel,
      2,
    );
    for (var n = 2; n <= 4; n++) {
      final run = await start(db, 'P01', n);
      finishBalloon(run);
      await db.saveSession(run);
      final saved = (await db.select(db.exerciseRuns).get()).singleWhere(
        (r) => r.id == run.exerciseRun.id,
      );
      expect(saved.unlockedLevel, n == 4 ? null : n + 1);
    }
    expect(await unlocked(db, 'P01'), [1, 2, 3, 4]);
  });

  test(
    'difficulty changes apply to future runs and survive reopening',
    () async {
      final dir = await Directory.systemTemp.createTemp('balloon-level-test-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/hands.sqlite');
      final db = HandsDatabase(NativeDatabase(file));
      try {
        await db.setBalloonDifficulties('P01', [3, 2, 2, 4]);
        final run = await start(db, 'P01', 1);
        await db.setBalloonDifficulties('P01', [1, 1, 2, 3]);
        finishBalloon(run);
        await db.saveSession(run);
      } finally {
        await db.close();
      }
      final reopened = HandsDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      final saved = (await reopened.runs()).single.run;
      expect((saved.progressionLevel, saved.difficultyLevel), (1, 3));
      expect(await unlocked(reopened, 'P01'), [1, 2]);
      expect((await start(reopened, 'P01', 2)).exerciseRun.difficultyLevel, 1);
      expect(
        (await reopened.balloonPlan('P02')).map((row) => row.difficultyLevel),
        [1, 2, 3, 4],
      );
    },
  );

  test('upgrading v2 keeps existing patient, run and trial without awarding a level', () async {
    final dir = await Directory.systemTemp.createTemp('balloon-v2-test-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/hands.sqlite');
    final seed = HandsDatabase(NativeDatabase(file));
    final old = Session(patientId: 'P01', balloonCount: 1, difficultyLevel: 3);
    try {
      finishBalloon(old);
      await seed.saveSession(old);
      // Reconstruct the v2 schema with a completed, pre-progression run.
      await seed.customStatement('DROP TABLE balloon_levels');
      await seed.customStatement(
        'ALTER TABLE exercise_runs DROP COLUMN progression_level',
      );
      await seed.customStatement(
        'ALTER TABLE exercise_runs DROP COLUMN unlocked_level',
      );
      await seed.customStatement(
        'ALTER TABLE exercise_runs DROP COLUMN hold_milliseconds',
      );
      await seed.customStatement('PRAGMA user_version = 2');
    } finally {
      await seed.close();
    }

    final migrated = HandsDatabase(NativeDatabase(file));
    addTearDown(migrated.close);
    expect(await migrated.launch(), 'P01');
    final record = (await migrated.runs()).single;
    expect(record.run.id, old.exerciseRun.id);
    expect(record.run.difficultyLevel, 3);
    expect(record.run.outcome, RunOutcome.completed);
    expect(record.trials.single.id, old.exerciseRun.trials.single.id);
    expect(record.run.progressionLevel, isNull);
    expect(record.run.unlockedLevel, isNull);
    expect(await unlocked(migrated, 'P01'), [1]);
  });
  test(
    'upgrading v3 preserves level unlocks and adds no-hold defaults',
    () async {
      final dir = await Directory.systemTemp.createTemp('balloon-v3-test-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/hands.sqlite');
      final old = HandsDatabase(NativeDatabase(file));
      await old.balloonPlan('P01');
      final run = await old.startBalloonLevel(
        patientId: 'P01',
        level: 1,
        balloonCount: 1,
      );
      finishBalloon(run);
      await old.saveSession(run);
      await old.customStatement(
        'ALTER TABLE balloon_levels DROP COLUMN hold_milliseconds',
      );
      await old.customStatement(
        'ALTER TABLE exercise_runs DROP COLUMN hold_milliseconds',
      );
      await old.customStatement('PRAGMA user_version = 3');
      await old.close();
      final upgraded = HandsDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);
      expect(await unlocked(upgraded, 'P01'), [1, 2]);
      expect((await upgraded.runs()).single.run.holdMilliseconds, 0);
      expect(
        (await upgraded.balloonPlan('P01'))
            .every((l) => l.holdMilliseconds == 0),
        isTrue,
      );
    },
  );
}
