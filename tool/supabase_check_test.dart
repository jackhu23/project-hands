// The manual check of SupabaseCloudBackend against the hosted project (#77).
// It needs the network, so it lives outside test/ and CI never runs it:
//
//   fvm flutter test tool/supabase_check_test.dart \
//     --dart-define-from-file=config/supabase.json
//
// It signs in as the seeded demo OT, reads the seeded Patients, then creates
// one synthetic Patient ("Manual Check") and does every write on them, so
// the demo Patients are left as they are. Each run adds one such Patient.
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/supabase_cloud_backend.dart';
import 'package:hands/models.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test/fake_cloud_backend_test.dart' show endedRun, throwsFailure;

const url = String.fromEnvironment('SUPABASE_URL');
const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

// The seeded demo OT (supabase/seed.sql), public by design.
const otEmail = 'dana.whitfield@example.com';
const otPassword = 'demo-password-2026';

SupabaseCloudBackend backend([String at = url]) =>
    SupabaseCloudBackend(SupabaseClient(at, key), url: at, key: key);

void main() {
  final ot = backend();
  final tabletClient = SupabaseClient(url, key);
  final tablet = SupabaseCloudBackend(tabletClient, url: url, key: key);
  final photo = img.encodeJpg(img.Image(width: 4, height: 4));
  final plan = Plan(
    weekdays: {DateTime.monday, DateTime.thursday},
    items: [
      (exercise: 'Balloon Touch', difficultyLevel: 1, trials: 5, runs: 1),
    ],
  );
  late String patientId;
  late String pin;
  final runId = 'check-${DateTime.now().microsecondsSinceEpoch}';

  setUpAll(() {
    if (url.isEmpty) fail('Pass --dart-define-from-file=config/supabase.json');
  });

  test('a wrong OT password is its own error; the demo OT signs in', () async {
    await expectLater(
      ot.signIn(otEmail, 'wrong-password'),
      throwsFailure(CloudFailure.wrongCredentials),
    );
    await ot.signIn(otEmail, otPassword);
    expect(await ot.isSignedIn(), isTrue);
  });

  test('the OT reads their details, Patients and a demo Patient', () async {
    final details = await ot.otDetails();
    expect(details.fullName, 'Dana Whitfield');
    expect(details.clinic, isNotEmpty);
    await ot.saveOtDetails(details);
    expect(await ot.otDetails(), details);

    final ids = [for (final p in await ot.patients()) p.profile.patientId];
    expect(ids, containsAll(['P-001', 'P-002', 'P-003']));
    final evelyn = await ot.patientState('P-001');
    expect(evelyn.profile.fullName, 'Evelyn Hart');
    expect(evelyn.planHistory, isNotEmpty);
    expect(await ot.runs('P-001'), isNotEmpty);
    expect(await ot.setupPin('P-001'), '482913');
  });

  test(
    'the OT creates a synthetic Patient with a Plan and edits them',
    () async {
      final created = await ot.createPatient(
        fullName: 'Manual Check',
        birthday: DateTime(1950, 1, 2),
        startDate: DateTime(2026, 12, 1),
        photo: photo,
        plan: plan,
      );
      patientId = created.profile.patientId;
      pin = created.setupPin;
      expect(created.profile.photo, photo);
      expect(await ot.setupPin(patientId), pin);

      await ot.updatePatient(
        patientId,
        fullName: 'Manual Check Edited',
        birthday: DateTime(1950, 1, 3),
        startDate: DateTime(2026, 12, 2),
      );
      final newPlan = Plan(weekdays: {DateTime.friday}, items: plan.items);
      await ot.setPlan(patientId, newPlan);
      await ot.setOtNote(patientId, 'First note');
      await ot.setOtNote(patientId, 'Second note');
      final appointment = DateTime(2026, 12, 20, 14, 30);
      await ot.setNextAppointment(patientId, appointment);

      var state = await ot.patientState(patientId);
      expect(state.profile.fullName, 'Manual Check Edited');
      expect(state.profile.birthday, DateTime(1950, 1, 3));
      expect(state.profile.photo, photo);
      expect([for (final v in state.planHistory) v.plan], [plan, newPlan]);
      expect(state.otNote?.text, 'Second note');
      expect(state.nextAppointment, appointment);
      expect(state.paired, isFalse);

      await ot.setNextAppointment(patientId, null);
      state = await ot.patientState(patientId);
      expect(state.nextAppointment, isNull);
    },
  );

  test('a wrong PIN is its own error; the tablet looks up and pairs', () async {
    await expectLater(
      tablet.lookUpPatient(patientId, '000000'),
      throwsFailure(CloudFailure.wrongCredentials),
    );
    final profile = await tablet.lookUpPatient(patientId, pin);
    expect(profile.fullName, 'Manual Check Edited');
    expect(await tablet.pairedPatient(), isNull);
    expect((await ot.patientState(patientId)).paired, isFalse);

    await tablet.pair(patientId, pin);
    expect(await tablet.pairedPatient(), patientId);
    final mine = await tablet.patientState(patientId);
    expect(mine.ot.fullName, 'Dana Whitfield');
    expect(mine.otNote?.text, 'Second note');
    await expectLater(
      tablet.patientState('P-001'),
      throwsFailure(CloudFailure.denied),
    );
    expect((await ot.patientState(patientId)).paired, isTrue);
  });

  test('uploading the same run twice leaves one copy', () async {
    final run = endedRun(runId, patientId: patientId);
    await tablet.uploadRun(run);
    await tablet.uploadRun(run);
    final runs = await ot.runs(patientId);
    expect(runs, hasLength(1));
    expect(runs.single.session, run.session);
    expect(runs.single.run, run.run);
    expect(runs.single.trials, run.trials);
    expect(runs.single.actions, run.actions);
    expect(runs.single.touchSamples, run.touchSamples);
    final row = (await ot.patients()).firstWhere(
      (p) => p.profile.patientId == patientId,
    );
    expect(row.runs, [run.run]);
  });

  test('the newest photo wins', () async {
    // The photo from Add Patient is dated when it was created.
    final before = (await ot.patientState(patientId)).profile;
    final older = img.encodeJpg(img.Image(width: 8, height: 8));
    await tablet.setPatientPhoto(
      patientId,
      older,
      before.photoChangedAt!.subtract(const Duration(days: 1)),
    );
    expect((await ot.patientState(patientId)).profile, before);

    final newer = img.encodeJpg(img.Image(width: 6, height: 6));
    await tablet.setPatientPhoto(
      patientId,
      newer,
      before.photoChangedAt!.add(const Duration(seconds: 1)),
    );
    expect((await ot.patientState(patientId)).profile.photo, newer);
  });

  test('being offline is its own error', () async {
    final unreachable = backend('http://127.0.0.1:9');
    await expectLater(
      unreachable.lookUpPatient(patientId, pin),
      throwsFailure(CloudFailure.offline),
    );
  });

  test('a reset PIN ends the tablet session as its own error', () async {
    pin = await ot.resetSetupPin(patientId);
    expect((await ot.patientState(patientId)).paired, isFalse);
    // The tablet's access token lives on until it expires (an hour); the
    // next refresh is refused, as it would be then.
    await tabletClient.auth.refreshSession().catchError((Object _) {
      return AuthResponse();
    });
    await expectLater(
      tablet.uploadRun(endedRun(runId, patientId: patientId)),
      throwsFailure(CloudFailure.sessionEnded),
    );
    expect(await tablet.pairedPatient(), isNull);
  });

  test('un-pairing needs the current PIN', () async {
    await tablet.pair(patientId, pin);
    await expectLater(
      tablet.unpair('000000'),
      throwsFailure(CloudFailure.wrongCredentials),
    );
    expect(await tablet.pairedPatient(), patientId);
    await tablet.unpair(pin);
    expect(await tablet.pairedPatient(), isNull);
    expect((await ot.patientState(patientId)).paired, isFalse);
  });

  test('signing out ends the OT session', () async {
    await ot.signOut();
    expect(await ot.isSignedIn(), isFalse);
    await expectLater(ot.patients(), throwsFailure(CloudFailure.sessionEnded));
  });
}
