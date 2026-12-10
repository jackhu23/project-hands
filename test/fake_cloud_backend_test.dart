import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/session.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/models.dart';

final evelyn = (
  patientId: 'P-001',
  fullName: 'Evelyn Hart',
  birthday: DateTime(1952, 3, 14),
  startDate: DateTime(2026, 10, 2),
  photo: null,
  photoChangedAt: null,
);

const dana = (
  fullName: 'Dana Whitfield',
  credentials: 'OTR/L',
  phone: '(217) 555-0142',
  email: 'dana.whitfield@example.com',
  photo: null,
  clinic: 'Demo Hand Therapy Clinic, Urbana',
);

/// A fake with Evelyn seeded and her tablet paired.
FakeCloudBackend pairedFake() =>
    FakeCloudBackend(ot: dana, otPassword: 'demo-password')
      ..patientsById['P-001'] = FakePatient(evelyn, setupPin: '482913')
      ..pairedPatientId = 'P-001';

/// An ended Exercise Run of one popped Trial, with everything recorded in it.
RecordedRun endedRun(String id) {
  final start = DateTime(2026, 12, 8, 9, 12);
  return (
    session: SessionRow(
      id: 's-$id',
      patientId: 'P-001',
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 1)),
    ),
    run: ExerciseRunRow(
      id: id,
      sessionId: 's-$id',
      exercise: 'Balloon Touch',
      difficultyLevel: 2,
      balloonCount: 1,
      areaWidth: 1000,
      areaHeight: 800,
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 1)),
      outcome: RunOutcome.completed,
    ),
    trials: [
      TrialRow(
        id: 't-$id',
        exerciseRunId: id,
        number: 1,
        centerX: 500,
        centerY: 400,
        bodyWidth: 80,
        bodyHeight: 100,
        zone: 2,
        presentedAt: start,
        completedAt: start.add(const Duration(seconds: 2)),
        status: TrialStatus.completed,
      ),
    ],
    pauses: <PauseRow>[],
    actions: [
      ActionRow(
        id: 'a-$id',
        trialId: 't-$id',
        touchdownAt: start.add(const Duration(seconds: 1)),
        liftOffAt: start.add(const Duration(seconds: 2)),
        outcome: ActionOutcome.pop,
      ),
    ],
    touchSamples: [
      TouchSampleRow(
        actionId: 'a-$id',
        sequence: 0,
        time: start.add(const Duration(seconds: 1)),
        x: 500,
        y: 400,
        pressure: 0.5,
        kind: TouchKind.finger,
      ),
    ],
  );
}

