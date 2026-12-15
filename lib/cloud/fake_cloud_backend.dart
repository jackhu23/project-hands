import 'dart:math';
import 'dart:typed_data';

import '../models.dart';
import '../plan_rules.dart';
import 'cloud_backend.dart';

/// One Patient as the fake holds them; tests seed and inspect these.
class FakePatient {
  FakePatient(this.profile, {required this.setupPin});

  PatientProfile profile;
  String setupPin;
  final List<PlanVersion> planHistory = [];
  OtNote? otNote;
  DateTime? nextAppointment;

  /// A tablet is paired to this Patient, besides the one the backend itself
  /// is paired to; for seeding Patient lists.
  bool paired = false;

  /// Uploaded runs by Exercise Run ID.
  final Map<String, RecordedRun> runs = {};
}

/// An in-memory [CloudBackend] for tests and running without a network.
/// It holds one OT and their Patients, and copies what goes in and out so
/// callers can't change what it stores.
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

  /// While true, every call fails as offline.
  bool offline = false;

  final _random = Random();

  Future<void> _call() async {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw CloudException(failure);
    if (offline) throw const CloudException(CloudFailure.offline);
  }

  /// A call only the signed-in OT may make.
  Future<void> _otCall() async {
    await _call();
    if (!signedIn) throw const CloudException(CloudFailure.sessionEnded);
  }

  /// A call the signed-in OT or the Patient's paired tablet may make.
  Future<FakePatient> _patientCall(String patientId) async {
    await _call();
    if (!signedIn) {
      if (pairedPatientId == null) {
        throw const CloudException(CloudFailure.sessionEnded);
      }
      if (pairedPatientId != patientId) {
        throw const CloudException(CloudFailure.denied);
      }
    }
    return _patient(patientId);
  }

  FakePatient _patient(String patientId) =>
      patientsById[patientId] ??
      (throw const CloudException(CloudFailure.denied));

  FakePatient _checkPin(String patientId, String setupPin) {
    final patient = patientsById[patientId];
    if (patient == null || patient.setupPin != setupPin) {
      throw const CloudException(CloudFailure.wrongCredentials);
    }
    return patient;
  }

  String _newPin() => _random.nextInt(1000000).toString().padLeft(6, '0');

  static Uint8List? _copyBytes(Uint8List? b) =>
      b == null ? null : Uint8List.fromList(b);

  static PatientProfile _copyProfile(PatientProfile p) => PatientProfile(
    patientId: p.patientId,
    fullName: p.fullName,
    birthday: p.birthday,
    startDate: p.startDate,
    photo: _copyBytes(p.photo),
    photoChangedAt: p.photoChangedAt,
  );

  static OtDetails _copyOt(OtDetails d, {String? clinic}) => OtDetails(
    fullName: d.fullName,
    credentials: d.credentials,
    phone: d.phone,
    email: d.email,
    photo: _copyBytes(d.photo),
    clinic: clinic ?? d.clinic,
  );

  // The rows are immutable; only the lists need copying.
  static RecordedRun _copyRun(RecordedRun r) => (
    session: r.session,
    run: r.run,
    trials: [...r.trials],
    pauses: [...r.pauses],
    actions: [...r.actions],
    touchSamples: [...r.touchSamples],
  );

  static List<RecordedRun> _oldestFirst(Iterable<RecordedRun> runs) =>
      [...runs]..sort((a, b) => a.run.startedAt.compareTo(b.run.startedAt));

  @override
  Future<PatientProfile> lookUpPatient(
    String patientId,
    String setupPin,
  ) async {
    await _call();
    return _copyProfile(_checkPin(patientId, setupPin).profile);
  }

  @override
  Future<void> pair(String patientId, String setupPin) async {
    await _call();
    _checkPin(patientId, setupPin);
    pairedPatientId = patientId;
  }

  @override
  Future<void> unpair(String setupPin) async {
    await _call();
    final paired = pairedPatientId;
    if (paired == null) throw const CloudException(CloudFailure.sessionEnded);
    _checkPin(paired, setupPin);
    pairedPatientId = null;
  }

  @override
  Future<String?> pairedPatient() async {
    return pairedPatientId;
  }

  @override
  Future<void> uploadRun(RecordedRun run) async {
    await _call();
    final paired = pairedPatientId;
    if (paired == null) throw const CloudException(CloudFailure.sessionEnded);
    if (run.session.patientId != paired || run.run.outcome == null) {
      throw const CloudException(CloudFailure.denied);
    }
    final runs = _patient(paired).runs;
    if (runs.containsKey(run.run.id)) return;
    runs[run.run.id] = _copyRun(run);
    uploads.add(_copyRun(run));
  }

  @override
  Future<void> setPatientPhoto(
    String patientId,
    Uint8List photo,
    DateTime changedAt,
  ) async {
    final patient = await _patientCall(patientId);
    final p = patient.profile;
    if (p.photoChangedAt?.isAfter(changedAt) ?? false) return;
    // As the server does: a date ahead of its clock is stored as now.
    final now = DateTime.now();
    if (changedAt.isAfter(now)) changedAt = now;
    patient.profile = PatientProfile(
      patientId: p.patientId,
      fullName: p.fullName,
      birthday: p.birthday,
      startDate: p.startDate,
      photo: Uint8List.fromList(photo),
      photoChangedAt: changedAt,
    );
  }

  @override
  Future<PatientState> patientState(String patientId) async {
    final patient = await _patientCall(patientId);
    return (
      profile: _copyProfile(patient.profile),
      paired: pairedPatientId == patientId,
      planHistory: [...patient.planHistory],
      otNote: patient.otNote,
      nextAppointment: patient.nextAppointment,
      ot: _copyOt(ot),
    );
  }

  @override
  Future<List<RecordedRun>> runs(String patientId) async {
    final patient = await _patientCall(patientId);
    return [for (final r in _oldestFirst(patient.runs.values)) _copyRun(r)];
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
    signedIn = false;
  }

  @override
  Future<bool> isSignedIn() async {
    return signedIn;
  }

  @override
  Future<OtDetails> otDetails() async {
    await _otCall();
    return _copyOt(ot);
  }

  @override
  Future<void> saveOtDetails(OtDetails details) async {
    await _otCall();
    ot = _copyOt(details, clinic: ot.clinic);
  }

  @override
  Future<List<PatientListRow>> patients() async {
    await _otCall();
    return [
      for (final MapEntry(key: id, value: p) in patientsById.entries)
        (
          profile: _copyProfile(p.profile),
          paired: pairedPatientId == id || p.paired,
          planHistory: [...p.planHistory],
          runs: [for (final r in _oldestFirst(p.runs.values)) r.run],
        ),
    ];
  }

  @override
  Future<({PatientProfile profile, String setupPin})> createPatient({
    required String fullName,
    required DateTime birthday,
    required DateTime startDate,
    Uint8List? photo,
    Plan? plan,
  }) async {
    await _otCall();
    // Checked before anything is made, so a bad Plan creates no Patient.
    if (plan != null && !planIsValid(plan)) {
      throw const CloudException(CloudFailure.denied);
    }
    final last = patientsById.keys
        .map((id) => id.startsWith('P-') ? int.tryParse(id.substring(2)) : null)
        .nonNulls
        .fold(0, max);
    final profile = PatientProfile(
      patientId: 'P-${'${last + 1}'.padLeft(3, '0')}',
      fullName: fullName,
      birthday: birthday,
      startDate: startDate,
      photo: _copyBytes(photo),
      photoChangedAt: photo == null ? null : DateTime.now(),
    );
    final pin = _newPin();
    final patient = FakePatient(profile, setupPin: pin);
    if (plan != null) {
      patient.planHistory.add((effectiveFrom: DateTime.now(), plan: plan));
    }
    patientsById[profile.patientId] = patient;
    return (profile: _copyProfile(profile), setupPin: pin);
  }

  @override
  Future<void> updatePatient(
    String patientId, {
    required String fullName,
    required DateTime birthday,
    required DateTime startDate,
  }) async {
    await _otCall();
    final patient = _patient(patientId);
    final p = patient.profile;
    patient.profile = PatientProfile(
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
    await _otCall();
    return _patient(patientId).setupPin;
  }

  @override
  Future<String> resetSetupPin(String patientId) async {
    await _otCall();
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
    await _otCall();
    _patient(patientId).planHistory
        .add((effectiveFrom: DateTime.now(), plan: plan));
  }

  @override
  Future<void> setOtNote(String patientId, String text) async {
    await _otCall();
    _patient(patientId).otNote = (text: text, updatedAt: DateTime.now());
  }

  @override
  Future<void> setNextAppointment(String patientId, DateTime? startsAt) async {
    await _otCall();
    _patient(patientId).nextAppointment = startsAt;
  }
}
