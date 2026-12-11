import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/ot_web/web_parts.dart';
import 'package:hands/profile/photo_source.dart';

import 'ot_web_test.dart' hide main;

class _Photos implements PhotoSource {
  @override
  Future<Uint8List?> takePhoto() async => null;

  @override
  Future<Uint8List?> chooseFromGallery() async => Uint8List.fromList([1, 2, 3]);
}

/// Tall, so the whole form is on screen to tap.
Future<void> open(WidgetTester tester, FakeCloudBackend backend) => pumpApp(
  tester,
  backend,
  at: '/patients/new',
  size: const Size(1440, 1800),
  photos: _Photos(),
);

Future<void> tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// Picks the 15th of the month the picker opens on, then OK.
Future<void> pickDay15(WidgetTester tester, String field) async {
  await tester.tap(find.bySemanticsLabel(field));
  await tester.pumpAndSettle();
  await tester.tap(find.text('15').last);
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> fillIn(WidgetTester tester, {String name = 'Ada Byron'}) async {
  await tester.enterText(find.byType(TextField).at(1), name);
  await pickDay15(tester, 'Birthday');
}

Future<void> submit(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(GradientButton, 'Add Patient'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Add Patient in the sidebar opens the form', (tester) async {
    await pumpApp(tester, three(), size: const Size(1440, 1800));
    await tester.tap(inSidebar(find.text('Add Patient')));
    await tester.pumpAndSettle();
    expect(location(tester), '/patients/new');
    expect(find.text('Patient details'), findsOneWidget);
    expect(find.textContaining('Starting Plan'), findsOneWidget);
  });

  testWidgets('required fields are checked before anything is saved', (
    tester,
  ) async {
    final backend = three();
    await open(tester, backend);
    await submit(tester);
    expect(find.text('Enter their full name.'), findsOneWidget);
    expect(find.text('Enter their birthday.'), findsOneWidget);
    expect(backend.patientsById, hasLength(3));
    expect(location(tester), '/patients/new');
  });

  testWidgets('a one-letter name is refused', (tester) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester, name: 'A');
    await submit(tester);
    expect(find.text('Enter their full name.'), findsOneWidget);
    expect(backend.patientsById, hasLength(3));
  });

  testWidgets('saving shows the Patient ID and PIN, and the sidebar lists '
      'the new Patient as NEW', (tester) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester);
    await submit(tester);
    final pin = backend.patientsById['P-004']!.setupPin;
    expect(location(tester), '/patients/P-004/added');
    expect(find.text('PATIENT ADDED'), findsOneWidget);
    expect(find.text('P-004'), findsOneWidget);
    expect(
      find.text('${pin.substring(0, 3)} ${pin.substring(3)}'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.ancestor(
          of: inSidebar(find.text('Ada Byron')),
          matching: find.byType(InkWell),
        ),
        matching: find.text('NEW'),
      ),
      findsOneWidget,
    );
    expect(inSidebar(find.text('Ada Byron')), findsOneWidget);
  });

  testWidgets('the starting Plan is saved with the Patient', (tester) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester);
    await submit(tester);
    final plan = backend.patientsById['P-004']!.planHistory.single.plan;
    expect(plan.weekdays, {1, 2, 3, 4, 5, 6, 7});
    expect(plan.items.single.difficultyLevel, 1);
    expect(plan.items.single.trials, 10);
    expect(find.textContaining('Starting Plan set'), findsOneWidget);
  });

  testWidgets('with the Plan switch off, no Plan is saved', (tester) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await submit(tester);
    expect(backend.patientsById['P-004']!.planHistory, isEmpty);
    expect(find.textContaining('· No Plan yet'), findsOneWidget);
  });

  testWidgets('a starting Plan with no Plan day blocks saving', (tester) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester);
    for (var d = 1; d <= 7; d++) {
      await tester.tap(find.byKey(ValueKey('day-$d')));
    }
    await tester.pumpAndSettle();
    await submit(tester);
    expect(find.text('Pick at least one Plan day.'), findsOneWidget);
    expect(backend.patientsById, hasLength(3));
  });

  testWidgets('the chosen photo is saved with the Patient', (tester) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester);
    await tap(tester, 'Choose file');
    await submit(tester);
    expect(backend.patientsById['P-004']!.profile.photo, [1, 2, 3]);
  });

  testWidgets('Set their Plan now opens the Plan tab, Go to Patient the Runs', (
    tester,
  ) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await submit(tester);
    await tap(tester, 'Set their Plan now');
    expect(location(tester), '/patients/P-004/plan');

    await tester.tap(inSidebar(find.text('Add Patient')));
    await tester.pumpAndSettle();
    await fillIn(tester, name: 'Bo Peep');
    await submit(tester);
    await tap(tester, 'Go to Patient');
    expect(location(tester), '/patients/P-005/runs');
  });

  testWidgets('Cancel goes back without saving', (tester) async {
    final backend = three();
    await open(tester, backend);
    await tap(tester, 'Cancel');
    expect(backend.patientsById, hasLength(3));
    expect(location(tester), isNot('/patients/new'));
  });

  testWidgets('leaving a typed-in form asks first', (tester) async {
    await open(tester, three());
    await fillIn(tester);
    await tester.tap(inSidebar(find.text('Evelyn Hart')));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tap(tester, 'Stay');
    expect(location(tester), '/patients/new');
  });
}
