import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/main.dart';
import 'package:hands/models.dart';
import 'package:hands/pairing/pairing_screen.dart';
import 'package:hands/pairing/unpair_dialog.dart';
import 'package:hands/widgets/number_pad.dart';

import 'fake_cloud_backend_test.dart' show dana, endedRun, evelyn;
import 'tablet_sizes.dart';
import 'test_app.dart';

/// A fake that can't take uploads, as when the network drops mid-way.
class _NoUploadBackend extends FakeCloudBackend {
  _NoUploadBackend() : super(ot: dana, otPassword: 'demo-password');

  @override
  Future<void> uploadRun(RecordedRun run) =>
      throw const CloudException(CloudFailure.denied);
}

FakeCloudBackend unpairedFake([FakeCloudBackend? fake]) =>
    (fake ?? FakeCloudBackend(ot: dana, otPassword: 'demo-password'))
      ..patientsById['P-001'] = FakePatient(evelyn, setupPin: '482913');

/// Stores [run] on the tablet as if recorded there.
Future<void> record(HandsDatabase db, RecordedRun run) async {
  await db.into(db.sessions).insert(run.session);
  await db.into(db.exerciseRuns).insert(run.run);
  for (final t in run.trials) {
    await db.into(db.trials).insert(t);
  }
  for (final a in run.actions) {
    await db.into(db.actions).insert(a);
  }
  for (final s in run.touchSamples) {
    await db.into(db.touchSamples).insert(s);
  }
}

Future<HandsDatabase> pumpLaunch(
  WidgetTester tester,
  FakeCloudBackend backend, {
  HandsDatabase? database,
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = database ?? HandsDatabase(NativeDatabase.memory());
  if (database == null) addTearDown(db.close);
  await tester.pumpWidget(await HandsApp.launch(db, backend));
  await tester.pump();
  return db;
}

Future<void> key(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(
      find.descendant(of: find.byType(NumberPad), matching: find.text(d)),
    );
    await tester.pump();
  }
}

Future<void> enter(WidgetTester tester, String id, String pin) async {
  await key(tester, id);
  await tester.tap(find.bySemanticsLabel(RegExp('^Setup PIN, ')));
  await tester.pump();
  await key(tester, pin);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Opens the Un-pair dialog from a stand-in for the Patient profile.
Future<void> pumpUnpair(
  WidgetTester tester,
  HandsDatabase db,
  FakeCloudBackend backend,
) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showUnpairDialog(
            context,
            database: db,
            backend: backend,
            patient: evelyn,
          ),
          child: const Text('Un-pair this tablet'),
        ),
      ),
    ),
  );
  await tapText(tester, 'Un-pair this tablet');
}

