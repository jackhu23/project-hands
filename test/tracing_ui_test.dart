import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/tracing/path_geometry.dart';

import 'tablet_sizes.dart';
import 'test_app.dart';

final _surface = find.byKey(const ValueKey('tracing-play-area'));

Future<void> trace(WidgetTester tester, int level, int number) async {
  final area = tester.getRect(_surface);
  final path = TracePath.forTrial(level, number, area.size);
  final gesture = await tester.startGesture(area.topLeft + path.start);
  for (final point in path.checkpoints.skip(1)) {
    await tester.pump(const Duration(milliseconds: 20));
    await gesture.moveTo(area.topLeft + point);
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('configure, complete two paths and reopen their details', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tracing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My progress'));
    await tester.pumpAndSettle();
    expect(find.text('No Tracing runs yet'), findsOneWidget);
    await tester.tap(find.text('Go to Practice'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Watch how'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Watch how to trace'), findsOneWidget);
    expect(await db.tracingRuns(), isEmpty);
    expect(await db.select(db.exerciseRuns).get(), isEmpty);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Level 2'));
    await tester.tap(find.byTooltip('More paths'));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2'), findsOneWidget);
    await trace(tester, 2, 1);
    expect(find.text('2 of 2'), findsOneWidget);
    await trace(tester, 2, 2);
    expect(find.text('Well done!'), findsOneWidget);
    expect(find.text('Completion time'), findsOneWidget);
    expect(find.text('Average per completed path'), findsOneWidget);
    expect(find.text('Path deviation'), findsOneWidget);
    expect(find.text('On-track percentage'), findsOneWidget);

    await tester.ensureVisible(find.text('Path 1 · Completed'));
    await tester.tap(find.text('Path 1 · Completed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Off-track events'), findsOneWidget);
    expect(find.textContaining('Interruptions'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Reference path with recorded tracing')),
      findsOneWidget,
    );
    expect(wakelock.on, isFalse);

    await tester.ensureVisible(find.text('Back to Tracing'));
    await tester.tap(find.text('Back to Tracing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My progress'));
    await tester.pumpAndSettle();
    expect(find.text('On-track time over time'), findsOneWidget);
    await tester.tap(find.text('Level 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See all runs'));
    await tester.pumpAndSettle();
    expect(find.text('All Tracing runs'), findsOneWidget);
    await tester.tap(find.text('Level 2 · Completed · 2 of 2 paths'));
    await tester.pumpAndSettle();
    expect(find.text('Well done!'), findsOneWidget);
    expect(await db.lastTracingDifficulty(), 2);
    expect(await db.runs(), isEmpty);
  });

  testWidgets(
    'an unsuccessful final save can be retried before showing results',
    (tester) async {
      final db = await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tracing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      await db.customStatement(
        "CREATE TRIGGER fail_final_write BEFORE INSERT ON exercise_runs "
        "WHEN NEW.exercise = 'Tracing' AND NEW.outcome IS NOT NULL "
        "BEGIN SELECT RAISE(ABORT, 'synthetic write error'); END",
      );
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('End this run'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't save this run"), findsOneWidget);
      expect(await db.tracingRuns(), isEmpty);

      await db.customStatement('DROP TRIGGER fail_final_write');
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('RUN STOPPED'), findsOneWidget);
      expect((await db.tracingRuns()).single.run.attemptedPaths, 0);
    },
  );

  for (final size in tabletSizes) {
    testWidgets('pause, replay, resume and stop at $size under reduced motion', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final db = await pumpApp(tester, null, size);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tracing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(wakelock.on, isTrue);
      final area = tester.getRect(_surface);
      final path = TracePath.forTrial(1, 1, area.size);
      final gesture = await tester.startGesture(area.topLeft + path.start);
      await gesture.moveTo(area.topLeft + path.checkpoints[1]);
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
      await tester.tap(find.text('Watch the demo again'));
      await tester
          .pumpAndSettle(); // The reduced-motion demo has no repeating ticker.
      expect(find.text('Watch how to trace'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep going'));
      await tester.pumpAndSettle();
      expect(find.text('Touch near the ring to keep going'), findsOneWidget);
      await gesture.up();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.tap(find.text('End this run'));
      await tester.pumpAndSettle();
      expect(find.text('RUN STOPPED'), findsOneWidget);
      expect(
        find.text('0 of 1 paths completed · 1 attempted · Level 1'),
        findsOneWidget,
      );
      expect((await db.tracingRuns()).single.pauses, hasLength(2));
      expect(tester.takeException(), isNull);
    });
  }
}
