import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/models.dart';
import 'package:hands/ot_web/web_parts.dart';
import 'package:hands/profile/photo_source.dart';

import 'ot_web_test.dart' hide main;

class _Photos implements PhotoSource {
  @override
  Future<Uint8List?> takePhoto() async => null;

  @override
  Future<Uint8List?> chooseFromGallery() async => Uint8List.fromList([1, 2, 3]);
}

/// Fails the Patient list reload, as the network dropping after a save would.
class _FlakyReload extends FakeCloudBackend {
  _FlakyReload() : super(ot: dana, otPassword: 'demo-password') {
    for (final id in ['P-001', 'P-002', 'P-003']) {
      patientsById[id] = FakePatient(patient(id, 'Patient $id'), setupPin: '1');
    }
    signedIn = true;
  }

  bool failReload = false;

  @override
  Future<List<PatientListRow>> patients() => failReload
      ? throw const CloudException(CloudFailure.offline)
      : super.patients();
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

Future<void> typeName(WidgetTester tester, String name) =>
    tester.enterText(find.bySemanticsLabel('Full name'), name);

Future<void> fillIn(WidgetTester tester, {String name = 'Ada Byron'}) async {
  await typeName(tester, name);
  await pickDay15(tester, 'Birthday');
}

Future<void> submit(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(GradientButton, 'Add Patient'));
  await tester.pumpAndSettle();
}

/// Whether the field with this label has the keyboard focus.
bool focused(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.ancestor(
          of: find.bySemanticsLabel(label),
          matching: find.byType(WebField),
        ),
        matching: find.byType(EditableText),
      ),
    )
    .focusNode
    .hasFocus;

/// The sidebar row of this Patient.
Finder row(String name) => find.ancestor(
  of: inSidebar(find.text(name)),
  matching: find.byType(InkWell),
);

