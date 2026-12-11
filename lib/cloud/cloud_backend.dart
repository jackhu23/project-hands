import 'dart:typed_data';

import '../models.dart';

/// Why a cloud call failed, as the apps need to tell them apart.
enum CloudFailure {
  /// A wrong Patient ID and setup PIN, or OT email and password.
  wrongCredentials,

  /// No connection; try again later.
  offline,

  /// No session: the tablet isn't paired (or was un-paired remotely, as when
  /// the OT reset the setup PIN), or the OT isn't signed in.
  sessionEnded,

  /// Not allowed: a Patient that doesn't exist or this OT or tablet can't
  /// reach, or a run that hasn't ended or isn't the paired Patient's.
  denied,
}

class CloudException implements Exception {
  const CloudException(this.failure);

  final CloudFailure failure;

  @override
  String toString() => 'CloudException(${failure.name})';
}

/// The only door to the network (PRD 0006), used by the tablet and the OT
/// web app. Every call may throw a [CloudException].
abstract interface class CloudBackend {
  // The tablet.

  /// Checks the Patient ID and setup PIN and returns the Patient's profile,
  /// so the OT can confirm it, without pairing.
  Future<PatientProfile> lookUpPatient(String patientId, String setupPin);

  /// Ties this tablet to the Patient.
  Future<void> pair(String patientId, String setupPin);

  /// Needs the Patient's current setup PIN.
  Future<void> unpair(String setupPin);

  /// The Patient ID this tablet is paired to, or null. Reads the local
  /// session, so it works offline and never throws.
  Future<String?> pairedPatient();

  /// Stores one ended Exercise Run; uploading the same IDs again is a no-op.
  Future<void> uploadRun(RecordedRun run);

  /// Replaces the photo unless the stored one changed after [changedAt].
  /// Both the tablet and the OT web app call it.
  Future<void> setPatientPhoto(
    String patientId,
    Uint8List photo,
    DateTime changedAt,
  );

  // Both apps: the tablet reads its paired Patient, the OT their Patients.

  Future<PatientState> patientState(String patientId);

  /// The Patient's ended Exercise Runs, oldest first.
  Future<List<RecordedRun>> runs(String patientId);

  // The OT web app.

  Future<void> signIn(String email, String password);

  /// Clears the local session, so it works offline and never throws.
  Future<void> signOut();

  /// Reads the local session, so it works offline and never throws.
  Future<bool> isSignedIn();

  Future<OtDetails> otDetails();

  /// The Clinic can't be changed here.
  Future<void> saveOtDetails(OtDetails details);

  Future<List<PatientListRow>> patients();

  /// Assigns the next Patient ID and a new setup PIN. With a [plan], it is
  /// saved in the same call: if it fails, no Patient is created.
  Future<({PatientProfile profile, String setupPin})> createPatient({
    required String fullName,
    required DateTime birthday,
    required DateTime startDate,
    Uint8List? photo,
    Plan? plan,
  });

  Future<void> updatePatient(
    String patientId, {
    required String fullName,
    required DateTime birthday,
    required DateTime startDate,
  });

  Future<String> setupPin(String patientId);

  /// Returns the new PIN and un-pairs the Patient's tablet.
  Future<String> resetSetupPin(String patientId);

  /// Adds a Plan version taking effect now.
  Future<void> setPlan(String patientId, Plan plan);

  Future<void> setOtNote(String patientId, String text);

  /// Null clears it.
  Future<void> setNextAppointment(String patientId, DateTime? startsAt);
}
