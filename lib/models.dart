import 'package:flutter/foundation.dart';

import 'database.dart';

/// A Patient's personal details, kept apart from their recorded data.
@immutable
class PatientProfile {
  const PatientProfile({
    required this.patientId,
    required this.fullName,
    required this.birthday,
    required this.startDate,
    this.photo,
    this.photoChangedAt,
  });

  final String patientId;
  final String fullName;
  final DateTime birthday;
  final DateTime startDate;
  final Uint8List? photo;

  /// When the photo last changed; the latest change wins (ADR 0003).
  final DateTime? photoChangedAt;

  @override
  bool operator ==(Object other) =>
      other is PatientProfile &&
      other.patientId == patientId &&
      other.fullName == fullName &&
      other.birthday == birthday &&
      other.startDate == startDate &&
      listEquals(other.photo, photo) &&
      other.photoChangedAt == photoChangedAt;

  @override
  int get hashCode => Object.hash(
    patientId,
    fullName,
    birthday,
    startDate,
    photo == null ? null : Object.hashAll(photo!),
    photoChangedAt,
  );
}

/// One line of a Plan: [runs] Plan items of the same settings.
typedef PlanItem = ({
  String exercise,
  int difficultyLevel,
  int trials,
  int runs,
});

/// What an OT sets for a Patient. [weekdays] are `DateTime.monday` to
/// `DateTime.sunday`; a Plan with no items is a cleared Plan.
@immutable
class Plan {
  /// Keeps unmodifiable copies, so a held Plan and its hash never change.
  Plan({required Set<int> weekdays, required List<PlanItem> items})
    : weekdays = Set.unmodifiable(weekdays),
      items = List.unmodifiable(items);

  final Set<int> weekdays;
  final List<PlanItem> items;

  @override
  bool operator ==(Object other) =>
      other is Plan &&
      setEquals(other.weekdays, weekdays) &&
      listEquals(other.items, items);

  @override
  int get hashCode =>
      Object.hash(Object.hashAllUnordered(weekdays), Object.hashAll(items));
}

/// A Plan as saved at [effectiveFrom]; a change adds a version rather than
/// overwriting, so past days keep the Plan they had.
typedef PlanVersion = ({DateTime effectiveFrom, Plan plan});

/// The one current message an OT leaves for one Patient.
typedef OtNote = ({String text, DateTime updatedAt});

/// The OT's own details, with their Clinic, as the Patient sees them.
@immutable
class OtDetails {
  const OtDetails({
    required this.fullName,
    required this.credentials,
    required this.phone,
    required this.email,
    this.photo,
    required this.clinic,
  });

  final String fullName;
  final String credentials;
  final String phone;
  final String email;
  final Uint8List? photo;
  final String clinic;

  @override
  bool operator ==(Object other) =>
      other is OtDetails &&
      other.fullName == fullName &&
      other.credentials == credentials &&
      other.phone == phone &&
      other.email == email &&
      listEquals(other.photo, photo) &&
      other.clinic == clinic;

  @override
  int get hashCode => Object.hash(
    fullName,
    credentials,
    phone,
    email,
    photo == null ? null : Object.hashAll(photo!),
    clinic,
  );
}

/// Everything the OT sets for one Patient, oldest Plan version first, and
/// whether their tablet is paired.
typedef PatientState = ({
  PatientProfile profile,
  bool paired,
  List<PlanVersion> planHistory,
  OtNote? otNote,
  DateTime? nextAppointment,
  OtDetails ot,
});

/// A row of the OT's Patient list, with what today's progress, the Streak
/// and last active are computed from, oldest first.
typedef PatientListRow = ({
  PatientProfile profile,
  bool paired,
  List<PlanVersion> planHistory,
  List<ExerciseRunRow> runs,
});

/// An ended Exercise Run with everything recorded in it, as uploaded.
typedef RecordedRun = ({
  SessionRow session,
  ExerciseRunRow run,
  List<TrialRow> trials,
  List<PauseRow> pauses,
  List<ActionRow> actions,
  List<TouchSampleRow> touchSamples,
});
