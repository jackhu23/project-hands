import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:hands/database.dart';
import 'package:hands/models.dart';
import 'package:hands/theme.dart';
import 'package:hands/therapist/my_therapist_screen.dart';

import 'tablet_sizes.dart';
import 'test_app.dart';

/// Pairs a fresh database with the synthetic Patient, as [change] edits what
/// the OT set, and opens My therapist as if it were [now].
Future<void> pumpTherapist(
  WidgetTester tester, {
  PatientState Function(PatientState)? change,
  DateTime? now,
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = HandsDatabase(NativeDatabase.memory());
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });
  await db.cachePatientState(change?.call(evelynState()) ?? evelynState());
  await tester.pumpWidget(
    MaterialApp(
      theme: handsTheme,
      home: MyTherapistScreen(
        database: db,
        clock: () => now ?? DateTime(2026, 12, 10),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// Replaces the OT note and next appointment, which default to none.
PatientState Function(PatientState) edit({
  OtNote? note,
  DateTime? appointment,
}) =>
    (s) => (
      profile: s.profile,
      paired: s.paired,
      planHistory: s.planHistory,
      otNote: note,
      nextAppointment: appointment,
      ot: s.ot,
    );

void main() {
  testWidgets('shows the OT, the Clinic, the appointment and the note', (
    tester,
  ) async {
    await pumpTherapist(tester);

    expect(find.text('MY THERAPIST'), findsOneWidget);
    expect(find.text('Dana Whitfield'), findsWidgets);
    expect(find.text('OTR/L · Occupational therapist'), findsOneWidget);
    expect(find.text('Demo Hand Therapy Clinic, Urbana'), findsOneWidget);
    expect(find.text('(217) 555-0142'), findsOneWidget);
    expect(find.text('dana.whitfield@example.com'), findsOneWidget);
    expect(find.text('NEXT APPOINTMENT'), findsOneWidget);
    expect(find.text('Thursday, Dec 17'), findsOneWidget);
    expect(find.text('10:30 AM'), findsOneWidget);
    expect(find.text('FROM YOUR THERAPIST'), findsOneWidget);
    expect(find.text('Great progress this week!'), findsOneWidget);
    expect(find.text('Updated Dec 5'), findsOneWidget);
    expect(
      find.text('To change an appointment, please call the clinic.'),
      findsOneWidget,
    );
  });

  testWidgets('nothing on the page is editable or tappable but Back', (
    tester,
  ) async {
    await pumpTherapist(tester);

    expect(find.byType(EditableText), findsNothing);
    // The one InkWell is Back's own.
    expect(find.byType(InkWell), findsOneWidget);
    expect(find.byType(IconButton), findsOneWidget);
    expect(find.byTooltip('Back to home'), findsOneWidget);
  });

  testWidgets('a past appointment shows No upcoming appointment', (
    tester,
  ) async {
    await pumpTherapist(tester, now: DateTime(2026, 12, 17, 10, 31));

    expect(find.text('No upcoming appointment'), findsOneWidget);
    expect(
      find.text('Your therapist will add your next visit here.'),
      findsOneWidget,
    );
    expect(find.text('Thursday, Dec 17'), findsNothing);
  });

  testWidgets('no appointment and no note show their empty states', (
    tester,
  ) async {
    await pumpTherapist(tester, change: edit());

    expect(find.text('No upcoming appointment'), findsOneWidget);
    expect(find.text('No note from your therapist yet'), findsOneWidget);
    expect(find.text('Notes from Dana will show here.'), findsOneWidget);
    expect(find.textContaining('Updated'), findsNothing);
  });

  testWidgets('a blank note counts as no note', (tester) async {
    await pumpTherapist(
      tester,
      change: edit(note: (text: ' \n', updatedAt: DateTime(2026, 12, 5))),
    );

    expect(find.text('No note from your therapist yet'), findsOneWidget);
    expect(find.textContaining('Updated'), findsNothing);
  });

  testWidgets('an appointment saved in UTC shows in local time', (
    tester,
  ) async {
    final at = DateTime.utc(2026, 12, 17, 16, 30);
    await pumpTherapist(tester, change: edit(appointment: at));

    final local = at.toLocal();
    expect(find.text(DateFormat('EEEE, MMM d').format(local)), findsOneWidget);
    expect(find.text(DateFormat('h:mm a').format(local)), findsOneWidget);
  });

  testWidgets('skips contact rows and credentials the OT left empty', (
    tester,
  ) async {
    await pumpTherapist(
      tester,
      change: (s) => (
        profile: s.profile,
        paired: s.paired,
        planHistory: s.planHistory,
        otNote: s.otNote,
        nextAppointment: s.nextAppointment,
        ot: OtDetails(
          fullName: 'Dana Whitfield',
          credentials: '',
          phone: '',
          email: '',
          clinic: '',
        ),
      ),
    );

    expect(find.text('Occupational therapist'), findsOneWidget);
    expect(find.text('CONTACT'), findsNothing);
    expect(find.text('DW'), findsOneWidget);
  });

  testWidgets('a note saved in UTC shows its date in local time', (
    tester,
  ) async {
    // Late evening in Chicago is already the next day in UTC.
    final at = DateTime.utc(2026, 12, 6, 1);
    await pumpTherapist(
      tester,
      change: edit(note: (text: 'Hi', updatedAt: at)),
    );

    expect(
      find.text('Updated ${DateFormat('MMM d').format(at.toLocal())}'),
      findsOneWidget,
    );
  });

  testWidgets('nothing cached shows a neutral empty state, not an error', (
    tester,
  ) async {
    final db = HandsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: handsTheme,
        home: MyTherapistScreen(database: db),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byTooltip('Back to home'), findsOneWidget);
    expect(find.text('Nothing to show yet'), findsOneWidget);
    expect(find.text("Couldn't load this"), findsNothing);
  });

  testWidgets('a cache that fails to load still shows the header and Back', (
    tester,
  ) async {
    final db = _BrokenDatabase();
    addTearDown(db.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: handsTheme,
        home: MyTherapistScreen(database: db),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('MY THERAPIST'), findsOneWidget);
    expect(find.byTooltip('Back to home'), findsOneWidget);
    expect(find.text("Couldn't load this"), findsOneWidget);
  });

  testWidgets('fits every tablet size with a 280-character note', (
    tester,
  ) async {
    await expectFitsTablets(
      tester,
      () => pumpTherapist(
        tester,
        change: edit(
          note: (text: longNote, updatedAt: DateTime(2026, 12, 5)),
          appointment: DateTime(2026, 12, 17, 10, 30),
        ),
      ),
    );
  });

  testWidgets('fits every tablet size', (tester) async {
    await expectFitsTablets(tester, () => pumpTherapist(tester));
  });
}

/// A database whose cache can't be read.
class _BrokenDatabase extends HandsDatabase {
  _BrokenDatabase() : super(NativeDatabase.memory());

  @override
  Future<PatientState?> cachedPatientState() =>
      Future.error(StateError('unreadable'));
}
