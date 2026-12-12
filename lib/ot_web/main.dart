import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import '../cloud/fake_cloud_backend.dart';
import '../cloud/supabase_cloud_backend.dart';
import '../database.dart';
import '../balloon_touch/session.dart';
import '../models.dart';
import 'ot_web_app.dart';

/// The OT web app's entry point, on the hosted Supabase project:
/// `fvm flutter run -d chrome -t lib/ot_web/main.dart
/// --dart-define-from-file=config/supabase.json`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Plain paths (/patients/P-001/runs), not #/, so links survive a reload.
  usePathUrlStrategy();
  final backend = await SupabaseCloudBackend.initialize();
  runApp(
    OtWebApp(
      backend: backend,
      // shortcut: the sign-in page can't read the Clinic before sign-in, so
      // it names the one demo Clinic; read it per deployment if there are more.
      clinic: 'Demo Hand Therapy Clinic, Urbana',
      initialLocation: startLocation(Uri.base),
    ),
  );
}

/// The route a page load opens: the URL's path and query, so a reload of
/// `/sign-in?from=...` still knows where to go after sign-in.
String startLocation(Uri url) =>
    Uri(path: url.path, query: url.hasQuery ? url.query : null).toString();

/// The fake with Dana's synthetic demo data, for the web app's tests: sign
/// in with dana.whitfield@example.com and `demo-password`.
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
    )..paired = true;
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
  void add(
    String id,
    DateTime startedAt,
    int level,
    int trials, {
    int? pops,
    int misses = 2,
    int overlapping = 0,
    Duration length = const Duration(minutes: 1),
  }) {
    final runId = 'demo-${++n}';
    final endedAt = startedAt.add(length);
    final popped = pops ?? trials;
    final trialRows = <TrialRow>[];
    final actions = <ActionRow>[];
    final samples = <TouchSampleRow>[];
    void act(TrialRow t, ActionOutcome outcome, int at) {
      final touchdown = t.presentedAt.add(Duration(milliseconds: at));
      final a = ActionRow(
        id: '$runId-a${actions.length}',
        trialId: t.id,
        touchdownAt: touchdown,
        liftOffAt: touchdown.add(const Duration(milliseconds: 120)),
        outcome: outcome,
      );
      actions.add(a);
      samples.add(
        TouchSampleRow(
          actionId: a.id,
          sequence: 0,
          time: touchdown,
          // Misses lift off beside the balloon.
          x: t.centerX + (outcome == ActionOutcome.miss ? 90 : 0),
          y: t.centerY,
          pressure: 0.5,
          kind: TouchKind.finger,
        ),
      );
    }

    // A Trial per popped balloon; the Misses and Overlapping Touches fall on
    // the first Trials.
    for (var i = 1; i <= popped; i++) {
      final t = TrialRow(
        id: '$runId-t$i',
        exerciseRunId: runId,
        number: i,
        centerX: 1280 * i / (trials + 1),
        centerY: 400.0 + 80 * (i % 3 - 1),
        bodyWidth: 80,
        bodyHeight: 100,
        zone: 1 + i % level,
        presentedAt: startedAt.add(Duration(seconds: i)),
        completedAt: startedAt.add(Duration(seconds: i + 1)),
        status: TrialStatus.completed,
      );
      trialRows.add(t);
      if (i <= misses) act(t, ActionOutcome.miss, 300);
      if (i <= overlapping) act(t, ActionOutcome.overlappingTouch, 500);
      act(t, ActionOutcome.pop, 1000 + 40 * i);
    }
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
        outcome: popped < trials ? RunOutcome.stopped : RunOutcome.completed,
      ),
      trials: trialRows,
      pauses: const [],
      actions: actions,
      touchSamples: samples,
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
  // The last three days are spec 03 section 8's table, then nine ordinary
  // days.
  Duration m(int min, int sec) => Duration(minutes: min, seconds: sec);
  for (var d = 4; d <= 12; d++) {
    final w = d % 4;
    add('P-001', daysAgo(d, 9), 2, 20, misses: 4 + w, length: m(1, 15));
    add('P-001', daysAgo(d, 9, 10), 2, 20, misses: 5 + w, length: m(1, 15));
    add('P-001', daysAgo(d, 9, 20), 3, 10, misses: 3 + w, length: m(0, 45));
  }
  add('P-001', daysAgo(3, 15, 2), 2, 20, misses: 9, length: m(1, 18));
  add('P-001', daysAgo(3, 15, 8), 2, 20, misses: 8, length: m(1, 14));
  add('P-001', daysAgo(3, 15, 15), 3, 10, misses: 6, length: m(0, 48));
  add('P-001', daysAgo(2, 9, 50), 2, 20, misses: 9, length: m(1, 20));
  add('P-001', daysAgo(2, 9, 58), 2, 20, misses: 7, length: m(1, 15));
  add(
    'P-001',
    daysAgo(2, 10, 5),
    3,
    10,
    pops: 6,
    misses: 5,
    overlapping: 1,
    length: m(0, 35),
  );
  add('P-001', daysAgo(2, 10, 9), 3, 10, misses: 5, length: m(0, 44));
  add('P-001', daysAgo(1, 16, 22), 2, 20, misses: 6, length: m(1, 12));
  add('P-001', daysAgo(1, 16, 31), 2, 20, misses: 5, length: m(1, 10));
  add(
    'P-001',
    daysAgo(1, 16, 40),
    3,
    10,
    misses: 4,
    overlapping: 1,
    length: m(0, 41),
  );
  // Ended 2 hours ago, but never before today.
  final length = m(1, 4);
  final recent = now.subtract(const Duration(hours: 2) + length);
  add(
    'P-001',
    recent.isBefore(today) ? today : recent,
    2,
    20,
    misses: 3,
    overlapping: 1,
    length: length,
  );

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
