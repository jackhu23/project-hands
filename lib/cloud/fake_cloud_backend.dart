import 'dart:math';
import 'dart:typed_data';

import '../models.dart';
import 'cloud_backend.dart';

/// One Patient as the fake holds them; tests seed and inspect these.
class FakePatient {
  FakePatient(this.profile, {required this.setupPin});

  PatientProfile profile;
  String setupPin;
  final List<PlanVersion> planHistory = [];
  OtNote? otNote;
  DateTime? nextAppointment;

  /// Uploaded runs by Exercise Run ID, in upload order.
  final Map<String, RecordedRun> runs = {};
}

/// An in-memory [CloudBackend] for tests and running without a network.
/// It holds one OT and their Patients.
class FakeCloudBackend implements CloudBackend {
  FakeCloudBackend({required this.ot, required this.otPassword});

  OtDetails ot;
  String otPassword;
  bool signedIn = false;

  /// By Patient ID, in the order they were added.
  final Map<String, FakePatient> patientsById = {};
  String? pairedPatientId;

  /// Every run stored, in upload order; a repeated upload adds nothing.
  final List<RecordedRun> uploads = [];

  /// Makes the next call throw this failure, then clears.
  CloudFailure? failNext;

  final _random = Random();

  Future<void> _call() async {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw CloudException(failure);
  }

  FakePatient _patient(String patientId) =>
      patientsById[patientId] ??
      (throw ArgumentError.value(patientId, 'patientId', 'no such Patient'));

  String _newPin() => _random.nextInt(1000000).toString().padLeft(6, '0');

  @override
  Future<PatientProfile> pair(String patientId, String setupPin) async {
    await _call();
    final patient = patientsById[patientId];
    if (patient == null || patient.setupPin != setupPin) {
      throw const CloudException(CloudFailure.wrongCredentials);
    }
    pairedPatientId = patientId;
    return patient.profile;
  }

  @override
  Future<void> unpair(String setupPin) async {
    await _call();
    final paired = pairedPatientId;
    if (paired == null) throw const CloudException(CloudFailure.sessionEnded);
    if (_patient(paired).setupPin != setupPin) {
      throw const CloudException(CloudFailure.wrongCredentials);
    }
    pairedPatientId = null;
  }

  @override
  Future<String?> pairedPatient() async {
    await _call();
    return pairedPatientId;
  }

  @override
  Future<void> uploadRun(RecordedRun run) async {
    await _call();
    final paired = pairedPatientId;
    if (paired == null) throw const CloudException(CloudFailure.sessionEnded);
    final runs = _patient(paired).runs;
    if (runs.containsKey(run.run.id)) return;
    runs[run.run.id] = run;
    uploads.add(run);
  }

  @override
  Future<void> setPatientPhoto(
    String patientId,
    Uint8List photo,
    DateTime changedAt,
  ) async {
    await _call();
    final patient = _patient(patientId);
    final current = patient.profile.photoChangedAt;
    if (current != null && current.isAfter(changedAt)) return;
    final p = patient.profile;
    patient.profile = (
      patientId: p.patientId,
      fullName: p.fullName,
      birthday: p.birthday,
      startDate: p.startDate,
      photo: photo,
      photoChangedAt: changedAt,
    );
  }

  @override
  Future<PatientState> patientState(String patientId) async {
    await _call();
    final patient = _patient(patientId);
    return (
      profile: patient.profile,
      planHistory: [...patient.planHistory],
      otNote: patient.otNote,
      nextAppointment: patient.nextAppointment,
      ot: ot,
    );
  }

  @override
  Future<List<RecordedRun>> runs(String patientId) async {
    await _call();
    return [..._patient(patientId).runs.values];
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _call();
    if (email != ot.email || password != otPassword) {
      throw const CloudException(CloudFailure.wrongCredentials);
    }
    signedIn = true;
  }

  @override
  Future<void> signOut() async {
    await _call();
    signedIn = false;
  }

  @override
  Future<bool> isSignedIn() async {
    await _call();
    return signedIn;
  }

  @override
  Future<OtDetails> otDetails() async {
    await _call();
    return ot;
  }

  @override
  Future<void> saveOtDetails(OtDetails details) async {
    await _call();
    ot = (
      fullName: details.fullName,
      credentials: details.credentials,
      phone: details.phone,
      email: details.email,
      photo: details.photo,
      clinic: ot.clinic,
    );
  }

  @override
  Future<List<PatientListRow>> patients() async {
    await _call();
    return [
      for (final p in patientsById.values)
        (
          profile: p.profile,
          planHistory: [...p.planHistory],
          runs: [for (final r in p.runs.values) r.run],
        ),
    ];
  }

  @override
  Future<({PatientProfile profile, String setupPin})> createPatient({
    required String fullName,
    required DateTime birthday,
    required DateTime startDate,
    Uint8List? photo,
  }) async {
    await _call();
    final last = patientsById.keys
        .map((id) => int.parse(id.substring(2)))
        .fold(0, max);
    final profile = (
      patientId: 'P-${'${last + 1}'.padLeft(3, '0')}',
      fullName: fullName,
      birthday: birthday,
      startDate: startDate,
      photo: photo,
      photoChangedAt: photo == null ? null : DateTime.now(),
    );
    final pin = _newPin();
    patientsById[profile.patientId] = FakePatient(profile, setupPin: pin);
    return (profile: profile, setupPin: pin);
  }

  @override
  Future<void> updatePatient(
    String patientId, {
    required String fullName,
    required DateTime birthday,
    required DateTime startDate,
  }) async {
    await _call();
    final patient = _patient(patientId);
    final p = patient.profile;
    patient.profile = (
      patientId: patientId,
      fullName: fullName,
      birthday: birthday,
      startDate: startDate,
      photo: p.photo,
      photoChangedAt: p.photoChangedAt,
    );
  }

  @override
  Future<String> setupPin(String patientId) async {
    await _call();
    return _patient(patientId).setupPin;
  }

  @override
  Future<String> resetSetupPin(String patientId) async {
    await _call();
    final patient = _patient(patientId);
    var pin = _newPin();
    while (pin == patient.setupPin) {
      pin = _newPin();
    }
    patient.setupPin = pin;
    if (pairedPatientId == patientId) pairedPatientId = null;
    return pin;
  }

  @override
  Future<void> setPlan(String patientId, Plan plan) async {
    await _call();
    _patient(patientId).planHistory
        .add((effectiveFrom: DateTime.now(), plan: plan));
  }

  @override
  Future<void> setOtNote(String patientId, String text) async {
    await _call();
    _patient(patientId).otNote = (text: text, updatedAt: DateTime.now());
  }

  @override
  Future<void> setNextAppointment(String patientId, DateTime? startsAt) async {
    await _call();
    _patient(patientId).nextAppointment = startsAt;
  }
}
