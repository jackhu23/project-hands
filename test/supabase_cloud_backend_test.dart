import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/supabase_cloud_backend.dart';
import 'package:hands/database.dart';

import 'fake_cloud_backend_test.dart' show endedRun;

// The Supabase backend itself talks to the network and is checked by hand
// (tool/supabase_check.dart); these cover the pure mapping it relies on.
void main() {
  final run = endedRun('r1', start: DateTime(2026, 12, 8, 9, 12, 0, 123, 456));

  test('a recorded row goes up as its cloud columns, with UTC times', () {
    final row = toCloudRow(run.run);
    expect(row['session_id'], 's-r1');
    expect(row['area_width'], 1000);
    expect(row['outcome'], 'completed');
    expect(row['started_at'], run.run.startedAt.toUtc().toIso8601String());
    expect(row['started_at'], endsWith('.123456Z'));
  });

  test('every recorded row comes back from the cloud unchanged', () {
    // The cloud sends whole doubles as JSON integers.
    final runRow = toCloudRow(run.run)..['area_width'] = 1000;
    expect(fromCloudRow(ExerciseRunRow.fromJson, runRow), run.run);
    expect(
      fromCloudRow(SessionRow.fromJson, toCloudRow(run.session)),
      run.session,
    );
    expect(
      fromCloudRow(TrialRow.fromJson, toCloudRow(run.trials.single)),
      run.trials.single,
    );
    expect(
      fromCloudRow(ActionRow.fromJson, toCloudRow(run.actions.single)),
      run.actions.single,
    );
    final sample = run.touchSamples.first;
    expect(fromCloudRow(TouchSampleRow.fromJson, toCloudRow(sample)), sample);
    final pause = PauseRow(
      exerciseRunId: 'r1',
      number: 1,
      pausedAt: DateTime(2026, 12, 8, 9, 12, 30),
    );
    expect(fromCloudRow(PauseRow.fromJson, toCloudRow(pause)), pause);
  });

  test("a Patient's sign-in email and Patient ID map both ways", () {
    expect(patientEmail('P-004'), 'p-004@patients.hands.invalid');
    expect(patientIdOfEmail('p-004@patients.hands.invalid'), 'P-004');
    expect(patientIdOfEmail('dana.whitfield@example.com'), isNull);
    expect(patientIdOfEmail(null), isNull);
  });
}
