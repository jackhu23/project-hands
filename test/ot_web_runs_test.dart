import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/history_screen.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/ot_web/main.dart';

import 'ot_web_test.dart' show location, pumpApp, three;

/// The demo, cut down to Evelyn's 11 newest runs: spec 03 §8's table.
FakeCloudBackend elevenRuns() {
  final backend = demoBackend()..signedIn = true;
  final runs = backend.patientsById['P-001']!.runs;
  final newest = runs.values.toList()
    ..sort((a, b) => b.run.startedAt.compareTo(a.run.startedAt));
  for (final r in newest.skip(11)) {
    runs.remove(r.run.id);
  }
  return backend;
}

/// Evelyn's run ids, newest first.
List<String> idsNewestFirst(FakeCloudBackend backend) {
  final runs = backend.patientsById['P-001']!.runs.values.toList()
    ..sort((a, b) => b.run.startedAt.compareTo(a.run.startedAt));
  return [for (final r in runs) r.run.id];
}

void main() {
  testWidgets('the Runs tab shows the numbers of spec 03 section 8', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, elevenRuns());

    expect(find.text('72%'), findsOne); // 176 pops of 243 Actions
    expect(find.text('All 11 runs · latest 87%'), findsOne);
    expect(find.text('10 completed · 1 stopped'), findsOne);
    expect(find.text('3 in 11 runs'), findsOne);
    for (final (label, value) in [
      ('Runs, All', '11'),
      ('Runs, Level 2', '7'),
      ('Runs, Level 3', '4'),
      ('Stopped early, Level 3', '1'),
      ('Overlapping touches / run, All', '0.3'),
      ('Overlapping touches / run, Level 2', '0.1'),
      ('Overlapping touches / run, Level 3', '0.5'),
    ]) {
      expect(find.bySemanticsLabel('$label: $value'), findsOne, reason: label);
    }
    semantics.dispose();
  });

  testWidgets('the level filter narrows the table but not the summary', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, elevenRuns());
    expect(find.text('COMPLETED'), findsNWidgets(10));

    await tester.tap(
      find.descendant(
        of: find.byType(LevelFilter),
        matching: find.text('Level 3'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('COMPLETED'), findsNWidgets(3));
    expect(find.text('STOPPED'), findsOne);
    expect(find.bySemanticsLabel('Runs, All: 11'), findsOne);
    expect(find.bySemanticsLabel('Runs, Level 2: 7'), findsOne);
    semantics.dispose();
  });

  testWidgets('a row opens its Run summary at its own URL, without Patient '
      'actions, and Esc closes it', (tester) async {
    final backend = elevenRuns();
    final ids = idsNewestFirst(backend);
    await pumpApp(tester, backend);

    await tester.ensureVisible(find.text('COMPLETED').first);
    await tester.tap(find.text('COMPLETED').first);
    await tester.pumpAndSettle();

    expect(location(tester), '/patients/P-001/runs/${ids.first}');
    expect(find.text('BALLOONS POPPED'), findsOne);
    expect(find.text('Go again'), findsNothing);
    expect(find.text("Back to today's plan"), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(location(tester), '/patients/P-001/runs');
    expect(find.text('BALLOONS POPPED'), findsNothing);
  });

  testWidgets('a deep link reopens the panel, and Older and Newer move '
      'between runs', (tester) async {
    final backend = elevenRuns();
    final ids = idsNewestFirst(backend);
    await pumpApp(tester, backend, at: '/patients/P-001/runs/${ids.first}');

    expect(find.text('BALLOONS POPPED'), findsOne);
    expect(find.byTooltip('Newer run'), findsOne);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.chevron_left),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byTooltip('Older run'));
    await tester.pumpAndSettle();
    expect(location(tester), '/patients/P-001/runs/${ids[1]}');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft); // newer
    await tester.pumpAndSettle();
    expect(location(tester), '/patients/P-001/runs/${ids.first}');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight); // older
    await tester.pumpAndSettle();
    expect(location(tester), '/patients/P-001/runs/${ids[1]}');
  });

  testWidgets('a Patient with no runs sees dashes and the empty message', (
    tester,
  ) async {
    await pumpApp(tester, three(), at: '/patients/P-002/runs');

    expect(
      find.text(
        'No runs yet. Runs appear here after Marcus practises on the tablet.',
      ),
      findsOne,
    );
    expect(find.text('—'), findsNWidgets(4));
    expect(find.text('No appointment set'), findsOne);
  });
}
