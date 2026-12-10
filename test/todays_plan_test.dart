import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/home_screen.dart';
import 'package:hands/main.dart';
import 'package:hands/models.dart';

import 'history_test.dart' show popBalloon, tapAndSettle;
import 'home_test.dart' show settle;
import 'tablet_sizes.dart';
import 'test_app.dart';

const _size = Size(1280, 800);

/// A completed Balloon Touch run today at [level] with [trials] balloons.
Future<void> completedRun(
  HandsDatabase db,
  int level,
  int trials, {
  RunOutcome outcome = RunOutcome.completed,
}) async {
  final at = DateTime.now().subtract(const Duration(seconds: 90));
  await db
      .into(db.exerciseRuns)
      .insert(
        ExerciseRunsCompanion.insert(
          id: '$level-$trials-${at.microsecondsSinceEpoch}-${outcome.name}',
          sessionId: 's',
          exercise: 'Balloon Touch',
          difficultyLevel: level,
          balloonCount: trials,
          areaWidth: 1000,
          areaHeight: 600,
          startedAt: at,
          endedAt: Value(at.add(const Duration(minutes: 1))),
          outcome: Value(outcome),
        ),
      );
}

/// Caches a Plan with the single item, on every weekday except [rest].
Future<HandsDatabase> pairWithPlan(
  HandsDatabase db, {
  int trials = 1,
  Set<int> rest = const {},
}) async {
  final s = evelynState();
  await db.cachePatientState((
    profile: s.profile,
    paired: true,
    planHistory: [
      (
        effectiveFrom: DateTime(2026, 10, 2, 9),
        plan: Plan(
          weekdays: {
            for (var d = 1; d <= 7; d++)
              if (!rest.contains(d)) d,
          },
          items: [
            (
              exercise: 'Balloon Touch',
              difficultyLevel: 1,
              trials: trials,
              runs: 1,
            ),
          ],
        ),
      ),
    ],
    otNote: s.otNote,
    nextAppointment: s.nextAppointment,
    ot: s.ot,
  ));
  return db;
}

/// Launches Home on [db] with the one-item test Plan, or the default Plan.
Future<void> openHome(
  WidgetTester tester,
  HandsDatabase db, {
  Set<int> rest = const {},
  bool plan = true,
}) async {
  await pumpApp(tester, db, _size, true);
  if (plan) await pairWithPlan(db, rest: rest);
  final backend = tester.widget<HandsApp>(find.byType(HandsApp)).backend;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    HandsApp(
      key: UniqueKey(),
      database: db,
      backend: backend,
      patientId: 'P-001',
    ),
  );
  await settle(tester);
}

