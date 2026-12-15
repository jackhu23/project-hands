import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/models.dart';
import 'package:hands/ot_web/web_parts.dart';

import 'ot_web_test.dart' hide main;

PlanItem item(int level, int trials, {int runs = 1}) => (
  exercise: 'Balloon Touch',
  difficultyLevel: level,
  trials: trials,
  runs: runs,
);

/// Evelyn with a saved Plan of two lines, every day.
FakeCloudBackend withPlan([List<PlanItem>? items]) {
  final backend = three();
  backend.patientsById['P-001']!.planHistory.add((
    effectiveFrom: DateTime(2026, 10, 2),
    plan: Plan(
      weekdays: {1, 2, 3, 4, 5, 6, 7},
      items: items ?? [item(2, 20, runs: 2), item(3, 10)],
    ),
  ));
  return backend;
}

List<PlanVersion> history(FakeCloudBackend b) =>
    b.patientsById['P-001']!.planHistory;

/// Taller than usual, so the save bar is on screen to tap.
Future<void> open(WidgetTester tester, FakeCloudBackend backend) => pumpApp(
  tester,
  backend,
  at: '/patients/P-001/plan',
  size: const Size(1440, 1400),
);

Future<void> tapKey(WidgetTester tester, String key, {int at = 0}) async {
  await tester.tap(find.byKey(ValueKey(key)).at(at));
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text('Save Plan'));
  await tester.pumpAndSettle();
}

Future<void> altArrow(WidgetTester tester, LogicalKeyboardKey arrow) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.alt);
  await tester.sendKeyEvent(arrow);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.alt);
  await tester.pumpAndSettle();
}

bool? saveEnabled(WidgetTester tester) =>
    tester.widget<GradientButton>(find.byType(GradientButton)).onPressed !=
    null;

/// A fake whose Plan saves finish only when [gate] completes.
class _SlowSave extends FakeCloudBackend {
  _SlowSave() : super(ot: dana, otPassword: 'demo-password');

  final gate = Completer<void>();

  @override
  Future<void> setPlan(String patientId, Plan plan) async {
    await gate.future;
    return super.setPlan(patientId, plan);
  }
}

