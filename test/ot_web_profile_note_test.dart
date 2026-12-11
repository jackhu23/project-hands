import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/profile/photo_source.dart';

import 'ot_web_test.dart' show pumpApp, three;

class _Photos implements PhotoSource {
  @override
  Future<Uint8List?> takePhoto() async => null;

  @override
  Future<Uint8List?> chooseFromGallery() async => Uint8List.fromList([1, 2, 3]);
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
      // The header follows the save.
      expect(find.text('Evelyn Hart-Jones'), findsWidgets);
    });

    testWidgets('Show reveals the PIN for 30 seconds', (tester) async {
      await pumpApp(tester, three(), at: '/patients/P-001/profile');
      expect(find.text('482913'), findsNothing);

      await tap(tester, 'Show');
      expect(find.text('482913'), findsOne);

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
      expect(find.text(pin), findsNothing);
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

    testWidgets('an appointment saves, previews, and Clear saves none', (
      tester,
    ) async {
      final backend = three();
      await pumpApp(tester, backend, at: '/patients/P-001/note');
      expect(find.text('No upcoming appointment'), findsOne);

      await pickDay15(tester, 'Date');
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
