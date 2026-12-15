import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/session.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/models.dart';

final evelyn = PatientProfile(
  patientId: 'P-001',
  fullName: 'Evelyn Hart',
  birthday: DateTime(1952, 3, 14),
  startDate: DateTime(2026, 10, 2),
);

const dana = OtDetails(
  fullName: 'Dana Whitfield',
  credentials: 'OTR/L',
  phone: '(217) 555-0142',
  email: 'dana.whitfield@example.com',
  clinic: 'Demo Hand Therapy Clinic, Urbana',
);

/// A fake with Evelyn seeded, her tablet paired and her OT signed in.
FakeCloudBackend pairedFake() =>
    FakeCloudBackend(ot: dana, otPassword: 'demo-password')
      ..patientsById['P-001'] = FakePatient(evelyn, setupPin: '482913')
      ..pairedPatientId = 'P-001'
      ..signedIn = true;

Matcher throwsFailure(CloudFailure failure) =>
    throwsA(isA<CloudException>().having((e) => e.failure, 'failure', failure));

/// An Exercise Run of one popped Trial, with everything recorded in it;
/// ended unless [ended] is false.
RecordedRun endedRun(
  String id, {
  DateTime? start,
  String patientId = 'P-001',
  bool ended = true,
}) {
  start ??= DateTime(2026, 12, 8, 9, 12);
  final end = ended ? start.add(const Duration(minutes: 1)) : null;
  return (
    session: SessionRow(
      id: 's-$id',
      patientId: patientId,
      startedAt: start,
      endedAt: end,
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
      endedAt: end,
      outcome: ended ? RunOutcome.completed : null,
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

Plan mondayPlan() => Plan(
  weekdays: {DateTime.monday, DateTime.wednesday},
  items: [(exercise: 'Balloon Touch', difficultyLevel: 2, trials: 20, runs: 2)],
);

void main() {
  test('models built separately with the same contents are equal', () {
    expect(mondayPlan(), mondayPlan());
    expect(mondayPlan().hashCode, mondayPlan().hashCode);
    expect(
      Plan(weekdays: {DateTime.wednesday, DateTime.monday}, items: []),
      Plan(weekdays: {DateTime.monday, DateTime.wednesday}, items: []),
    );
    expect(mondayPlan(), isNot(Plan(weekdays: {DateTime.monday}, items: [])));

    PatientProfile withPhoto(List<int> bytes) => PatientProfile(
      patientId: 'P-001',
      fullName: 'Evelyn Hart',
      birthday: DateTime(1952, 3, 14),
      startDate: DateTime(2026, 10, 2),
      photo: Uint8List.fromList(bytes),
      photoChangedAt: DateTime(2026, 12, 9),
    );
    expect(withPhoto([1, 2]), withPhoto([1, 2]));
    expect(withPhoto([1, 2]).hashCode, withPhoto([1, 2]).hashCode);
    expect(withPhoto([1, 2]), isNot(withPhoto([1, 3])));

    OtDetails withOtPhoto(List<int> bytes) => OtDetails(
      fullName: dana.fullName,
      credentials: dana.credentials,
      phone: dana.phone,
      email: dana.email,
      photo: Uint8List.fromList(bytes),
      clinic: dana.clinic,
    );
    expect(withOtPhoto([1]), withOtPhoto([1]));
    expect(withOtPhoto([1]).hashCode, withOtPhoto([1]).hashCode);
    expect(withOtPhoto([1]), isNot(withOtPhoto([2])));
  });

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
      throwsFailure(CloudFailure.offline),
    );
    expect(cloud.uploads, isEmpty);

    await cloud.uploadRun(endedRun('r1'));
    await cloud.uploadRun(endedRun('r1'));
    expect(cloud.uploads, hasLength(1));
  });

  test('failNext fails only the next call, of any kind', () async {
    final cloud = pairedFake()..failNext = CloudFailure.offline;

    await expectLater(
      cloud.patientState('P-001'),
      throwsFailure(CloudFailure.offline),
    );
    expect((await cloud.patientState('P-001')).profile, evelyn);
  });

  test('offline fails every call until it is turned off', () async {
    final cloud = pairedFake()..offline = true;

    await expectLater(
      cloud.patientState('P-001'),
      throwsFailure(CloudFailure.offline),
    );
    await expectLater(cloud.runs('P-001'), throwsFailure(CloudFailure.offline));
    await expectLater(
      cloud.uploadRun(endedRun('r1')),
      throwsFailure(CloudFailure.offline),
    );

    cloud.offline = false;
    await cloud.uploadRun(endedRun('r1'));
    expect(cloud.uploads, hasLength(1));
  });

  test('runs come back oldest first, whatever order they arrived in', () async {
    final cloud = pairedFake();

    await cloud.uploadRun(endedRun('newer', start: DateTime(2026, 12, 8)));
    await cloud.uploadRun(endedRun('older', start: DateTime(2026, 12, 7)));

    expect((await cloud.runs('P-001')).map((r) => r.run.id), [
      'older',
      'newer',
    ]);
    expect((await cloud.patients()).single.runs.map((r) => r.id), [
      'older',
      'newer',
    ]);
  });

  test('a run still in progress or another Patient\'s is refused', () async {
    final cloud = pairedFake();

    await expectLater(
      cloud.uploadRun(endedRun('r1', ended: false)),
      throwsFailure(CloudFailure.denied),
    );
    await expectLater(
      cloud.uploadRun(endedRun('r2', patientId: 'P-002')),
      throwsFailure(CloudFailure.denied),
    );
    expect(cloud.uploads, isEmpty);
  });

  test(
    'changing what was passed in or handed out leaves the store alone',
    () async {
      final cloud = pairedFake();
      final run = endedRun('r1');
      final photo = Uint8List.fromList([1, 2]);

      await cloud.uploadRun(run);
      await cloud.setPatientPhoto('P-001', photo, DateTime(2026, 12, 9));
      run.trials.clear();
      photo[0] = 9;
      (await cloud.runs('P-001')).single.actions.clear();
      (await cloud.patientState('P-001')).profile.photo![1] = 9;

      final stored = (await cloud.runs('P-001')).single;
      expect(stored.trials, hasLength(1));
      expect(stored.actions, hasLength(1));
      expect(
        (await cloud.patientState('P-001')).profile.photo,
        Uint8List.fromList([1, 2]),
      );
    },
  );

  test('a Plan can\'t be changed once built', () {
    final weekdays = {DateTime.monday};
    final items = <PlanItem>[];
    final plan = Plan(weekdays: weekdays, items: items);
    final hash = plan.hashCode;

    weekdays.add(DateTime.friday);
    items.add((
      exercise: 'Balloon Touch',
      difficultyLevel: 1,
      trials: 5,
      runs: 1,
    ));

    expect(plan, Plan(weekdays: {DateTime.monday}, items: []));
    expect(plan.hashCode, hash);
    expect(() => plan.weekdays.add(DateTime.sunday), throwsUnsupportedError);
    expect(() => plan.items.clear(), throwsUnsupportedError);
  });

  test('the local session can be read and cleared while offline', () async {
    final cloud = pairedFake()..offline = true;

    expect(await cloud.pairedPatient(), 'P-001');
    expect(await cloud.isSignedIn(), isTrue);
    await cloud.signOut();
    expect(await cloud.isSignedIn(), isFalse);
  });

  test('a paired tablet can\'t read another Patient', () async {
    final cloud = FakeCloudBackend(ot: dana, otPassword: 'demo-password')
      ..patientsById['P-001'] = FakePatient(evelyn, setupPin: '482913')
      ..patientsById['P-002'] = FakePatient(evelyn, setupPin: '135790')
      ..pairedPatientId = 'P-001';

    await expectLater(
      cloud.patientState('P-002'),
      throwsFailure(CloudFailure.denied),
    );
    await expectLater(cloud.runs('P-002'), throwsFailure(CloudFailure.denied));
  });

  test('looking up a Patient shows them without pairing', () async {
    final cloud = pairedFake()..pairedPatientId = null;

    await expectLater(
      cloud.lookUpPatient('P-001', '000000'),
      throwsFailure(CloudFailure.wrongCredentials),
    );
    await expectLater(
      cloud.lookUpPatient('P-002', '482913'),
      throwsFailure(CloudFailure.wrongCredentials),
    );

    expect(
      (await cloud.lookUpPatient('P-001', '482913')).fullName,
      'Evelyn Hart',
    );
    expect(await cloud.pairedPatient(), isNull);
  });

  test('pairing needs the right Patient ID and setup PIN', () async {
    final cloud = pairedFake()..pairedPatientId = null;

    await expectLater(
      cloud.pair('P-001', '000000'),
      throwsFailure(CloudFailure.wrongCredentials),
    );
    expect(await cloud.pairedPatient(), isNull);

    await cloud.pair('P-001', '482913');
    expect(await cloud.pairedPatient(), 'P-001');
    expect((await cloud.patients()).single.paired, isTrue);
    expect((await cloud.patientState('P-001')).paired, isTrue);

    await expectLater(
      cloud.unpair('111111'),
      throwsFailure(CloudFailure.wrongCredentials),
    );
    await cloud.unpair('482913');
    expect(await cloud.pairedPatient(), isNull);
    expect((await cloud.patients()).single.paired, isFalse);
    expect((await cloud.patientState('P-001')).paired, isFalse);
  });

  test('un-pairing an unpaired tablet ends with sessionEnded', () async {
    final cloud = pairedFake()..pairedPatientId = null;

    await expectLater(
      cloud.unpair('482913'),
      throwsFailure(CloudFailure.sessionEnded),
    );
  });

  test('resetting the setup PIN ends the tablet\'s session', () async {
    final cloud = pairedFake();

    final pin = await cloud.resetSetupPin('P-001');

    expect(pin, isNot('482913'));
    expect(await cloud.setupPin('P-001'), pin);
    expect(await cloud.pairedPatient(), isNull);
    await expectLater(
      cloud.uploadRun(endedRun('r1')),
      throwsFailure(CloudFailure.sessionEnded),
    );
  });

  test('a new Patient gets the next Patient ID and a PIN that pairs', () async {
    final cloud = pairedFake()
      ..patientsById['demo'] = FakePatient(evelyn, setupPin: '123987');

    final created = await cloud.createPatient(
      fullName: 'Rosa Alvarez',
      birthday: DateTime(1948, 7, 2),
      startDate: DateTime(2026, 12, 9),
    );

    expect(created.profile.patientId, 'P-002');
    expect(created.setupPin, matches(RegExp(r'^\d{6}$')));
    expect(
      (await cloud.patients()).map((p) => p.profile.patientId),
      contains('P-002'),
    );
    await cloud.pair('P-002', created.setupPin);
    expect(await cloud.pairedPatient(), 'P-002');
  });

  test('a new Patient is made with their Plan, or not at all', () async {
    final cloud = pairedFake();
    Plan plan(int level) => Plan(
      weekdays: {1, 3},
      items: [
        (
          exercise: 'Balloon Touch',
          difficultyLevel: level,
          trials: 10,
          runs: 1,
        ),
      ],
    );

    await expectLater(
      cloud.createPatient(
        fullName: 'Rosa Alvarez',
        birthday: DateTime(1948, 7, 2),
        startDate: DateTime(2026, 12, 9),
        plan: plan(9),
      ),
      throwsFailure(CloudFailure.denied),
    );
    expect(cloud.patientsById.keys, ['P-001']);

    final created = await cloud.createPatient(
      fullName: 'Rosa Alvarez',
      birthday: DateTime(1948, 7, 2),
      startDate: DateTime(2026, 12, 9),
      plan: plan(2),
    );
    final state = await cloud.patientState(created.profile.patientId);
    expect(state.planHistory.single.plan, plan(2));
  });

  test('an unknown Patient is a CloudException', () async {
    final cloud = pairedFake();

    await expectLater(
      cloud.patientState('P-404'),
      throwsFailure(CloudFailure.denied),
    );
    await expectLater(
      cloud.setOtNote('P-404', 'Hi'),
      throwsFailure(CloudFailure.denied),
    );
  });

  test('what the OT sets reaches the Patient\'s state', () async {
    final cloud = pairedFake();
    final appointment = DateTime(2026, 12, 17, 10, 30);

    await cloud.setPlan('P-001', mondayPlan());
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
    expect(state.planHistory.single.plan, mondayPlan());
    expect(state.otNote?.text, 'Great progress this week!');
    expect(state.nextAppointment, appointment);
    expect(state.ot, dana);

    await cloud.setNextAppointment('P-001', null);
    expect((await cloud.patientState('P-001')).nextAppointment, isNull);
  });

  test('changing the Plan keeps the earlier versions', () async {
    final cloud = pairedFake();
    final first = Plan(weekdays: {DateTime.monday}, items: []);
    final second = Plan(weekdays: {DateTime.tuesday}, items: []);

    await cloud.setPlan('P-001', first);
    await cloud.setPlan('P-001', second);

    final history = (await cloud.patientState('P-001')).planHistory;
    expect(history.map((v) => v.plan), [first, second]);
    expect(
      history.last.effectiveFrom.isBefore(history.first.effectiveFrom),
      isFalse,
    );
  });

  test(
    'the latest Patient photo wins, and a tie goes to the new one',
    () async {
      final cloud = pairedFake();
      final at = DateTime(2026, 12, 9, 10);

      await cloud.setPatientPhoto('P-001', Uint8List.fromList([2]), at);
      await cloud.setPatientPhoto(
        'P-001',
        Uint8List.fromList([1]),
        DateTime(2026, 12, 9, 9),
      );
      expect(
        (await cloud.patientState('P-001')).profile.photo,
        Uint8List.fromList([2]),
      );

      await cloud.setPatientPhoto('P-001', Uint8List.fromList([3]), at);
      final profile = (await cloud.patientState('P-001')).profile;
      expect(profile.photo, Uint8List.fromList([3]));
      expect(profile.photoChangedAt, at);
    },
  );

  test('the OT signs in with their email and password', () async {
    final cloud = pairedFake()..signedIn = false;

    await expectLater(
      cloud.signIn(dana.email, 'wrong'),
      throwsFailure(CloudFailure.wrongCredentials),
    );
    expect(await cloud.isSignedIn(), isFalse);

    await cloud.signIn(dana.email, 'demo-password');
    expect(await cloud.isSignedIn(), isTrue);
    expect(await cloud.otDetails(), dana);

    await cloud.signOut();
    expect(await cloud.isSignedIn(), isFalse);
  });

  test('OT calls need the OT signed in', () async {
    final cloud = pairedFake()
      ..signedIn = false
      ..pairedPatientId = null;

    await expectLater(
      cloud.patients(),
      throwsFailure(CloudFailure.sessionEnded),
    );
    await expectLater(
      cloud.setPlan('P-001', mondayPlan()),
      throwsFailure(CloudFailure.sessionEnded),
    );
    await expectLater(
      cloud.patientState('P-001'),
      throwsFailure(CloudFailure.sessionEnded),
    );
  });

  test(
    'the paired tablet reads its own Patient with no OT signed in',
    () async {
      final cloud = pairedFake()..signedIn = false;

      expect((await cloud.patientState('P-001')).profile, evelyn);
      expect(await cloud.runs('P-001'), isEmpty);
    },
  );

  test('saving the OT\'s details never changes their Clinic', () async {
    final cloud = pairedFake();

    await cloud.saveOtDetails(
      const OtDetails(
        fullName: 'Dana W.',
        credentials: 'OTR/L',
        phone: '(217) 555-0199',
        email: 'dana.whitfield@example.com',
        clinic: 'Somewhere Else',
      ),
    );

    final details = await cloud.otDetails();
    expect(details.fullName, 'Dana W.');
    expect(details.phone, '(217) 555-0199');
    expect(details.clinic, dana.clinic);
  });

  test('the Patient list row carries the Plan and runs', () async {
    final cloud = pairedFake();
    final plan = Plan(weekdays: {DateTime.friday}, items: []);
    await cloud.setPlan('P-001', plan);
    await cloud.uploadRun(endedRun('r1'));

    final row = (await cloud.patients()).single;
    expect(row.profile.fullName, 'Evelyn Hart');
    expect(row.planHistory.single.plan, plan);
    expect(row.runs.single.id, 'r1');
  });
}
