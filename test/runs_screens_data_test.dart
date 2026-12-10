import 'package:flutter/material.dart' hide Action;
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/history_screen.dart';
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

/// Opens All runs over a blank page, with [runs] passed straight in.
Future<void> _openAllRuns(
  WidgetTester tester,
  List<RunRecord> runs, {
  bool patientActions = true,
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(theme: handsTheme, home: const Scaffold()),
  );
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(
        MaterialPageRoute<void>(
          builder: (_) => AllRunsScreen(
            runs: () async => runs,
            missLiftOffs: (_) async => const [],
            patientActions: patientActions,
          ),
        ),
      );
  await tester.pumpAndSettle();
}

final _rows = find.bySemanticsLabel(RegExp(r'Opens run summary\.$'));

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
    expect(find.bySemanticsLabel(RegExp('^Balloon 2, ')), findsWidgets);

    await tester.tap(find.byTooltip('Back to all runs'));
    await tester.pumpAndSettle();
    expect(find.text('All runs'), findsOneWidget);
  });

  testWidgets('with Patient-only actions hidden, Go to Practice is gone', (
    tester,
  ) async {
    await _openAllRuns(tester, const [], patientActions: false);
    expect(find.textContaining('No runs yet'), findsOneWidget);
    expect(find.text('Go to Practice'), findsNothing);
  });

  testWidgets(
    "with Patient-only actions hidden, Back to today's plan and Go again are "
    'gone',
    (tester) async {
      await _openAllRuns(tester, [_run()], patientActions: false);
      await tester.tap(_rows);
      await tester.pumpAndSettle();
      expect(find.text('Balloon Touch results'), findsOneWidget);
      expect(find.text("Back to today's plan"), findsNothing);
      expect(find.text('Go again'), findsNothing);
    },
  );
}