void main() {
  test('uploading the same run again is a no-op', () async {
    final cloud = pairedFake();

    await cloud.uploadRun(endedRun('r1'));
    await cloud.uploadRun(endedRun('r1'));
    await cloud.uploadRun(endedRun('r2'));

    expect(cloud.uploads, hasLength(2));
    expect((await cloud.runs('P-001')).map((r) => r.run.id), ['r1', 'r2']);
    expect(cloud.uploads.first.touchSamples, hasLength(1));
  });

  test('a failed upload stores nothing and the retry stores it once', () async {
    final cloud = pairedFake()..failNext = CloudFailure.offline;

    await expectLater(
      cloud.uploadRun(endedRun('r1')),
      throwsA(
        isA<CloudException>().having(
          (e) => e.failure,
          'failure',
          CloudFailure.offline,
        ),
      ),
    );
    expect(cloud.uploads, isEmpty);

    await cloud.uploadRun(endedRun('r1'));
    await cloud.uploadRun(endedRun('r1'));
    expect(cloud.uploads, hasLength(1));
  });

  test('pairing needs the right Patient ID and setup PIN', () async {
    final cloud = pairedFake()..pairedPatientId = null;

    await expectLater(
      cloud.pair('P-001', '000000'),
      throwsA(isA<CloudException>()),
    );
    await expectLater(
      cloud.pair('P-002', '482913'),
      throwsA(isA<CloudException>()),
    );
    expect(await cloud.pairedPatient(), isNull);

    expect((await cloud.pair('P-001', '482913')).fullName, 'Evelyn Hart');
    expect(await cloud.pairedPatient(), 'P-001');

    await expectLater(cloud.unpair('111111'), throwsA(isA<CloudException>()));
    await cloud.unpair('482913');
    expect(await cloud.pairedPatient(), isNull);
  });

  test('resetting the setup PIN ends the tablet\'s session', () async {
    final cloud = pairedFake();

    final pin = await cloud.resetSetupPin('P-001');

    expect(pin, isNot('482913'));
    expect(await cloud.setupPin('P-001'), pin);
    expect(await cloud.pairedPatient(), isNull);
    await expectLater(
      cloud.uploadRun(endedRun('r1')),
      throwsA(
        isA<CloudException>().having(
          (e) => e.failure,
          'failure',
          CloudFailure.sessionEnded,
        ),
      ),
    );
  });

  test('a new Patient gets the next Patient ID and a PIN that pairs', () async {
    final cloud = pairedFake();

    final created = await cloud.createPatient(
      fullName: 'Rosa Alvarez',
      birthday: DateTime(1948, 7, 2),
      startDate: DateTime(2026, 12, 9),
    );

    expect(created.profile.patientId, 'P-002');
    expect(created.setupPin, matches(RegExp(r'^\d{6}$')));
    expect((await cloud.patients()).map((p) => p.profile.patientId), [
      'P-001',
      'P-002',
    ]);
    expect(
      (await cloud.pair('P-002', created.setupPin)).fullName,
      'Rosa Alvarez',
    );
  });

  test('what the OT sets reaches the Patient\'s state', () async {
    final cloud = pairedFake();
    const plan = (
      weekdays: {DateTime.monday, DateTime.wednesday},
      items: [
        (exercise: 'Balloon Touch', difficultyLevel: 2, trials: 20, runs: 2),
      ],
    );
    final appointment = DateTime(2026, 12, 17, 10, 30);

    await cloud.setPlan('P-001', plan);
    await cloud.setOtNote('P-001', 'Great progress this week!');
    await cloud.setNextAppointment('P-001', appointment);
    await cloud.updatePatient(
      'P-001',
      fullName: 'Evelyn R. Hart',
      birthday: evelyn.birthday,
      startDate: evelyn.startDate,
    );

    final state = await cloud.patientState('P-001');
    expect(state.profile.fullName, 'Evelyn R. Hart');
    expect(state.planHistory.single.plan, plan);
    expect(state.otNote?.text, 'Great progress this week!');
    expect(state.nextAppointment, appointment);
    expect(state.ot, dana);

    await cloud.setNextAppointment('P-001', null);
    expect((await cloud.patientState('P-001')).nextAppointment, isNull);
  });

  test('changing the Plan keeps the earlier versions', () async {
    final cloud = pairedFake();
    const first = (weekdays: {DateTime.monday}, items: <PlanItem>[]);
    const second = (weekdays: {DateTime.tuesday}, items: <PlanItem>[]);

    await cloud.setPlan('P-001', first);
    await cloud.setPlan('P-001', second);

    final history = (await cloud.patientState('P-001')).planHistory;
    expect(history.map((v) => v.plan), [first, second]);
    expect(
      history.last.effectiveFrom.isBefore(history.first.effectiveFrom),
      isFalse,
    );
  });

  test('the latest Patient photo wins', () async {
    final cloud = pairedFake();
    final older = Uint8List.fromList([1]);
    final newer = Uint8List.fromList([2]);

    await cloud.setPatientPhoto('P-001', newer, DateTime(2026, 12, 9, 10));
    await cloud.setPatientPhoto('P-001', older, DateTime(2026, 12, 9, 9));

    final profile = (await cloud.patientState('P-001')).profile;
    expect(profile.photo, newer);
    expect(profile.photoChangedAt, DateTime(2026, 12, 9, 10));
  });

  test('the OT signs in with their email and password', () async {
    final cloud = pairedFake();

    await expectLater(
      cloud.signIn(dana.email, 'wrong'),
      throwsA(isA<CloudException>()),
    );
    expect(await cloud.isSignedIn(), isFalse);

    await cloud.signIn(dana.email, 'demo-password');
    expect(await cloud.isSignedIn(), isTrue);
    expect(await cloud.otDetails(), dana);

    await cloud.signOut();
    expect(await cloud.isSignedIn(), isFalse);
  });

  test('the Patient list row carries the Plan and runs', () async {
    final cloud = pairedFake();
    const plan = (weekdays: {DateTime.friday}, items: <PlanItem>[]);
    await cloud.setPlan('P-001', plan);
    await cloud.uploadRun(endedRun('r1'));

    final row = (await cloud.patients()).single;
    expect(row.profile.fullName, 'Evelyn Hart');
    expect(row.planHistory.single.plan, plan);
    expect(row.runs.single.id, 'r1');
  });
}
