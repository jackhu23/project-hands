import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/database.dart';
import 'package:hands/models.dart';

import 'test_app.dart';

void main() {
  test(
    'streak uses only the paired patient and does not count another patient',
    () async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final template = evelynState();
      final state = (
        profile: template.profile,
        paired: true,
        planHistory: <PlanVersion>[
          (
            effectiveFrom: DateTime(2026, 12, 9),
            plan: Plan(
              weekdays: {for (var d = 1; d <= 7; d++) d},
              items: [
                (
                  exercise: 'Balloon Touch',
                  difficultyLevel: 1,
                  trials: 1,
                  runs: 1,
                ),
              ],
            ),
          ),
        ],
        otNote: template.otNote,
        nextAppointment: template.nextAppointment,
        ot: template.ot,
      );
      await db.cachePatientState(state);
      await db
          .into(db.patients)
          .insert(PatientRow(id: 'P-002', createdAt: DateTime(2026)));
      Future<void> addRun(String id, String patientId, DateTime at) async {
        await db
            .into(db.sessions)
            .insert(
              SessionRow(
                id: 's$id',
                patientId: patientId,
                startedAt: at,
                endedAt: at,
              ),
            );
        await db
            .into(db.exerciseRuns)
            .insert(
              ExerciseRunRow(
                id: id,
                sessionId: 's$id',
                exercise: 'Balloon Touch',
                difficultyLevel: 1,
                balloonCount: 1,
                areaWidth: 800,
                areaHeight: 600,
                startedAt: at,
                endedAt: at,
                outcome: RunOutcome.completed,
              ),
            );
      }

      await addRun('yesterday', 'P-001', DateTime(2026, 12, 9, 10));
      await addRun('other', 'P-002', DateTime(2026, 12, 10, 10));
      expect(
        await db.currentPlanStreak('P-001', today: DateTime(2026, 12, 10, 12)),
        (hasPlan: true, days: 1),
      );
      expect(
        await db.currentPlanStreak('P-002', today: DateTime(2026, 12, 10, 12)),
        isNull,
      );
      await addRun('today', 'P-001', DateTime(2026, 12, 10, 11));
      expect(
        await db.currentPlanStreak('P-001', today: DateTime(2026, 12, 10, 12)),
        (hasPlan: true, days: 2),
      );
    },
  );

  test(
    'an empty cached plan returns no plan rather than an invented streak',
    () async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final template = evelynState();
      await db.cachePatientState((
        profile: template.profile,
        paired: true,
        planHistory: <PlanVersion>[],
        otNote: null,
        nextAppointment: null,
        ot: template.ot,
      ));
      expect(await db.currentPlanStreak('P-001'), (hasPlan: false, days: null));
    },
  );
}
