import 'dart:typed_data';

import 'database.dart';

/// A Patient's personal details, kept apart from their recorded data.
typedef PatientProfile = ({
  String patientId,
  String fullName,
  DateTime birthday,
  DateTime startDate,
  Uint8List? photo,

  /// When the photo last changed; the latest change wins (ADR 0003).
  DateTime? photoChangedAt,
});

/// One line of a Plan: [runs] Plan items of the same settings.
typedef PlanItem = ({
  String exercise,
  int difficultyLevel,
  int trials,
  int runs,
});

/// What an OT sets for a Patient. [weekdays] are `DateTime.monday` to
/// `DateTime.sunday`; a Plan with no items is a cleared Plan.
typedef Plan = ({Set<int> weekdays, List<PlanItem> items});

/// A Plan as saved at [effectiveFrom]; a change adds a version rather than
/// overwriting, so past days keep the Plan they had.
typedef PlanVersion = ({DateTime effectiveFrom, Plan plan});

/// The one current message an OT leaves for one Patient.
typedef OtNote = ({String text, DateTime updatedAt});

/// The OT's own details, with their Clinic, as the Patient sees them.
typedef OtDetails = ({
  String fullName,
  String credentials,
  String phone,
  String email,
  Uint8List? photo,
  String clinic,
});

/// Everything the OT sets for one Patient, oldest Plan version first.
typedef PatientState = ({
  PatientProfile profile,
  List<PlanVersion> planHistory,
  OtNote? otNote,
  DateTime? nextAppointment,
  OtDetails ot,
});

/// A row of the OT's Patient list, with what today's progress, the Streak
/// and last active are computed from.
typedef PatientListRow = ({
  PatientProfile profile,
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
