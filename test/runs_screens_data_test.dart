import 'package:flutter/material.dart' hide Action;
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/history_screen.dart';
import 'package:hands/balloon_touch/run_summary_screen.dart';
import 'package:hands/balloon_touch/session.dart';
import 'package:hands/database.dart';
import 'package:hands/theme.dart';

/// One synthetic completed Exercise Run of two popped balloons, built in
/// memory with no database.
RunRecord _run() {
  final start = DateTime(2026, 11, 27, 14, 5);
  TrialRow trial(int n) => TrialRow(
    id: 't$n',
    exerciseRunId: 'run',
    number: n,
    centerX: 200.0 * n,
    centerY: 300,
    bodyWidth: 120,
    bodyHeight: 150,
    zone: 1,
    presentedAt: start.add(Duration(seconds: n)),
    completedAt: start.add(Duration(seconds: n, milliseconds: 800)),
    status: TrialStatus.completed,
  );
  ActionRow pop(int n) => ActionRow(
    id: 'a$n',
    trialId: 't$n',
    touchdownAt: start.add(Duration(seconds: n, milliseconds: 800)),
    liftOffAt: start.add(Duration(seconds: n, milliseconds: 800)),
    outcome: ActionOutcome.pop,
  );
  return (
    run: ExerciseRunRow(
      id: 'run',
      sessionId: 'session',
      exercise: 'Balloon Touch',
      difficultyLevel: 2,
      balloonCount: 2,
      areaWidth: 1000,
      areaHeight: 600,
      startedAt: start,
      endedAt: start.add(const Duration(seconds: 5)),
      outcome: RunOutcome.completed,
    ),
    trials: [trial(1), trial(2)],
    actions: [pop(1), pop(2)],
    pauses: const [],
  );
}

/// Opens [screen] over a blank page on a landscape tablet.
Future<void> _open(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(theme: handsTheme, home: const Scaffold()),
  );
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(MaterialPageRoute<void>(builder: (_) => screen));
  await tester.pumpAndSettle();
}

/// Opens All runs with [runs] passed straight in.
Future<void> _openAllRuns(
  WidgetTester tester,
  List<RunRecord> runs, {
  bool patientActions = true,
}) => _open(
  tester,
  AllRunsScreen(
    runs: () async => runs,
    missLiftOffs: (_) async => const [],
    patientActions: patientActions,
  ),
);

/// Opens the Run summary of [_run] as it shows straight after the run.
Future<void> _openAfterRun(
  WidgetTester tester, {
  required VoidCallback onBack,
  VoidCallback? onGoAgain,
  VoidCallback? onBackToPlan,
}) => _open(
  tester,
  RunSummaryScreen(
    runs: () async => [_run()],
    missLiftOffs: (_) async => const [],
    runId: 'run',
    onBack: onBack,
    onGoAgain: onGoAgain,
    onBackToPlan: onBackToPlan,
  ),
);

final _rows = find.bySemanticsLabel(RegExp(r'Opens run summary\.$'));
final _goAgain = find.text('Go again');
final _backToPlan = find.text("Back to today's plan");

void main() {
  testWidgets('All runs and Run summary show runs passed in directly', (
    tester,
  ) async {
    await _openAllRuns(tester, [_run()]);
    expect(find.text('All runs'), findsOneWidget);
    expect(_rows, findsOneWidget);

    await tester.tap(_rows);
    await tester.pumpAndSettle();
    expect(find.text('Balloon Touch results'), findsOneWidget);
    // No otNote loader, as in the OT web app: no card.
    expect(find.text('FROM YOUR THERAPIST'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^Balloon 2, ')), findsWidgets);
    expect(_backToPlan, findsOneWidget);

    await tester.tap(find.byTooltip('Back to all runs'));
    await tester.pumpAndSettle();
    expect(find.text('All runs'), findsOneWidget);
  });

  testWidgets('All runs offers Go to Practice with Patient actions', (
    tester,
  ) async {
    await _openAllRuns(tester, const []);
    expect(find.text('Go to Practice'), findsOneWidget);
  });

  testWidgets('All runs hides Go to Practice without Patient actions', (
    tester,
  ) async {
    await _openAllRuns(tester, const [], patientActions: false);
    expect(find.textContaining('No runs yet'), findsOneWidget);
    expect(find.text('Go to Practice'), findsNothing);
  });

  testWidgets(
    "with Patient actions hidden, All runs' Run summary has no Back to "
    "today's plan or Go again",
    (tester) async {
      await _openAllRuns(tester, [_run()], patientActions: false);
      await tester.tap(_rows);
      await tester.pumpAndSettle();
      expect(find.text('Balloon Touch results'), findsOneWidget);
      expect(_backToPlan, findsNothing);
      expect(_goAgain, findsNothing);
    },
  );

  testWidgets('after a run, Go again and Back to today\'s plan call back', (
    tester,
  ) async {
    final called = <String>[];
    await _openAfterRun(
      tester,
      onBack: () => called.add('back'),
      onGoAgain: () => called.add('go again'),
      onBackToPlan: () => called.add('plan'),
    );
    await tester.tap(_goAgain);
    await tester.tap(_backToPlan);
    await tester.tap(find.byTooltip('Back to my progress'));
    expect(called, ['go again', 'plan', 'back']);
  });

  testWidgets('after a run with Patient actions hidden, neither button shows', (
    tester,
  ) async {
    var back = false;
    await _openAfterRun(tester, onBack: () => back = true);
    expect(find.text('Balloon Touch results'), findsOneWidget);
    expect(_goAgain, findsNothing);
    expect(_backToPlan, findsNothing);

    await tester.tap(find.byTooltip('Back to my progress'));
    expect(back, isTrue);
  });
}
