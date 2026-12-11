import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/models.dart';
import 'package:hands/ot_web/web_parts.dart';
import 'package:hands/profile/photo_source.dart';

import 'ot_web_test.dart' show dana, inSidebar, patient, pumpApp, three;

class _Photos implements PhotoSource {
  @override
  Future<Uint8List?> takePhoto() async => null;

  @override
  Future<Uint8List?> chooseFromGallery() async => Uint8List.fromList([1, 2, 3]);
}

/// Fails the Patient list reload, as the network dropping after a save would.
class _FlakyReload extends FakeCloudBackend {
  _FlakyReload() : super(ot: dana, otPassword: 'demo-password');

  bool failReload = false;

  @override
  Future<List<PatientListRow>> patients() => failReload
      ? throw const CloudException(CloudFailure.offline)
      : super.patients();
}

Future<void> settle(WidgetTester tester) => tester.pumpAndSettle();

Future<void> tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await settle(tester);
}

/// Picks the 15th of the month the date picker opens on, then OK.
Future<void> pickDay15(WidgetTester tester, String field) async {
  await tester.tap(find.bySemanticsLabel(field));
  await settle(tester);
  await tester.tap(find.text('15').last);
  await tester.tap(find.text('OK'));
  await settle(tester);
}

/// Picks the 15th of next month, which is never in the past.
Future<void> pickNextMonth15(WidgetTester tester, String field) async {
  await tester.tap(find.bySemanticsLabel(field));
  await settle(tester);
  await tester.tap(find.byTooltip('Next month'));
  await settle(tester);
  await tester.tap(find.text('15').last);
  await tester.tap(find.text('OK'));
  await settle(tester);
}

/// Whether the picker field with this label has the keyboard focus.
bool focused(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.ancestor(
          of: find.bySemanticsLabel(label),
          matching: find.byType(PickerField),
        ),
        matching: find.byType(EditableText),
      ),
    )
    .focusNode
    .hasFocus;

