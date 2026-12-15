import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/pop_sound.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/main.dart';
import 'package:hands/models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

/// Records the wakelock instead of calling the platform, which tests lack.
class FakeWakelock extends WakelockPlusPlatformInterface {
  bool on = false;

  @override
  Future<void> toggle({required bool enable}) async => on = enable;

  @override
  Future<bool> get enabled async => on;
}

final wakelock = FakeWakelock();

class FakePopSound implements PopSound {
  bool enabled = true;
  int pops = 0;
  int arrivals = 0;
  @override
  Future<bool> prepare(String patientId) async => enabled;
  @override
  Future<void> setEnabled(String patientId, bool value) async =>
      enabled = value;
  @override
  Future<void> play() async => pops++;
  @override
  Future<void> playCompletion() async => arrivals++;
  @override
  Future<void> dispose() async {}
}

/// What the OT has set for a synthetic Patient, as the tablet downloads it.
PatientState evelynState() => (
  profile: PatientProfile(
    patientId: 'P-001',
    fullName: 'Evelyn Hart',
    birthday: DateTime(1952, 3, 14),
    startDate: DateTime(2026, 10, 2),
    photo: Uint8List.fromList([1, 2, 3]),
    photoChangedAt: DateTime(2026, 12, 1, 9, 30, 0, 0, 123),
  ),
  paired: true,
  planHistory: [
    (
      effectiveFrom: DateTime(2026, 10, 2, 9),
      plan: Plan(
        weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
        items: [
          (exercise: 'Balloon Touch', difficultyLevel: 1, trials: 10, runs: 1),
        ],
      ),
    ),
    (
      effectiveFrom: DateTime(2026, 11, 20, 17, 5),
      plan: Plan(
        weekdays: {for (var d = DateTime.monday; d <= DateTime.sunday; d++) d},
        items: [
          (exercise: 'Balloon Touch', difficultyLevel: 2, trials: 20, runs: 2),
          (exercise: 'Balloon Touch', difficultyLevel: 3, trials: 10, runs: 1),
        ],
      ),
    ),
  ],
  otNote: (
    text: 'Great progress this week!',
    updatedAt: DateTime(2026, 12, 5, 15, 2),
  ),
  nextAppointment: DateTime(2026, 12, 17, 10, 30),
  ot: OtDetails(
    fullName: 'Dana Whitfield',
    credentials: 'OTR/L',
    phone: '(217) 555-0142',
    email: 'dana.whitfield@example.com',
    photo: Uint8List.fromList([4, 5]),
    clinic: 'Demo Hand Therapy Clinic, Urbana',
  ),
);

/// Pairs [db]'s tablet with the synthetic Patient, as Pairing will, and
/// returns their Patient ID. With [plan] false the OT has set no Plan.
Future<String> pairTablet(HandsDatabase db, {bool plan = true}) async {
  final s = evelynState();
  await db.cachePatientState((
    profile: s.profile,
    paired: s.paired,
    planHistory: plan ? s.planHistory : [],
    otNote: s.otNote,
    nextAppointment: s.nextAppointment,
    ot: s.ot,
  ));
  return s.profile.patientId;
}

/// An OT note at the 280-character limit the cloud schema allows.
final longNote = List.filled(28, 'Keep it up!').join(' ').substring(0, 280);

/// Replaces the cached OT note on [db], leaving the rest as paired.
Future<void> cacheOtNote(HandsDatabase db, OtNote? note) async {
  final s = evelynState();
  await db.cachePatientState((
    profile: s.profile,
    paired: s.paired,
    planHistory: s.planHistory,
    otNote: note,
    nextAppointment: s.nextAppointment,
    ot: s.ot,
  ));
}

/// Launches the app as `main` does, on [database] or a fresh in-memory one,
/// on a landscape tablet of [size] logical pixels. The Patient has no Plan
/// unless [plan] is true.
Future<HandsDatabase> pumpApp(
  WidgetTester tester, [
  HandsDatabase? database,
  Size size = const Size(1280, 800),
  bool plan = false,
]) async {
  tester.view.physicalSize = size;
  SharedPreferences.setMockInitialValues({});
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  popSoundFactory = FakePopSound.new;
  addTearDown(() => popSoundFactory = DevicePopSound.new);
  wakelockPlusPlatformInstance = wakelock..on = false;
  final db = database ?? HandsDatabase(NativeDatabase.memory());
  if (database == null) addTearDown(db.close);
  await pairTablet(db, plan: plan);
  final backend = FakeCloudBackend(ot: evelynState().ot, otPassword: 'pw')
    ..pairedPatientId = evelynState().profile.patientId;
  await tester.pumpWidget(await HandsApp.launch(db, backend));
  return db;
}