void main() {
  late HandsDatabase db;
  setUp(() => db = HandsDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  testWidgets('a Plan day lists done, next and upcoming slots', (tester) async {
    await pairTablet(db);
    await completedRun(db, 2, 20);
    await pumpApp(tester, db, _size, true);
    await settle(tester);

    expect(
      find.text('Balloon Touch · Level 2 · 20 balloons'),
      findsNWidgets(2),
    );
    expect(find.text('Balloon Touch · Level 3 · 10 balloons'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('NEXT'), findsOneWidget);
    expect(find.text('Set by your therapist. 1 of 3 done'), findsOneWidget);
    expect(find.text("Today's plan"), findsOneWidget);
  });

  testWidgets('tapping the next slot runs it, and finishing ticks it off', (
    tester,
  ) async {
    await openHome(tester, db);
    expect(find.text('NEXT'), findsOneWidget);

    await tapAndSettle(
      tester,
      find.text('Balloon Touch · Level 1 · 1 balloon'),
    );
    // No setup screen: the run starts at once.
    expect(find.text('STEP 2 · SET UP YOUR RUN'), findsNothing);
    await popBalloon(tester);
    await tapAndSettle(tester, find.text("Back to today's plan"));

    expect(find.text('All done for today'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('NEXT'), findsNothing);
  });

  testWidgets('a stopped run ticks nothing, a matching free run does', (
    tester,
  ) async {
    await completedRun(db, 1, 1, outcome: RunOutcome.stopped);
    await openHome(tester, db);
    expect(find.text('Done'), findsNothing);
    expect(find.text('NEXT'), findsOneWidget);

    await completedRun(db, 1, 1);
    await openHome(tester, db);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('"+1" plays once, on the day the Plan is finished', (
    tester,
  ) async {
    await openHome(tester, db);
    expect(find.text('+1'), findsNothing);

    await tapAndSettle(
      tester,
      find.text('Balloon Touch · Level 1 · 1 balloon'),
    );
    await popBalloon(tester);
    await tapAndSettle(tester, find.text("Back to today's plan"));
    expect(find.text('+1'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Streak: 1 day, up one today'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('+1'), findsNothing);

    // Reopening Home doesn't play it again.
    await tapAndSettle(tester, find.bySemanticsLabel('My profile, Evelyn'));
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await settle(tester);
    expect(find.text('+1'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('a Rest day says so and keeps the Exercise cards usable', (
    tester,
  ) async {
    await openHome(tester, db, rest: {DateTime.now().weekday});

    expect(find.text('Rest day: no plan today.'), findsOneWidget);
    expect(find.textContaining('Next plan day: '), findsOneWidget);
    await tapAndSettle(tester, find.text('Balloon Touch'));
    expect(find.text('STEP 2 · SET UP YOUR RUN'), findsOneWidget);
  });

  testWidgets('with no Plan it says so and suggests pulling down', (
    tester,
  ) async {
    await pumpApp(tester, db, _size);
    await settle(tester);

    expect(find.text("Your therapist hasn't set a plan yet"), findsOneWidget);
    expect(
      find.text('You can still practise any exercise below.'),
      findsOneWidget,
    );
    expect(find.text('Pull down to check for a new plan.'), findsOneWidget);
    await tapAndSettle(tester, find.text('Balloon Touch'));
    expect(find.text('STEP 2 · SET UP YOUR RUN'), findsOneWidget);
  });

  testWidgets('pull-to-refresh calls the refresh hook', (tester) async {
    await pumpApp(tester, db, _size);
    var calls = 0;
    final backend = tester.widget<HandsApp>(find.byType(HandsApp)).backend;
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          database: db,
          backend: backend,
          patientId: 'P-001',
          onRefresh: () async => calls++,
        ),
      ),
    );
    await settle(tester);

    await tester.fling(find.text("Today's plan"), const Offset(0, 300), 1000);
    await settle(tester);

    expect(calls, 1);
  });

  testWidgets('the offline note shows while the last sync failed', (
    tester,
  ) async {
    final failed = ValueNotifier(false);
    await pumpApp(tester, db, _size);
    final backend = tester.widget<HandsApp>(find.byType(HandsApp)).backend;
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          database: db,
          backend: backend,
          patientId: 'P-001',
          syncFailed: failed,
        ),
      ),
    );
    await settle(tester);
    const note = 'Offline: your runs are saved and will upload later';
    expect(find.text(note), findsNothing);

    failed.value = true;
    await settle(tester);
    expect(find.text(note), findsOneWidget);
  });

  testWidgets('shows a skeleton, not the copy, before the cache loads', (
    tester,
  ) async {
    // Nothing is paired yet, so there is no cached state to show.
    final backend = (await _backend(tester, db));
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(database: db, backend: backend, patientId: 'P-001'),
      ),
    );
    await settle(tester);

    expect(find.text("Today's plan"), findsOneWidget);
    expect(find.text("Your therapist hasn't set a plan yet"), findsNothing);
  });

  testWidgets('every state fits every tablet size', (tester) async {
    for (final prepare in <Future<void> Function()>[
      () async => pairTablet(db),
      () async => completedRun(db, 2, 20),
      () async {
        await completedRun(db, 2, 20);
        await completedRun(db, 3, 10);
      },
    ]) {
      await prepare();
      await expectFitsTablets(tester, () => openHome(tester, db, plan: false));
    }
    await expectFitsTablets(
      tester,
      () => openHome(tester, db, rest: {DateTime.now().weekday}),
    );
    await expectFitsTablets(tester, () => pumpApp(tester, db, _size));
    await db.clearAll();
    await expectFitsTablets(tester, () => pumpApp(tester, db, _size));
  });
}

Future<CloudBackend> _backend(WidgetTester tester, HandsDatabase db) async {
  await pumpApp(tester, db, _size);
  final backend = tester.widget<HandsApp>(find.byType(HandsApp)).backend;
  await db.clearAll();
  return backend;
}
