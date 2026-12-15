import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/balloon_touch/exercise_screen.dart';
import 'package:hands/home_screen.dart';
import 'package:hands/main.dart';
import 'package:hands/models.dart';
import 'package:hands/sync/upload_outbox.dart';
import 'package:hands/todays_plan.dart';
import 'package:skeletonizer/skeletonizer.dart';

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
      .into(db.patients)
      .insert(
        PatientsCompanion.insert(id: 'P-001', createdAt: at),
        mode: InsertMode.insertOrIgnore,
      );
  await db
      .into(db.sessions)
      .insert(
        SessionsCompanion.insert(id: 's', patientId: 'P-001', startedAt: at),
        mode: InsertMode.insertOrIgnore,
      );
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

/// Caches a Plan of [items] ((level, trials) pairs of Balloon Touch), on
/// every weekday except [rest].
Future<HandsDatabase> pairWithPlan(
  HandsDatabase db, {
  List<(int, int)> items = const [(1, 1)],
  Set<int> rest = const {},
  String exercise = 'Balloon Touch',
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
            for (final (level, trials) in items)
              (
                exercise: exercise,
                difficultyLevel: level,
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
  List<(int, int)> items = const [(1, 1)],
  String exercise = 'Balloon Touch',
  bool plan = true,
  bool restart = false,
}) async {
  await pumpApp(tester, db, _size, true);
  // pumpApp's own launch may have played the "+1"; a restart keeps it played.
  if (!restart) {
    await db.customStatement('UPDATE patients SET plus_one_played_on = NULL');
  }
  if (plan) {
    await pairWithPlan(db, rest: rest, items: items, exercise: exercise);
  }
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
    await tapAndSettle(tester, find.text('Back to my exercises'));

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
    await tapAndSettle(tester, find.text('Back to my exercises'));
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

  testWidgets('a slot starts its exact settings, and next advances', (
    tester,
  ) async {
    await openHome(tester, db, items: [(1, 1), (3, 10), (2, 1)]);
    expect(find.text('Set by your therapist. 0 of 3 done'), findsOneWidget);

    // An upcoming slot, not the next one, at settings the free run lacks.
    await tapAndSettle(
      tester,
      find.text('Balloon Touch · Level 3 · 10 balloons'),
    );
    final session = tester
        .widget<ExerciseScreen>(find.byType(ExerciseScreen))
        .session;
    expect(session.exerciseRun.difficultyLevel, 3);
    expect(session.exerciseRun.balloonCount, 10);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await settle(tester);

    // The next slot, a one-balloon run, completes and advances next.
    await completedRun(db, 1, 1);
    await openHome(tester, db, items: [(1, 1), (3, 10), (2, 1)]);
    expect(find.text('Set by your therapist. 1 of 3 done'), findsOneWidget);
    expect(find.text('NEXT UP · RUN 2 OF 3'), findsOneWidget);
    expect(find.text('Level 3 · 10 balloons'), findsOneWidget);
  });

  testWidgets('the first card follows the Plan, then invites extra practice', (
    tester,
  ) async {
    await openHome(tester, db, items: [(1, 1), (3, 10)]);
    expect(find.text('NEXT UP · RUN 1 OF 2'), findsOneWidget);
    expect(find.text('Level 1 · 1 balloon'), findsOneWidget);
    expect(find.text('READY WHEN YOU ARE'), findsNothing);

    await completedRun(db, 1, 1);
    await completedRun(db, 3, 10);
    await openHome(tester, db, items: [(1, 1), (3, 10)]);
    expect(find.text('PRACTISE ANY TIME'), findsOneWidget);
    expect(
      find.text("Extra practice is always welcome. It won't change your plan."),
      findsOneWidget,
    );
    expect(find.text('Set by your therapist. 2 of 2 done'), findsNothing);
    expect(find.text('2 of 2 done. Great work, Evelyn!'), findsOneWidget);
  });

  testWidgets('a slot for an Exercise that cannot be played is not a button', (
    tester,
  ) async {
    await openHome(tester, db, exercise: 'Tracing');
    final row = find.text('Tracing · Level 1 · 1 balloon');
    expect(row, findsOneWidget);
    expect(
      find.ancestor(of: row, matching: find.byType(InkWell)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<InkWell>(
            find.ancestor(of: row, matching: find.byType(InkWell)),
          )
          .onTap,
      isNull,
    );
  });

  testWidgets('"+1" plays once a day, even after a restart', (tester) async {
    await completedRun(db, 1, 1);
    await openHome(tester, db);
    expect(find.text('+1'), findsOneWidget);

    await openHome(tester, db, restart: true); // the same day
    expect(find.text('+1'), findsNothing);
    expect(await db.claimPlusOne('P-001', DateTime.now()), isFalse);
    expect(
      await db.claimPlusOne(
        'P-001',
        DateTime.now().add(const Duration(days: 1)),
      ),
      isTrue,
    );
  });

  testWidgets('under reduce motion "+1" shows still for 3 s', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await completedRun(db, 1, 1);
    await openHome(tester, db);
    expect(find.text('+1'), findsOneWidget);

    // Still, not the animated 3.2 s: it is gone just after 3 s.
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('+1'), findsNothing);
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

  testWidgets('opening Home and pulling down call the refresh hook', (
    tester,
  ) async {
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
    expect(calls, 1);

    await tester.fling(find.text("Today's plan"), const Offset(0, 300), 1000);
    await settle(tester);

    expect(calls, 2);
  });

  testWidgets('the offline note shows while the last sync failed', (
    tester,
  ) async {
    await pumpApp(tester, db, _size);
    final backend = tester.widget<HandsApp>(find.byType(HandsApp)).backend;
    final outbox = UploadOutbox(db, backend);
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          database: db,
          backend: backend,
          patientId: 'P-001',
          onRefresh: () async {},
          outbox: outbox,
        ),
      ),
    );
    await settle(tester);
    const note = 'Offline: your runs are saved and will upload later';
    expect(find.text(note), findsNothing);

    outbox.failed.value = true;
    await settle(tester);
    expect(find.text(note), findsOneWidget);
  });

  testWidgets('shows skeletons on the first frame, before the cache loads', (
    tester,
  ) async {
    await pumpApp(tester, db, _size);
    final backend = tester.widget<HandsApp>(find.byType(HandsApp)).backend;
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(database: db, backend: backend, patientId: 'P-001'),
      ),
    );

    expect(find.text("Today's plan"), findsOneWidget);
    expect(find.text("Your therapist hasn't set a plan yet"), findsNothing);
    // The chip, the panel rows and the cards are all skeletons.
    expect(
      find.byWidgetPredicate((w) => w is Skeletonizer && w.enabled),
      findsAtLeastNWidgets(3),
    );
    await settle(tester);
  });

  testWidgets('with nothing cached, Home falls back to the no-Plan copy', (
    tester,
  ) async {
    final backend = await _backend(tester, db); // clears the cache
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(database: db, backend: backend, patientId: 'P-001'),
      ),
    );
    await settle(tester);

    expect(find.text("Your therapist hasn't set a plan yet"), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Skeletonizer && w.enabled),
      findsNothing,
    );
  });

  testWidgets('Home reloads when the app resumes', (tester) async {
    await openHome(tester, db);
    expect(find.text('Done'), findsNothing);

    await completedRun(db, 1, 1);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);

    expect(find.text('All done for today'), findsOneWidget);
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
  testWidgets('the offline note and "+1" fit, clear of the cards', (
    tester,
  ) async {
    await completedRun(db, 1, 1);
    await expectFitsTablets(tester, () async {
      await openHome(tester, db);
      final backend = tester.widget<HandsApp>(find.byType(HandsApp)).backend;
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            database: db,
            backend: backend,
            patientId: 'P-001',
            outbox: UploadOutbox(db, backend)..failed.value = true,
          ),
        ),
      );
      await settle(tester);
    });
    for (final size in tabletSizes) {
      tester.view.physicalSize = size;
      await tester.pump(const Duration(milliseconds: 100));
      final card = find
          .ancestor(
            of: find.text('New exercise'),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(
        tester.getRect(find.byType(OfflineNote)).top,
        greaterThanOrEqualTo(tester.getRect(card).bottom),
        reason: 'at $size',
      );
    }
  });
}

Future<CloudBackend> _backend(WidgetTester tester, HandsDatabase db) async {
  await pumpApp(tester, db, _size);
  final backend = tester.widget<HandsApp>(find.byType(HandsApp)).backend;
  await db.clearAll();
  return backend;
}
