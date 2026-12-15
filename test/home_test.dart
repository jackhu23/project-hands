import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/database.dart';
import 'package:hands/main.dart';
import 'package:hands/models.dart';
import 'package:hands/profile/profile_data.dart';

import 'history_test.dart' show popBalloon, tapAndSettle;
import 'tablet_sizes.dart';
import 'test_app.dart';

const _days = [
  'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', //
  'FRIDAY', 'SATURDAY', 'SUNDAY',
];

/// How opaque [finder] is drawn, through every fade above it.
double opacityOf(WidgetTester tester, Finder finder) {
  var opacity = 1.0;
  for (final fade in tester.widgetList<FadeTransition>(
    find.ancestor(of: finder, matching: find.byType(FadeTransition)),
  )) {
    opacity *= fade.opacity.value;
  }
  for (final o in tester.widgetList<Opacity>(
    find.ancestor(of: finder, matching: find.byType(Opacity)),
  )) {
    opacity *= o.opacity;
  }
  return opacity;
}

/// Pumps past the staggered entrances, which start on a timer, and any route
/// transition.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('Home shows the logo, Patient chip, today and Today\'s plan', (
    tester,
  ) async {
    final now = DateTime.now();
    await pumpApp(tester);
    await settle(tester);

    expect(find.bySemanticsLabel('Carle Health'), findsOneWidget);
    expect(find.bySemanticsLabel('My profile, Evelyn'), findsOneWidget);
    expect(find.text('Evelyn'), findsOneWidget);
    expect(find.textContaining('Patient P-'), findsNothing);
    expect(
      find.textContaining(
        RegExp('^${_days[now.weekday - 1]} · ${now.day} [A-Z]+\$'),
      ),
      findsOneWidget,
    );
    expect(find.text("Today's plan"), findsOneWidget);
    expect(find.text('History'), findsNothing);
  });

  testWidgets('the Plan checklist says no plan is set yet', (tester) async {
    await pumpApp(tester);
    await settle(tester);

    expect(find.text("Your therapist hasn't set a plan yet"), findsOneWidget);
    expect(find.textContaining('done'), findsNothing);
  });

  testWidgets('the Balloon Touch card opens Balloon Touch', (tester) async {
    await pumpApp(tester);
    await settle(tester);

    await tester.tap(find.text('Balloon Touch'));
    await settle(tester);

    expect(find.text('STEP 2 · SET UP YOUR RUN'), findsOneWidget);
  });

  testWidgets('the Tracing and Coming in spring cards do nothing', (
    tester,
  ) async {
    await pumpApp(tester);
    await settle(tester);
    expect(find.text('COMING SOON'), findsOneWidget);
    expect(find.text('COMING IN SPRING'), findsOneWidget);

    for (final card in ['Tracing', 'New exercise']) {
      await tester.tap(find.text(card));
      await settle(tester);
      expect(find.text("Today's plan"), findsOneWidget);
    }
  });

  testWidgets('the Patient chip opens the Patient profile', (tester) async {
    await pumpApp(tester);
    await settle(tester);

    await tester.tap(find.bySemanticsLabel('My profile, Evelyn'));
    await settle(tester);

    expect(find.text('MY PROFILE'), findsOneWidget);
    // Close the screen so drift's stream clean-up timer fires.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('a photo picked on the profile shows on the Home chip', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('My profile, Evelyn'));
    await settle(tester);

    // The profile reads the database for real, which fake time can't wait for.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await settle(tester);
    await tester.runAsync(() => db.savePhoto(Uint8List.fromList([9, 8, 7])));
    await settle(tester);
    await tester.tap(find.byTooltip('Back to home'));
    await settle(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await settle(tester);

    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is MemoryImage &&
            (w.image as MemoryImage).bytes.toString() == '[9, 8, 7]',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('My therapist opens its page, with no lock and no settings', (
    tester,
  ) async {
    await pumpApp(tester);
    await settle(tester);
    expect(find.text('Therapist'), findsNothing);

    await tester.tap(find.text('My therapist'));
    await settle(tester);

    expect(find.text('MY THERAPIST'), findsOneWidget);
    expect(find.text('(217) 555-0142'), findsOneWidget);
    expect(find.text("Today's plan"), findsNothing);
    expect(find.text('Clear all data'), findsNothing);
  });

  group('Streak badge', () {
    Future<void> finishDay(
      HandsDatabase db,
      int daysAgo, {
      String patientId = 'P-001',
      String sessionId = 's',
    }) async {
      final now = DateTime.now();
      var at = DateTime(now.year, now.month, now.day - daysAgo, 9);
      await db
          .into(db.sessions)
          .insertOnConflictUpdate(
            SessionRow(id: sessionId, patientId: patientId, startedAt: at),
          );
      for (final (level, trials) in [(2, 20), (2, 20), (3, 10)]) {
        await db
            .into(db.exerciseRuns)
            .insert(
              ExerciseRunsCompanion.insert(
                id: '$daysAgo-$level-${at.microsecondsSinceEpoch}-$trials',
                sessionId: sessionId,
                exercise: 'Balloon Touch',
                difficultyLevel: level,
                balloonCount: trials,
                areaWidth: 1000,
                areaHeight: 600,
                startedAt: at,
                endedAt: Value(at.add(const Duration(minutes: 2))),
                outcome: const Value(RunOutcome.completed),
              ),
            );
        at = at.add(const Duration(minutes: 5));
      }
    }

    testWidgets('is hidden at Streak 0', (tester) async {
      await pumpApp(tester);
      await settle(tester);

      expect(find.textContaining('-day streak'), findsNothing);
    });

    testWidgets('does not count another patient’s runs', (tester) async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await pairTablet(db);
      await db
          .into(db.patients)
          .insert(PatientRow(id: 'P-002', createdAt: DateTime.now()));
      await finishDay(db, 0, patientId: 'P-002', sessionId: 'other-session');
      await pumpApp(tester, db, const Size(1280, 800), true);
      await settle(tester);

      expect(find.textContaining('-day streak'), findsNothing);
    });

    testWidgets('shows the Streak when today is still in progress', (
      tester,
    ) async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await pairTablet(db);
      await finishDay(db, 1);
      await finishDay(db, 2);
      await pumpApp(tester, db, const Size(1280, 800), true);
      await settle(tester);

      expect(find.text('2-day streak'), findsOneWidget);
      expect(find.bySemanticsLabel('Streak: 2 days'), findsOneWidget);
    });

    testWidgets('says so when today advanced it', (tester) async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await pairTablet(db);
      await finishDay(db, 0);
      await finishDay(db, 1);
      await pumpApp(tester, db, const Size(1280, 800), true);
      await settle(tester);

      expect(find.text('2-day streak'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Streak: 2 days, up one today'),
        findsOneWidget,
      );
      final badge = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('2-day streak'),
              matching: find.byType(Container),
            )
            .first,
      );
      final look = badge.decoration! as BoxDecoration;
      expect(look.gradient, isNotNull);
      expect(look.boxShadow, isNotEmpty);
    });

    testWidgets('keeps 56 px targets at 1024 px wide with the badge', (
      tester,
    ) async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await pairTablet(db);
      await finishDay(db, 1);
      await pumpApp(tester, db, const Size(1024, 768), true);
      await settle(tester);

      for (final (text, type) in [
        ('My therapist', FilledButton),
        ('Evelyn', InkWell),
      ]) {
        final target = find.ancestor(
          of: find.text(text),
          matching: find.byType(type),
        );
        expect(tester.getSize(target.first).height, greaterThanOrEqualTo(56));
      }
      final badge = find.ancestor(
        of: find.text('1-day streak'),
        matching: find.byType(Container),
      );
      expect(tester.getSize(badge.first).height, lessThanOrEqualTo(60));
      expect(tester.getTopLeft(find.text('Evelyn')).dx, greaterThan(0));
    });

    testWidgets('turns to fire when a finished run completes the day', (
      tester,
    ) async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      // A one-balloon plan, so one real run finishes the day.
      final state = evelynState();
      await pumpApp(tester, db); // sets the tablet up; re-caches the default
      await db.cachePatientState((
        profile: state.profile,
        paired: true,
        planHistory: [
          (
            effectiveFrom: DateTime(2026, 10, 2, 9),
            plan: Plan(
              weekdays: {for (var d = 1; d <= 7; d++) d},
              items: [
                (
                  exercise: 'Balloon Touch',
                  difficultyLevel: 1,
                  trials: 1,
                  runs: 1,
                ),
              ],
            ),
          ),
        ],
        otNote: state.otNote,
        ot: state.ot,
        nextAppointment: state.nextAppointment,
      ));
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1, 9);
      await db
          .into(db.sessions)
          .insertOnConflictUpdate(
            SessionRow(id: 's', patientId: 'P-001', startedAt: yesterday),
          );
      await db
          .into(db.exerciseRuns)
          .insert(
            ExerciseRunsCompanion.insert(
              id: 'yesterday',
              sessionId: 's',
              exercise: 'Balloon Touch',
              difficultyLevel: 1,
              balloonCount: 1,
              areaWidth: 1000,
              areaHeight: 600,
              startedAt: yesterday,
              endedAt: Value(yesterday.add(const Duration(minutes: 2))),
              outcome: const Value(RunOutcome.completed),
            ),
          );
      final backend = tester.widget<HandsApp>(find.byType(HandsApp)).backend;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        HandsApp(database: db, backend: backend, patientId: await db.launch()),
      );
      await settle(tester);
      expect(find.bySemanticsLabel('Streak: 1 day'), findsOneWidget);

      // The hub now lists the Plan's run above the free setup: start that.
      await tapAndSettle(tester, find.text('Balloon Touch'));
      await tapAndSettle(tester, find.text('Start').first);
      await popBalloon(tester);
      await tapAndSettle(tester, find.text('Back to my exercises'));

      expect(find.text('2-day streak'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Streak: 2 days, up one today'),
        findsOneWidget,
      );
    });

    testWidgets('fits every tablet size, in both variants', (tester) async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await pairTablet(db);
      await finishDay(db, 1);
      await expectFitsTablets(
        tester,
        () => pumpApp(tester, db, const Size(1280, 800), true),
      );
      await finishDay(db, 0);
      await expectFitsTablets(
        tester,
        () => pumpApp(tester, db, const Size(1280, 800), true),
      );
    });
  });

  testWidgets('a long press on the logo clears all data in debug builds', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await settle(tester);
    expect(await db.cachedPatientState(), isNotNull);

    // Tests run in debug builds, where it is available.
    await tester.longPress(find.bySemanticsLabel('Carle Health'));
    await settle(tester);

    expect(await db.cachedPatientState(), isNull);
    expect(find.text('All data cleared'), findsOneWidget);
  });

  Future<HandsDatabase> pairAs(
    WidgetTester tester, {
    required String fullName,
    Uint8List? photo,
  }) async {
    final s = evelynState();
    final db = HandsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await db.cachePatientState((
      profile: PatientProfile(
        patientId: s.profile.patientId,
        fullName: fullName,
        birthday: s.profile.birthday,
        startDate: s.profile.startDate,
        photo: photo,
      ),
      paired: true,
      planHistory: s.planHistory,
      otNote: s.otNote,
      nextAppointment: s.nextAppointment,
      ot: s.ot,
    ));
    // pumpApp pairs the synthetic Evelyn, so launch again on this profile.
    await tester.pumpWidget(
      HandsApp(
        key: UniqueKey(),
        database: db,
        backend: tester.widget<HandsApp>(find.byType(HandsApp)).backend,
        patientId: s.profile.patientId,
      ),
    );
    await settle(tester);
    return db;
  }

  testWidgets('without a photo the chip shows the Patient\'s initials', (
    tester,
  ) async {
    await pairAs(tester, fullName: 'Evelyn Hart');

    expect(find.text('EH'), findsOneWidget);
    expect(find.text('Evelyn'), findsOneWidget);
  });

  testWidgets('a blank name leaves the chip without a name or initials', (
    tester,
  ) async {
    await pairAs(tester, fullName: '  ');

    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('My profile'), findsOneWidget);
    expect(find.text('My therapist'), findsOneWidget);
  });

  testWidgets('the header targets are at least 56 px tall', (tester) async {
    await pumpApp(tester);
    await settle(tester);

    expect(
      tester
          .getSize(
            find.ancestor(
              of: find.text('My therapist'),
              matching: find.byType(FilledButton),
            ),
          )
          .height,
      greaterThanOrEqualTo(56),
    );
    expect(
      tester
          .getSize(
            find.ancestor(
              of: find.text('Evelyn'),
              matching: find.byType(InkWell),
            ),
          )
          .height,
      greaterThanOrEqualTo(56),
    );
  });

  testWidgets('the Exercise cards ease in', (tester) async {
    await pumpApp(tester);

    expect(opacityOf(tester, find.text('New exercise')), lessThan(1));
    await settle(tester);
    expect(opacityOf(tester, find.text('New exercise')), 1);
  });

  testWidgets('the Exercise cards appear at once under reduce motion', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await pumpApp(tester);

    for (final card in ['Balloon Touch', 'Tracing', 'New exercise']) {
      expect(opacityOf(tester, find.text(card)), 1);
    }
  });

  testWidgets('Home fits every tablet size', (tester) async {
    await expectFitsTablets(tester, () => pumpApp(tester));
  });
}
