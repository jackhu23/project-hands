import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_download.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/main.dart';
import 'package:hands/models.dart';
import 'package:hands/profile/profile_data.dart';

import 'test_app.dart';

/// A fake holding what [pairTablet] caches, with the tablet paired.
FakeCloudBackend evelynFake() {
  final s = evelynState();
  final patient = FakePatient(s.profile, setupPin: '482913')
    ..otNote = s.otNote
    ..nextAppointment = s.nextAppointment;
  patient.planHistory.addAll(s.planHistory);
  return FakeCloudBackend(ot: s.ot, otPassword: 'pw')
    ..patientsById['P-001'] = patient
    ..pairedPatientId = 'P-001';
}

final _newPlan = Plan(
  weekdays: {DateTime.tuesday},
  items: [(exercise: 'Balloon Touch', difficultyLevel: 4, trials: 5, runs: 1)],
);

/// Changes the Plan, OT note and next appointment in [fake], as the OT would.
void otChanges(FakeCloudBackend fake) {
  final patient = fake.patientsById['P-001']!
    ..otNote = (text: 'New exercises!', updatedAt: DateTime(2026, 12, 10, 8))
    ..nextAppointment = DateTime(2027, 1, 5, 14);
  patient.planHistory.add((
    effectiveFrom: DateTime(2026, 12, 10, 8),
    plan: _newPlan,
  ));
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  late HandsDatabase db;
  setUp(() => db = HandsDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('a Plan, note and appointment changed in the cloud arrive', () async {
    await pairTablet(db);
    final fake = evelynFake();
    otChanges(fake);

    await CloudDownload(db, fake).refresh();

    final local = (await db.cachedPatientState())!;
    expect(local.planHistory.last.plan, _newPlan);
    expect(local.otNote?.text, 'New exercises!');
    expect(local.nextAppointment, DateTime(2027, 1, 5, 14));
  });

  test('a failed download keeps the cache and reports it', () async {
    await pairTablet(db);
    final fake = evelynFake();
    otChanges(fake);
    fake.offline = true;
    final download = CloudDownload(db, fake);

    await download.refresh();

    expect(
      (await db.cachedPatientState())!.otNote?.text,
      isNot('New exercises!'),
    );
    expect(download.failed.value, isTrue);

    fake.offline = false;
    await download.refresh();
    expect(download.failed.value, isFalse);
  });

  test('a newer photo on the tablet reaches the cloud and stays', () async {
    await pairTablet(db);
    final fake = evelynFake();
    await db.savePhoto(Uint8List.fromList([9, 9]));

    await CloudDownload(db, fake).refresh();

    expect(fake.patientsById['P-001']!.profile.photo, [9, 9]);
    expect((await db.cachedPatientState())!.profile.photo, [9, 9]);
  });

  test('a newer photo in the cloud replaces the older one here', () async {
    await pairTablet(db);
    final fake = evelynFake();
    await fake.setPatientPhoto(
      'P-001',
      Uint8List.fromList([8]),
      DateTime.now().add(const Duration(minutes: 1)),
    );

    await CloudDownload(db, fake).refresh();

    expect((await db.cachedPatientState())!.profile.photo, [8]);
  });

  testWidgets('pulling Home down shows what the OT changed', (tester) async {
    await pumpApp(tester, db, const Size(1280, 800), true);
    final fake = evelynFake();
    await tester.pumpWidget(
      HandsApp(
        key: UniqueKey(),
        database: db,
        backend: fake,
        patientId: 'P-001',
      ),
    );
    await settle(tester);

    otChanges(fake);
    await tester.fling(find.text("Today's plan"), const Offset(0, 300), 1000);
    await settle(tester);

    expect((await db.cachedPatientState())!.otNote?.text, 'New exercises!');
  });

  testWidgets('offline, the app opens on the cache with the offline note', (
    tester,
  ) async {
    await pumpApp(tester, db, const Size(1280, 800), true);
    final fake = evelynFake()..offline = true;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(await HandsApp.launch(db, fake));
    await settle(tester);

    expect(find.text('Evelyn'), findsOneWidget);
    expect(
      find.text('Offline: your runs are saved and will upload later'),
      findsOneWidget,
    );
  });
}
