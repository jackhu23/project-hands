import 'package:drift/drift.dart';

import '../database.dart';
import '../models.dart';
import '../plan_rules.dart';

/// How a day looks in the Patient profile's 7-day strip.
enum DayMark { done, today, rest, missed }

/// The 7 days up to and including [today], oldest first. A Plan day with
/// items left undone is [DayMark.today] if it is today, else [DayMark.missed];
/// Rest days and days with no Plan are [DayMark.rest].
List<({DateTime date, DayMark mark})> weekStrip(
  List<PlanVersion> history,
  List<ExerciseRunRow> runs,
  DateTime today,
) => [
  for (var back = 6; back >= 0; back--)
    () {
      final date = DateTime(today.year, today.month, today.day - back);
      final p = planProgress(history, runs, date);
      final mark = p.day != PlanDay.planDay
          ? DayMark.rest
          : p.notDone.isEmpty
          ? DayMark.done
          : back == 0
          ? DayMark.today
          : DayMark.missed;
      return (date: date, mark: mark);
    }(),
];

extension PatientProfileData on HandsDatabase {
  /// The paired Patient's profile, again whenever it changes, so a new photo
  /// reaches every screen showing it without a restart. Null once the tablet
  /// is un-paired.
  Stream<PatientProfile?> watchProfile() =>
      select(patientProfiles).watchSingleOrNull().map(
        (p) => p == null
            ? null
            : PatientProfile(
                patientId: p.patientId,
                fullName: p.fullName,
                birthday: p.birthday,
                startDate: p.startDate,
                photo: p.photo,
                photoChangedAt: p.photoChangedAt,
              ),
      );

  /// Saves [photo] as the Patient's photo on this tablet; [CloudDownload]
  /// uploads it.
  Future<void> savePhoto(Uint8List photo) => update(patientProfiles).write(
    PatientProfilesCompanion(
      photo: Value(photo),
      photoChangedAt: Value(DateTime.now()),
    ),
  );
}