void main() {
  const url = '/patients/P-001/plan';

  testWidgets('no Plan shows the empty state, and an item can be added', (
    tester,
  ) async {
    final backend = three();
    await open(tester, backend);
    expect(find.text('No Plan yet. Add the first Plan item.'), findsOneWidget);
    expect(find.text('Save Plan'), findsNothing);

    await tester.tap(find.text('Add Plan item'));
    await tester.pumpAndSettle();
    expect(find.text('No Plan yet. Add the first Plan item.'), findsNothing);
    expect(find.text('Unsaved changes'), findsOneWidget);

    await save(tester);
    expect(history(backend), hasLength(1));
    expect(history(backend).single.plan.items, [item(2, 10)]);
    expect(history(backend).single.plan.weekdays, hasLength(7));
  });

  testWidgets("shows the saved Plan and a preview of Today's plan", (
    tester,
  ) async {
    await open(tester, withPlan());
    expect(find.byKey(const ValueKey('trials')), findsNWidgets(2));
    expect(find.text('×2'), findsOneWidget);
    expect(find.text('Save Plan'), findsNothing);
    expect(find.text('Plan days: every day'), findsOneWidget);
    expect(find.text("PREVIEW · EVELYN'S TABLET"), findsOneWidget);
    // Each run is its own row: 2 + 1.
    expect(find.textContaining('Balloon Touch · Level'), findsNWidgets(3));
  });

  testWidgets('saving adds a Plan version and leaves the old one alone', (
    tester,
  ) async {
    final backend = withPlan();
    final before = history(backend).single;
    await open(tester, backend);

    await tapKey(tester, 'level-4');
    await tapKey(tester, 'runs-plus', at: 1);
    await tapKey(tester, 'day-6');
    await tapKey(tester, 'day-7');
    expect(find.text('Plan days: Mon, Tue, Wed, Thu, Fri'), findsOneWidget);
    await save(tester);

    expect(history(backend), hasLength(2));
    expect(history(backend).first, before);
    expect(history(backend).last.plan.items, [
      item(4, 20, runs: 2),
      item(3, 10, runs: 2),
    ]);
    expect(history(backend).last.plan.weekdays, {1, 2, 3, 4, 5});
    expect(find.text('Plan saved'), findsOneWidget);
    expect(find.text('Save Plan'), findsNothing);
  });

  testWidgets('Discard puts the saved Plan back', (tester) async {
    final backend = withPlan();
    await open(tester, backend);
    await tapKey(tester, 'remove');
    expect(find.byKey(const ValueKey('trials')), findsOneWidget);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('trials')), findsNWidgets(2));
    expect(find.text('Save Plan'), findsNothing);
    expect(history(backend), hasLength(1));
  });

  testWidgets('a failed save says so and keeps the edits', (tester) async {
    final backend = withPlan();
    await open(tester, backend);
    await tapKey(tester, 'remove');
    backend.failNext = CloudFailure.offline;
    await save(tester);
    expect(find.textContaining("Couldn't save"), findsOneWidget);
    expect(find.byKey(const ValueKey('trials')), findsOneWidget);
    expect(history(backend), hasLength(1));
  });

  group('reorder', () {
    testWidgets('Alt+Down and Alt+Up move the item the cursor is in', (
      tester,
    ) async {
      final backend = withPlan();
      await open(tester, backend);
      await tester.tap(find.byKey(const ValueKey('trials')).first);
      await altArrow(tester, LogicalKeyboardKey.arrowDown);
      await save(tester);
      expect(history(backend).last.plan.items, [
        item(3, 10),
        item(2, 20, runs: 2),
      ]);

      await tester.tap(find.byKey(const ValueKey('trials')).last);
      await altArrow(tester, LogicalKeyboardKey.arrowUp);
      await save(tester);
      expect(history(backend).last.plan.items, [
        item(2, 20, runs: 2),
        item(3, 10),
      ]);
    });

    testWidgets('dragging the grip moves the item', (tester) async {
      final backend = withPlan();
      await open(tester, backend);
      final drag = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('grip')).first),
      );
      for (var n = 0; n < 12; n++) {
        await drag.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await drag.up();
      await tester.pumpAndSettle();
      await save(tester);
      expect(history(backend).last.plan.items, [
        item(3, 10),
        item(2, 20, runs: 2),
      ]);
    });
  });

  group('invalid values', () {
    testWidgets('Trials 0 or empty cannot be saved', (tester) async {
      final backend = withPlan();
      await open(tester, backend);
      for (final text in ['0', '']) {
        await tester.enterText(
          find.byKey(const ValueKey('trials')).first,
          text,
        );
        await tester.pumpAndSettle();
        expect(saveEnabled(tester), isFalse, reason: 'Trials "$text"');
      }
      await tester.enterText(find.byKey(const ValueKey('trials')).first, '5');
      await tester.pumpAndSettle();
      await save(tester);
      expect(history(backend).last.plan.items.first.trials, 5);
    });

    testWidgets('a Level outside 1 to 4 cannot be saved until fixed', (
      tester,
    ) async {
      final backend = withPlan([item(5, 10)]);
      await open(tester, backend);
      await tapKey(tester, 'runs-plus');
      expect(saveEnabled(tester), isFalse);
      await tapKey(tester, 'level-3');
      await save(tester);
      expect(history(backend).last.plan.items, [item(3, 10, runs: 2)]);
    });
  });

  testWidgets('an item can be added after another was removed', (tester) async {
    await open(tester, withPlan());
    await tapKey(tester, 'remove');
    await tester.tap(find.text('Add Plan item'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('trials')), findsNWidgets(2));
  });

  testWidgets('an edit made while saving still asks before leaving', (
    tester,
  ) async {
    final backend = _SlowSave()
      ..signedIn = true
      ..patientsById['P-001'] = FakePatient(
        patient('P-001', 'Evelyn Hart'),
        setupPin: '482913',
      );
    await open(tester, backend);
    await tester.tap(find.text('Add Plan item'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Plan'));
    await tester.pump();
    await tapKey(tester, 'day-7');
    backend.gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Save Plan'), findsOneWidget);

    await tester.tap(find.text('Runs'));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
  });

  group('limits', () {
    testWidgets('Trials stop at 30 and runs at 5', (tester) async {
      final backend = withPlan([item(2, 20)]);
      await open(tester, backend);
      await tester.enterText(find.byKey(const ValueKey('trials')), '31');
      await tester.pumpAndSettle();
      expect(saveEnabled(tester), isFalse);
      await tester.enterText(find.byKey(const ValueKey('trials')), '30');
      await tester.pumpAndSettle();
      expect(saveEnabled(tester), isTrue);

      for (var n = 0; n < 6; n++) {
        await tester.tap(find.byKey(const ValueKey('runs-plus')));
        await tester.pumpAndSettle();
      }
      expect(find.text('×5'), findsOneWidget);
      await save(tester);
      expect(history(backend).last.plan.items, [item(2, 30, runs: 5)]);
    });

    testWidgets('a Plan with no Plan days cannot be saved', (tester) async {
      await open(tester, withPlan());
      for (var d = 1; d <= 7; d++) {
        await tapKey(tester, 'day-$d');
      }
      expect(saveEnabled(tester), isFalse);
      await tapKey(tester, 'day-3');
      expect(saveEnabled(tester), isTrue);
    });
  });

  testWidgets('saving updates the Plan count in the header', (tester) async {
    await open(tester, withPlan());
    Finder pill(String n) => find.byWidgetPredicate(
      (w) =>
          w is Text &&
          w.data == n &&
          w.style?.fontSize == 12 &&
          w.style?.letterSpacing == null,
    );
    expect(pill('3'), findsOneWidget);
    await tapKey(tester, 'remove');
    await save(tester);
    expect(pill('1'), findsOneWidget);
    expect(pill('3'), findsNothing);
  });

  group('leaving with unsaved changes', () {
    testWidgets('links to the same page do not ask, or disarm the guard', (
      tester,
    ) async {
      await open(tester, withPlan());
      await tapKey(tester, 'remove');
      for (final link in ['Plan', 'Edit Plan']) {
        await tester.tap(find.text(link));
        await tester.pumpAndSettle();
        expect(find.text('Leave without saving?'), findsNothing, reason: link);
      }

      await tester.tap(find.text('Runs'));
      await tester.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsOneWidget);
    });

    testWidgets('asks first; Stay keeps the edits, Leave drops them', (
      tester,
    ) async {
      await open(tester, withPlan());
      await tapKey(tester, 'remove');

      await tester.tap(find.text('Runs'));
      await tester.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsOneWidget);
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
      expect(location(tester), url);
      expect(find.byKey(const ValueKey('trials')), findsOneWidget);

      await tester.tap(find.text('Runs'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(location(tester), '/patients/P-001/runs');

      // The edits are gone, and nothing asks any more.
      await tester.tap(find.text('Plan'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('trials')), findsNWidgets(2));
      await tester.tap(find.text('Runs'));
      await tester.pumpAndSettle();
      expect(location(tester), '/patients/P-001/runs');
    });

    testWidgets('does not ask once saved, or when nothing changed', (
      tester,
    ) async {
      await open(tester, withPlan());
      await tester.tap(find.text('Runs'));
      await tester.pumpAndSettle();
      expect(location(tester), '/patients/P-001/runs');

      await tester.tap(find.text('Plan'));
      await tester.pumpAndSettle();
      await tapKey(tester, 'remove');
      await save(tester);
      await tester.tap(find.text('Runs'));
      await tester.pumpAndSettle();
      expect(location(tester), '/patients/P-001/runs');
    });
  });
}
