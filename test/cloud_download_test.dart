import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;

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
  weekdays: {for (var d = DateTime.monday; d <= DateTime.sunday; d++) d},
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

/// A fake whose patientState waits for the test, and that counts calls.
class _GatedFake extends FakeCloudBackend {
  _GatedFake() : super(ot: evelynState().ot, otPassword: 'pw') {
    final f = evelynFake();
    patientsById.addAll(f.patientsById);
    pairedPatientId = 'P-001';
  }

  Completer<void>? gate;
  int stateCalls = 0, inFlight = 0, maxInFlight = 0, photoUploads = 0;

  @override
  Future<PatientState> patientState(String patientId) async {
    stateCalls++;
    maxInFlight = max(maxInFlight, ++inFlight);
    try {
      await gate?.future;
      return await super.patientState(patientId);
    } finally {
      inFlight--;
    }
  }

  @override
  Future<void> setPatientPhoto(String id, Uint8List photo, DateTime at) {
    photoUploads++;
    return super.setPatientPhoto(id, photo, at);
  }
}

Finder photoOf(List<int> bytes) => find.byWidgetPredicate(
  (w) =>
      w is Image &&
      w.image is MemoryImage &&
      (w.image as MemoryImage).bytes.toString() == bytes.toString(),
);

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

  test(
    'with a fast tablet clock the photo uploads once, then the OT wins',
    () async {
      await pairTablet(db);
      final fake = _GatedFake();
      final download = CloudDownload(db, fake);
      // The tablet's clock runs an hour fast.
      await db
          .update(db.patientProfiles)
          .write(
            PatientProfilesCompanion(
              photo: Value(Uint8List.fromList([9, 9])),
              photoChangedAt: Value(
                DateTime.now().add(const Duration(hours: 1)),
              ),
            ),
          );

      await download.refresh();
      await download.refresh();
      expect(fake.photoUploads, 1);
      expect(fake.patientsById['P-001']!.profile.photo, [9, 9]);

      // The OT changes the photo later, though before the tablet's stamp.
      await Future<void>.delayed(const Duration(milliseconds: 5));
      fake.signedIn = true;
      await fake.setPatientPhoto(
        'P-001',
        Uint8List.fromList([8]),
        DateTime.now(),
      );
      fake.signedIn = false;
      await download.refresh();

      expect(fake.photoUploads, 2);
      expect(fake.patientsById['P-001']!.profile.photo, [8]);
      expect((await db.cachedPatientState())!.profile.photo, [8]);
    },
  );

  test('a refresh that lands after Un-pair leaves the cache empty', () async {
    await pairTablet(db);
    final fake = _GatedFake()..gate = Completer();
    final refresh = CloudDownload(db, fake).refresh();
    await pumpEventQueue();

    await db.clearAll();
    fake.gate!.complete();
    await refresh;

    expect(await db.cachedPatientState(), isNull);
  });

  test('overlapping refreshes run one at a time and catch up once', () async {
    await pairTablet(db);
    final fake = _GatedFake()..gate = Completer();
    final download = CloudDownload(db, fake);

    final first = download.refresh();
    await pumpEventQueue();
    otChanges(fake);
    final second = download.refresh();
    final third = download.refresh();
    fake.gate!.complete();
    await Future.wait([first, second, third]);

    expect(fake.maxInFlight, 1);
    expect(fake.stateCalls, 2);
    expect((await db.cachedPatientState())!.otNote?.text, 'New exercises!');
  });

  test('a call landing as the last run finishes still gets its run', () async {
    await pairTablet(db);
    // The gap is one microtask wide, so try a second call at every offset.
    void after(int microtasks, void Function() f) => microtasks == 0
        ? f()
        : scheduleMicrotask(() => after(microtasks - 1, f));
    for (var offset = 0; offset < 200; offset++) {
      final fake = _GatedFake();
      final download = CloudDownload(db, fake);
      final first = download.refresh();
      final second = Completer<int>();
      after(offset, () {
        final before = fake.stateCalls;
        second.complete(download.refresh().then((_) => before));
      });
      final before = await second.future;
      await first;
      expect(fake.stateCalls, greaterThan(before), reason: 'offset $offset');
    }
  });

  test('an unexpected error is reported, not left uncaught', () async {
    await pairTablet(db);
    final fake = evelynFake();
    await db.close();
    final errors = <FlutterErrorDetails>[];
    final old = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = old);

    await CloudDownload(db, fake).refresh();

    expect(errors, isNotEmpty);
  });

  testWidgets('a newer photo in the cloud shows on Home', (tester) async {
    await pumpApp(tester, db, const Size(1280, 800), true);
    final fake = evelynFake();
    fake.patientsById['P-001']!.profile = PatientProfile(
      patientId: 'P-001',
      fullName: 'Evelyn Hart',
      birthday: DateTime(1952, 3, 14),
      startDate: DateTime(2026, 10, 2),
      photo: Uint8List.fromList([8, 8]),
      photoChangedAt: DateTime.now(),
    );
    await tester.pumpWidget(
      HandsApp(
        key: UniqueKey(),
        database: db,
        backend: fake,
        patientId: 'P-001',
      ),
    );
    await settle(tester);

    expect(photoOf([8, 8]), findsOneWidget);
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

    expect(find.text('Balloon Touch · Level 4 · 5 balloons'), findsOneWidget);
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
