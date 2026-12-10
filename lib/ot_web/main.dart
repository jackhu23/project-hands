import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import '../cloud/fake_cloud_backend.dart';
import '../database.dart';
import '../models.dart';
import 'ot_web_app.dart';

/// The OT web app's entry point:
/// `fvm flutter run -d chrome -t lib/ot_web/main.dart`.
void main() {
  // Plain paths (/patients/P-001/runs), not #/, so links survive a reload.
  usePathUrlStrategy();
  final backend = demoBackend();
  runApp(
    OtWebApp(
      backend: backend,
      clinic: backend.ot.clinic,
      initialLocation: startLocation(Uri.base),
    ),
  );
}

/// The route a page load opens: the URL's path and query, so a reload of
/// `/sign-in?from=...` still knows where to go after sign-in.
String startLocation(Uri url) =>
    Uri(path: url.path, query: url.hasQuery ? url.query : null).toString();

// shortcut: the fake with synthetic demo data stands in for Supabase, so a
// reload signs the OT out; swap in the Supabase backend with #77.
/// Dana's demo account: sign in with dana.whitfield@example.com and
/// `demo-password`.
FakeCloudBackend demoBackend() {
  final backend = FakeCloudBackend(
    ot: const OtDetails(
      fullName: 'Dana Whitfield',
      credentials: 'OTR/L',
      phone: '(217) 555-0142',
      email: 'dana.whitfield@example.com',
      clinic: 'Demo Hand Therapy Clinic, Urbana',
    ),
    otPassword: 'demo-password',
  );
  for (final (id, name, born, started) in [
    ('P-001', 'Evelyn Hart', DateTime(1952, 3, 14), DateTime(2026, 10, 2)),
    ('P-002', 'Marcus Bell', DateTime(1961, 7, 30), DateTime(2026, 11, 18)),
    ('P-003', 'Rosa Delgado', DateTime(1948, 1, 5), DateTime(2026, 9, 9)),
  ]) {
    backend.patientsById[id] = FakePatient(
      PatientProfile(
        patientId: id,
        fullName: name,
        birthday: born,
        startDate: started,
      ),
      setupPin: '482913',
    );
  }
  _seedActivity(backend, DateTime.now());
  return backend;
}

/// README §5's Plans, runs and Streaks, counted back from [now]: Evelyn
/// 1 of 3 done today with a 12-day Streak, Marcus with no Plan and inactive
/// for 4 days, Rosa on Mon/Wed/Fri with a 4-day Streak.
void _seedActivity(FakeCloudBackend backend, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  DateTime daysAgo(int n, [int hour = 0, int minute = 0]) =>
      DateTime(today.year, today.month, today.day - n, hour, minute);
  const exercise = 'Balloon Touch';
  var n = 0;
  void add(String id, DateTime startedAt, int level, int trials) {
    final runId = 'demo-${++n}';
    final endedAt = startedAt.add(const Duration(minutes: 1));
    backend.patientsById[id]!.runs[runId] = (
      session: SessionRow(
        id: 's-$runId',
        patientId: id,
        startedAt: startedAt,
        endedAt: endedAt,
      ),
      run: ExerciseRunRow(
        id: runId,
        sessionId: 's-$runId',
        exercise: exercise,
        difficultyLevel: level,
        balloonCount: trials,
        areaWidth: 1280,
        areaHeight: 800,
        startedAt: startedAt,
        endedAt: endedAt,
        outcome: RunOutcome.completed,
      ),
      trials: const [],
      pauses: const [],
      actions: const [],
      touchSamples: const [],
    );
  }

  final evelyn = backend.patientsById['P-001']!;
  evelyn.planHistory.add((
    effectiveFrom: daysAgo(12),
    plan: Plan(
      weekdays: {1, 2, 3, 4, 5, 6, 7},
      items: const [
        (exercise: exercise, difficultyLevel: 2, trials: 20, runs: 2),
        (exercise: exercise, difficultyLevel: 3, trials: 10, runs: 1),
      ],
    ),
  ));
  for (var d = 1; d <= 12; d++) {
    add('P-001', daysAgo(d, 9), 2, 20);
    add('P-001', daysAgo(d, 9, 10), 2, 20);
    add('P-001', daysAgo(d, 9, 20), 3, 10);
  }
  // Ended 2 hours ago, but never before today.
  final recent = now.subtract(const Duration(hours: 2, minutes: 1));
  add('P-001', recent.isBefore(today) ? today : recent, 2, 20);

  add('P-002', now.subtract(const Duration(days: 4, minutes: 1)), 1, 10);

  final rosaDays = [
    for (var d = 1; d <= 14; d++)
      if (const [1, 3, 5].contains(daysAgo(d).weekday)) d,
  ].take(4);
  backend.patientsById['P-003']!.planHistory.add((
    effectiveFrom: daysAgo(rosaDays.last),
    plan: Plan(
      weekdays: {1, 3, 5},
      items: const [
        (exercise: exercise, difficultyLevel: 2, trials: 10, runs: 1),
      ],
    ),
  ));
  for (final d in rosaDays) {
    add('P-003', daysAgo(d, 10), 2, 10);
  }
}