void main() {
  testWidgets('an unpaired tablet opens on Pairing, not Home', (tester) async {
    await pumpLaunch(tester, unpairedFake());

    expect(find.text('Set up this tablet'), findsWidgets);
    expect(find.text("Today's plan"), findsNothing);
  });

  testWidgets('Continue waits for a Patient ID and six PIN digits', (
    tester,
  ) async {
    await pumpLaunch(tester, unpairedFake());
    FilledButton continueButton() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continue'),
    );

    expect(continueButton().onPressed, isNull);
    await enter(tester, '1', '48291');
    expect(continueButton().onPressed, isNull);
    await key(tester, '3');
    expect(continueButton().onPressed, isNotNull);
  });

  testWidgets('a wrong PIN shows the error and keeps the Patient ID', (
    tester,
  ) async {
    await pumpLaunch(tester, unpairedFake());

    await enter(tester, '001', '000000');
    await tapText(tester, 'Continue');

    expect(find.textContaining("don't match"), findsOneWidget);
    expect(find.text('Evelyn Hart (P-001)?'), findsNothing);
    expect(find.text('001'), findsOneWidget);
  });

  testWidgets('being offline says so', (tester) async {
    final backend = unpairedFake()..offline = true;
    await pumpLaunch(tester, backend);

    await enter(tester, '1', '482913');
    await tapText(tester, 'Continue');

    expect(find.textContaining("Can't reach the clinic"), findsOneWidget);
  });

  testWidgets('a right PIN confirms the Patient, then Pair opens Home', (
    tester,
  ) async {
    final backend = unpairedFake();
    final db = await pumpLaunch(tester, backend);

    await enter(tester, '1', '482913');
    await tapText(tester, 'Continue');
    expect(find.text('Evelyn Hart (P-001)?'), findsOneWidget);
    expect(backend.pairedPatientId, isNull);

    await tapText(tester, 'Pair');
    await tester.pump(const Duration(seconds: 2));

    expect(backend.pairedPatientId, 'P-001');
    expect(await db.launch(), 'P-001');
    expect(find.text('Patient P-001'), findsOneWidget);
  });

  testWidgets('going back from the confirmation returns to step 1', (
    tester,
  ) async {
    await pumpLaunch(tester, unpairedFake());
    await enter(tester, '1', '482913');
    await tapText(tester, 'Continue');

    await tapText(tester, 'Not Evelyn? Go back');

    expect(find.text('Enter the Patient\'s details'), findsOneWidget);
  });

  testWidgets('Pairing fits every tablet size', (tester) async {
    await expectFitsTablets(tester, () async {
      await pumpLaunch(tester, unpairedFake());
    });
  });

  testWidgets('a session ended by the OT lands on Pairing and keeps runs', (
    tester,
  ) async {
    final db = HandsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await pairTablet(db);
    await record(db, endedRun('r1'));
    // The OT reset the PIN, so the backend no longer has this tablet paired.
    final backend = unpairedFake();

    await pumpLaunch(tester, backend, database: db);

    expect(
      find.text('This tablet was un-paired by your therapist'),
      findsOneWidget,
    );
    expect(find.textContaining("1 run hasn't been sent yet"), findsOneWidget);
    expect(find.text("Today's plan"), findsNothing);
    expect(await db.runs(), hasLength(1));
  });

  group('Un-pair', () {
    Future<(HandsDatabase, FakeCloudBackend)> setUp(
      WidgetTester tester, {
      FakeCloudBackend? fake,
    }) async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await pairTablet(db);
      await record(db, endedRun('r1'));
      await record(db, endedRun('r2', start: DateTime(2026, 12, 8, 10)));
      final backend = unpairedFake(fake)..pairedPatientId = 'P-001';
      await pumpUnpair(tester, db, backend);
      return (db, backend);
    }

    testWidgets('uploads unsent runs, then wipes and returns to Pairing', (
      tester,
    ) async {
      final (db, backend) = await setUp(tester);
      expect(
        find.textContaining("2 runs haven't been sent yet"),
        findsOneWidget,
      );

      await key(tester, '482913');
      await tapText(tester, 'Un-pair');
      await tester.pump(const Duration(seconds: 2));

      expect(backend.uploads.map((r) => r.run.id), ['r1', 'r2']);
      expect(backend.pairedPatientId, isNull);
      expect(await db.launch(), isNull);
      expect(find.byType(PairingScreen), findsOneWidget);
      expect(find.textContaining('un-paired by your therapist'), findsNothing);
    });

    testWidgets('is refused without the right PIN', (tester) async {
      final (db, backend) = await setUp(tester);

      await key(tester, '000000');
      await tapText(tester, 'Un-pair');

      expect(find.textContaining("doesn't match"), findsOneWidget);
      expect(backend.pairedPatientId, 'P-001');
      expect(await db.launch(), 'P-001');
    });

    testWidgets('stops and wipes nothing when a run fails to upload', (
      tester,
    ) async {
      final fake = _NoUploadBackend();
      final (db, backend) = await setUp(tester, fake: fake);

      await key(tester, '482913');
      await tapText(tester, 'Un-pair');

      expect(find.text("Couldn't send 2 runs. Try again."), findsOneWidget);
      expect(backend.pairedPatientId, 'P-001');
      expect(await db.launch(), 'P-001');
      expect(await db.runs(), hasLength(2));
    });

    testWidgets('needs a connection', (tester) async {
      final (db, backend) = await setUp(tester);
      backend.offline = true;

      await key(tester, '482913');
      await tapText(tester, 'Un-pair');

      expect(
        find.text('Connect to the internet to un-pair, so no runs are lost.'),
        findsOneWidget,
      );
      expect(await db.launch(), 'P-001');
    });
  });
}