void main() {
  testWidgets('Add Patient in the sidebar opens the form', (tester) async {
    await pumpApp(tester, three(), size: const Size(1440, 1800));
    await tester.tap(inSidebar(find.text('Add Patient')));
    await tester.pumpAndSettle();
    expect(location(tester), '/patients/new');
    expect(find.text('Patient details'), findsOneWidget);
    expect(find.textContaining('Starting Plan'), findsOneWidget);
  });

  testWidgets('required fields are marked and checked before saving', (
    tester,
  ) async {
    final backend = three();
    await open(tester, backend);
    expect(find.text('Full name *'), findsOneWidget);
    expect(find.text('Birthday *'), findsOneWidget);
    expect(find.text('Start date'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    for (final label in ['Full name', 'Birthday']) {
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(label))
            .getSemanticsData()
            .flagsCollection
            .isRequired,
        Tristate.isTrue,
        reason: label,
      );
    }
    semantics.dispose();
    await submit(tester);
    expect(find.text('Enter their full name.'), findsOneWidget);
    expect(find.text('Enter their birthday.'), findsOneWidget);
    expect(backend.patientsById, hasLength(3));
    expect(location(tester), '/patients/new');
  });

  testWidgets('a one-letter name and a name over 80 letters are refused', (
    tester,
  ) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester, name: 'A');
    await submit(tester);
    expect(find.text('Enter their full name.'), findsOneWidget);
    await typeName(tester, 'A' * 81);
    await submit(tester);
    expect(
      find.text('Full name can be at most 80 characters.'),
      findsOneWidget,
    );
    expect(backend.patientsById, hasLength(3));
  });

  testWidgets('focus moves to the first field with an error', (tester) async {
    await open(tester, three());
    await submit(tester);
    expect(focused(tester, 'Full name'), isTrue);

    await typeName(tester, 'Ada Byron');
    await submit(tester);
    expect(focused(tester, 'Birthday'), isTrue);
  });

  testWidgets('the date pickers stop at yesterday and a year from today', (
    tester,
  ) async {
    await open(tester, three());
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    await tester.tap(find.bySemanticsLabel('Birthday'));
    await tester.pumpAndSettle();
    final birthday = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(birthday.lastDate, DateTime(today.year, today.month, today.day - 1));
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Start date'));
    await tester.pumpAndSettle();
    final start = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(start.initialDate, today);
    expect(start.lastDate, DateTime(today.year + 1, today.month, today.day));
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
    expect(find.text('P-004'), findsWidgets);
    expect(
      find.text('${pin.substring(0, 3)} ${pin.substring(3)}'),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row('Ada Byron'), matching: find.text('NEW')),
      findsOneWidget,
    );
    // The illustration of the tablet's setup screen is part of the page.
    expect(find.text('Set up this\ntablet'), findsOneWidget);
  });

  testWidgets('a new Patient goes to the top of the sidebar, ahead of '
      'Patients that sort first by name', (tester) async {
    await open(tester, three());
    await fillIn(tester, name: 'Zed Zane');
    await submit(tester);
    expect(
      tester.getTopLeft(inSidebar(find.text('Zed Zane'))).dy,
      lessThan(tester.getTopLeft(inSidebar(find.text('Evelyn Hart'))).dy),
    );
  });

  testWidgets('NEW is gone once the tablet pairs; Not paired yet is for any '
      'unpaired Patient', (tester) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester, name: 'Zed Zane');
    await submit(tester);
    // Evelyn was never added here, but isn't paired either.
    expect(
      find.descendant(of: row('Evelyn Hart'), matching: find.text('NEW')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: row('Evelyn Hart'),
        matching: find.textContaining('Not paired yet'),
      ),
      findsOneWidget,
    );

    backend.pairedPatientId = 'P-004';
    await tap(tester, 'Add another Patient');
    await fillIn(tester, name: 'Yan Young');
    await submit(tester);
    expect(inSidebar(find.text('NEW')), findsOneWidget);
    expect(
      find.descendant(
        of: row('Zed Zane'),
        matching: find.textContaining('Not paired yet'),
      ),
      findsNothing,
    );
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
    expect(find.text('×1 run · every day'), findsOneWidget);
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

  testWidgets('a starting Plan with no Plan day blocks saving, and focus '
      'goes to its message', (tester) async {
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
    final focus = FocusManager.instance.primaryFocus!;
    expect(
      find.descendant(
        of: find.byWidgetPredicate((w) => w is Focus && w.focusNode == focus),
        matching: find.text('Pick at least one Plan day.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a failed save says so, creates nothing, and keeps the form', (
    tester,
  ) async {
    final backend = three();
    await open(tester, backend);
    await fillIn(tester);
    backend.failNext = CloudFailure.offline;
    await submit(tester);
    expect(find.textContaining("Couldn't save"), findsOneWidget);
    expect(backend.patientsById, hasLength(3));
    expect(location(tester), '/patients/new');

    // Trying again works, with one Patient made.
    await submit(tester);
    expect(location(tester), '/patients/P-004/added');
    expect(backend.patientsById, hasLength(4));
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

  testWidgets('Add another Patient opens an empty form', (tester) async {
    await open(tester, three());
    await fillIn(tester);
    await submit(tester);
    await tap(tester, 'Add another Patient');
    expect(location(tester), '/patients/new');
    expect(find.text('Patient details'), findsOneWidget);
    expect(find.text('First and last name'), findsOneWidget);
  });

  testWidgets('the PIN still shows when reloading the Patient list fails', (
    tester,
  ) async {
    final backend = _FlakyReload();
    await open(tester, backend);
    await fillIn(tester);
    backend.failReload = true;
    await submit(tester);
    final pin = backend.patientsById['P-004']!.setupPin;
    expect(location(tester), '/patients/P-004/added');
    expect(find.text('P-004'), findsWidgets);
    expect(
      find.text('${pin.substring(0, 3)} ${pin.substring(3)}'),
      findsOneWidget,
    );
  });

  testWidgets('a reload or a link to Patient added shows no PIN', (
    tester,
  ) async {
    await pumpApp(tester, three(), at: '/patients/P-001/added');
    expect(find.text('PATIENT ADDED'), findsOneWidget);
    expect(find.text('482 913'), findsNothing);
    expect(find.text('••• •••'), findsOneWidget);
    expect(find.textContaining('Reset PIN'), findsOneWidget);
  });

  testWidgets('typing a name is enough for leaving to ask first', (
    tester,
  ) async {
    await open(tester, three());
    await typeName(tester, 'Ada');
    await tester.tap(inSidebar(find.text('Evelyn Hart')));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tap(tester, 'Stay');
    expect(location(tester), '/patients/new');
  });

  testWidgets(
    'a typed name and the leave guard survive a resize across 1200 px',
    (tester) async {
      await open(tester, three());
      await typeName(tester, 'Ada');

      for (final width in [1100.0, 768.0, 1440.0]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpAndSettle();
        expect(find.text('Ada'), findsOneWidget, reason: '$width');
      }
      await tester.tap(inSidebar(find.text('Evelyn Hart')));
      await tester.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsOneWidget);
    },
  );

  testWidgets('Cancel goes back without saving', (tester) async {
    final backend = three();
    await open(tester, backend);
    await tap(tester, 'Cancel');
    expect(backend.patientsById, hasLength(3));
    expect(location(tester), isNot('/patients/new'));
  });
}
