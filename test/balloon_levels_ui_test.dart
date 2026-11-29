import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/exercise_screen.dart';
import 'package:hands/database.dart';

import 'test_app.dart';
import 'tablet_sizes.dart';

/// The demo and balloons animate continuously, so wait for a bounded interval.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settle(tester);
}

Future<void> startFirstLevel(WidgetTester tester) async {
  await tap(tester, find.text('Balloon Touch'));
  await tap(tester, find.text('Start'));
}

Future<void> finishOneBalloon(WidgetTester tester) async {
  await tap(tester, find.bySemanticsLabel('Balloon'));
}

Future<String> patientOf(HandsDatabase db) async =>
    (await db.select(db.patients).getSingle()).id;

void main() {
  testWidgets(
    'OT saves a different difficulty and the next level run uses it',
    (tester) async {
      final db = await pumpApp(tester);
      await settle(tester);
      final patientId = await patientOf(db);

      await tap(tester, find.text('Therapist'));
      await tap(tester, find.byType(DropdownButton<int>).first);
      await tap(tester, find.text('Difficulty 4 · Outer reach').last);
      await tap(tester, find.text('Save level settings'));

      final settings = await db.balloonPlan(patientId);
      expect(settings.first.difficultyLevel, 4);
      expect(settings.map((row) => row.unlocked), [true, false, false, false]);

      await tester.pageBack();
      await settle(tester);
      await startFirstLevel(tester);

      final session = tester
          .widget<ExerciseScreen>(find.byType(ExerciseScreen))
          .session;
      expect(session.progressionLevel, 1);
      expect(session.exerciseRun.difficultyLevel, 4);
      await finishOneBalloon(tester);
      expect(find.text('LEVEL 1'), findsOneWidget);
      expect(find.text('LEVEL 1 · DIFFICULTY 4'), findsOneWidget);
      expect(find.textContaining('Level 2 unlocked!'), findsOneWidget);
    },
  );

  testWidgets(
    'completing level 1 unlocks level 2 and its reward button starts it',
    (tester) async {
      final db = await pumpApp(tester);
      await settle(tester);
      final patientId = await patientOf(db);
      await startFirstLevel(tester);
      await finishOneBalloon(tester);

      expect(find.textContaining('Level 2 unlocked!'), findsOneWidget);
      await expectFitsTablets(tester, () async {});
      expect((await db.balloonPlan(patientId)).map((row) => row.unlocked), [
        true,
        true,
        false,
        false,
      ]);
      await tap(tester, find.text('Try level 2'));

      final session = tester
          .widget<ExerciseScreen>(find.byType(ExerciseScreen))
          .session;
      expect(session.progressionLevel, 2);
      expect(session.exerciseRun.difficultyLevel, 2);
      expect((await db.balloonPlan(patientId))[2].unlocked, isFalse);
    },
  );

  testWidgets('Go again replays level 1 without unlocking level 3', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await settle(tester);
    final patientId = await patientOf(db);
    await startFirstLevel(tester);
    await finishOneBalloon(tester);
    await tap(tester, find.text('Go again'));

    final session = tester
        .widget<ExerciseScreen>(find.byType(ExerciseScreen))
        .session;
    expect(session.progressionLevel, 1);
    await finishOneBalloon(tester);
    expect((await db.balloonPlan(patientId)).map((row) => row.unlocked), [
      true,
      true,
      false,
      false,
    ]);
    expect(find.text('Try level 3'), findsNothing);
  });

  testWidgets('the OT settings can be reached on every tablet size', (
    tester,
  ) async {
    await pumpApp(tester);
    await settle(tester);
    await tap(tester, find.text('Therapist'));
    await expectFitsTablets(tester, () async {});
    await tester.ensureVisible(find.text('Save level settings'));
    await tester.pump();
    expect(find.text('Save level settings').hitTestable(), findsOneWidget);
  });
}