void main() {
  group('Profile tab', () {
    testWidgets('Save changes sends the name, dates and photo to the fake', (
      tester,
    ) async {
      final backend = three();
      await pumpApp(
        tester,
        backend,
        at: '/patients/P-001/profile',
        photos: _Photos(),
      );

      await tester.enterText(
        find.bySemanticsLabel('Full name'),
        'Evelyn Hart-Jones',
      );
      await pickDay15(tester, 'Start date');
      await tap(tester, 'Upload new photo');
      await tap(tester, 'Save changes');

      final p = backend.patientsById['P-001']!.profile;
      expect(p.fullName, 'Evelyn Hart-Jones');
      expect(p.startDate.day, 15);
      expect(p.photo, [1, 2, 3]);
      // The sidebar follows the save.
      expect(inSidebar(find.text('Evelyn Hart-Jones')), findsOne);
    });

    testWidgets("a failed reload isn't reported as a failed save", (
      tester,
    ) async {
      final backend = _FlakyReload();
      backend.patientsById['P-001'] = FakePatient(
        patient('P-001', 'Evelyn Hart'),
        setupPin: '482913',
      );
      backend.signedIn = true;
      await pumpApp(tester, backend, at: '/patients/P-001/profile');

      backend.failReload = true;
      await tester.enterText(
        find.bySemanticsLabel('Full name'),
        'Evelyn Hart-Jones',
      );
      await tap(tester, 'Save changes');
      expect(
        backend.patientsById['P-001']!.profile.fullName,
        'Evelyn Hart-Jones',
      );
      expect(find.text('Saved.'), findsOne);

      await tap(tester, 'Reset PIN');
      await tester.tap(find.text('Reset PIN').last);
      await settle(tester);
      expect(find.text('New setup PIN'), findsOne);
      expect(find.textContaining("Couldn't"), findsNothing);
    });

    testWidgets('Enter and Space open a date picker from the keyboard', (
      tester,
    ) async {
      await pumpApp(tester, three(), at: '/patients/P-001/profile');
      // Tapping focuses the field; Cancel closes the picker it opened.
      await tester.tap(find.bySemanticsLabel('Birthday'));
      await settle(tester);
      await tap(tester, 'Cancel');
      for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
        expect(find.byType(DatePickerDialog), findsNothing);
        await tester.sendKeyEvent(key);
        await settle(tester);
        expect(find.byType(DatePickerDialog), findsOne);
        await tap(tester, 'Cancel');
      }
    });

    testWidgets('Tab goes straight from field to field', (tester) async {
      await pumpApp(tester, three(), at: '/patients/P-001/profile');
      // Tapping focuses Birthday; Cancel closes the picker it opened.
      await tester.tap(find.bySemanticsLabel('Birthday'));
      await settle(tester);
      await tap(tester, 'Cancel');
      expect(focused(tester, 'Birthday'), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focused(tester, 'Start date'), isTrue);
    });

    testWidgets('a field keeps its focus after OK in the picker', (
      tester,
    ) async {
      await pumpApp(tester, three(), at: '/patients/P-001/profile');
      await pickDay15(tester, 'Birthday');
      expect(focused(tester, 'Birthday'), isTrue);
    });

    testWidgets('Show reveals the PIN for 30 seconds', (tester) async {
      await pumpApp(tester, three(), at: '/patients/P-001/profile');
      expect(find.text('482913'), findsNothing);

      await tap(tester, 'Show');
      expect(find.text('482913'), findsOne);
      expect(find.text('Hide'), findsNothing);

      await tester.pump(const Duration(seconds: 29));
      expect(find.text('482913'), findsOne);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('482913'), findsNothing);
    });

    testWidgets('Reset PIN asks first, then shows the new PIN once', (
      tester,
    ) async {
      final backend = three()..pairedPatientId = 'P-001';
      await pumpApp(tester, backend, at: '/patients/P-001/profile');

      await tap(tester, 'Reset PIN');
      expect(find.text('This un-pairs their current tablet.'), findsOne);
      await tap(tester, 'Cancel');
      expect(backend.patientsById['P-001']!.setupPin, '482913');

      await tap(tester, 'Reset PIN');
      await tester.tap(find.text('Reset PIN').last);
      await settle(tester);
      final pin = backend.patientsById['P-001']!.setupPin;
      expect(pin, isNot('482913'));
      expect(find.text('P-001\n$pin'), findsOne);
      expect(backend.pairedPatientId, isNull);

      await tap(tester, 'Done');
      expect(find.text('New setup PIN'), findsNothing);
      expect(find.textContaining(pin), findsNothing);
      expect(find.text('Not paired'), findsWidgets);
    });
  });

  group('Note & appointment tab', () {
    testWidgets('Save note reaches the fake and the preview follows typing', (
      tester,
    ) async {
      final backend = three();
      await pumpApp(tester, backend, at: '/patients/P-001/note');

      await tester.enterText(find.bySemanticsLabel('Note'), 'Great week!');
      await tester.pump();
      expect(find.text('Great week!'), findsNWidgets(2));
      expect(find.text('11 / 280'), findsOne);

      await tap(tester, 'Save note');
      expect(backend.patientsById['P-001']!.otNote?.text, 'Great week!');
    });

    testWidgets("a note over 280 characters can't be saved", (tester) async {
      final backend = three();
      await pumpApp(tester, backend, at: '/patients/P-001/note');

      await tester.enterText(find.bySemanticsLabel('Note'), 'x' * 281);
      await tester.pump();
      expect(find.text('281 / 280'), findsOne);
      await tester.tap(find.text('Save note'));
      await settle(tester);
      expect(backend.patientsById['P-001']!.otNote, isNull);

      await tester.enterText(find.bySemanticsLabel('Note'), 'x' * 280);
      await tester.pump();
      await tap(tester, 'Save note');
      expect(backend.patientsById['P-001']!.otNote?.text, 'x' * 280);
    });

    testWidgets('trailing spaces do not count toward the 280', (tester) async {
      final backend = three();
      await pumpApp(tester, backend, at: '/patients/P-001/note');

      await tester.enterText(find.bySemanticsLabel('Note'), '${'x' * 280}   ');
      await tester.pump();
      expect(find.text('280 / 280'), findsOne);
      await tap(tester, 'Save note');
      expect(backend.patientsById['P-001']!.otNote?.text, 'x' * 280);
    });

    testWidgets('an appointment saves, previews, and Clear saves none', (
      tester,
    ) async {
      final backend = three();
      await pumpApp(tester, backend, at: '/patients/P-001/note');
      expect(find.text('No upcoming appointment'), findsOne);

      await pickNextMonth15(tester, 'Date');
      await tester.tap(find.bySemanticsLabel('Time'));
      await settle(tester);
      await tap(tester, 'OK');
      expect(find.text('9:00 AM'), findsWidgets);
      expect(find.text('No upcoming appointment'), findsNothing);

      await tap(tester, 'Save appointment');
      final at = backend.patientsById['P-001']!.nextAppointment!;
      expect((at.day, at.hour, at.minute), (15, 9, 0));

      await tap(tester, 'Clear appointment');
      expect(backend.patientsById['P-001']!.nextAppointment, isNull);
      expect(find.text('No upcoming appointment'), findsOne);
    });

    testWidgets("an appointment earlier today can't be saved", (tester) async {
      final backend = three();
      await pumpApp(tester, backend, at: '/patients/P-001/note');

      // Today, at 12:00 AM.
      await tester.tap(find.bySemanticsLabel('Date'));
      await settle(tester);
      await tap(tester, 'OK');
      await tester.tap(find.bySemanticsLabel('Time'));
      await settle(tester);
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await settle(tester);
      final fields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), '12');
      await tester.enterText(fields.at(1), '00');
      await tap(tester, 'AM');
      await tap(tester, 'OK');

      expect(find.text('Pick a time in the future.'), findsOne);
      await tester.ensureVisible(find.text('Save appointment'));
      await tap(tester, 'Save appointment');
      expect(backend.patientsById['P-001']!.nextAppointment, isNull);
    });

    testWidgets('a saved appointment that has passed can still be changed', (
      tester,
    ) async {
      final backend = three();
      backend.patientsById['P-001']!.nextAppointment = DateTime.now().subtract(
        const Duration(days: 2),
      );
      await pumpApp(tester, backend, at: '/patients/P-001/note');

      await tester.tap(find.bySemanticsLabel('Date'));
      await settle(tester);
      expect(find.byType(DatePickerDialog), findsOne);
      expect(tester.takeException(), isNull);
      await tap(tester, 'Cancel');
      // Nothing changed yet, so no warning.
      expect(find.text('Pick a time in the future.'), findsNothing);
    });

    testWidgets('a failed load says so and Try again reloads', (tester) async {
      final backend = three();
      backend.patientsById['P-001']!.otNote = (
        text: 'Keep going',
        updatedAt: DateTime(2026, 12, 5),
      );
      await pumpApp(tester, backend, at: '/patients/P-001/profile');
      backend.failNext = CloudFailure.offline;
      await tap(tester, 'Note & appointment');
      expect(find.text("Couldn't load this"), findsOne);

      await tap(tester, 'Try again');
      expect(find.text('Last updated Dec 5'), findsOne);
    });
  });
}
