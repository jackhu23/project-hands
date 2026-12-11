import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/history_screen.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/ot_web/main.dart';
import 'package:hands/ot_web/runs_tab.dart';
import 'package:hands/balloon_touch/run_summary_screen.dart';

import 'ot_web_test.dart' show location, pumpApp, run, three, visit;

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

/// The labels a screen reader can reach: the semantics tree, which drops
/// what a barrier blocks.
List<String> semanticsLabels(WidgetTester tester) {
  final labels = <String>[];
  void walk(SemanticsNode n) {
    labels.add(n.label);
    n.visitChildren((c) {
      walk(c);
      return true;
    });
  }

  // ignore: deprecated_member_use
  walk(tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!);
  return labels;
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

  testWidgets('the panel traps Tab and Esc returns focus to the row', (
    tester,
  ) async {
    final backend = elevenRuns();
    await pumpApp(tester, backend);
    final row = find.text('COMPLETED').first;
    await tester.ensureVisible(row);
    // Focus the row as Tab would, and open it with Enter.
    final opener = Focus.of(tester.element(row));
    opener.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('BALLOONS POPPED'), findsOne);

    for (var i = 0; i < 12; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focus = FocusManager.instance.primaryFocus!.context!;
      expect(
        focus.findAncestorWidgetOfExactType<RunSummaryScreen>(),
        isNotNull,
        reason: 'Tab $i left the panel',
      );
    }
    // Esc still works after Tab went round.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('BALLOONS POPPED'), findsNothing);
    expect(FocusManager.instance.primaryFocus, opener);
  });

  testWidgets('the panel blocks the page behind it for assistive tech', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final backend = elevenRuns();
    await pumpApp(tester, backend);
    expect(semanticsLabels(tester), contains('Edit Plan · every day'));

    await visit(
      tester,
      '/patients/P-001/runs/${idsNewestFirst(backend).first}',
    );

    expect(semanticsLabels(tester), isNot(contains('Edit Plan · every day')));
    semantics.dispose();
  });

  testWidgets('the panel header names the run and has a close button', (
    tester,
  ) async {
    final backend = elevenRuns();
    final ids = idsNewestFirst(backend);
    await pumpApp(tester, backend, at: '/patients/P-001/runs/${ids.first}');

    expect(find.text('BALLOON TOUCH · RUN SUMMARY'), findsOne);
    expect(
      find.textContaining(RegExp(r'^\w{3} \d+, \d{4} · .* · Level 2$')),
      findsOne,
    );

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(location(tester), '/patients/P-001/runs');
  });

  testWidgets('Accuracy over time opens at the newest run', (tester) async {
    final backend = demoBackend()..signedIn = true;
    await pumpApp(tester, backend);

    final newest = idsNewestFirst(backend).first;
    final chart = tester.getRect(find.byKey(chartKey));
    final bar = tester.getRect(find.byKey(ValueKey(newest)));
    expect(bar.right, lessThanOrEqualTo(chart.right));
  });

  testWidgets('the chart shows the last 30 runs only', (tester) async {
    await pumpApp(tester, demoBackend()..signedIn = true); // 38 runs

    final labels = find.byWidgetPredicate(
      (w) => w is Text && RegExp(r'^\d+\nL\d$').hasMatch(w.data ?? ''),
    );
    expect(labels, findsNWidgets(30));
  });

  testWidgets('Show more adds the next 50 runs', (tester) async {
    final backend = three();
    final runs = backend.patientsById['P-001']!.runs;
    final start = DateTime(2026, 12, 1);
    for (var i = 0; i < 60; i++) {
      runs['r$i'] = run('r$i', start.add(Duration(hours: i)));
    }
    await pumpApp(tester, backend);
    expect(find.text('COMPLETED'), findsNWidgets(50));

    await tester.ensureVisible(find.text('Show more'));
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();

    expect(find.text('COMPLETED'), findsNWidgets(60));
    expect(find.text('Show more'), findsNothing);
  });

  testWidgets("the rail shows today's Plan and the Streak", (tester) async {
    await pumpApp(tester, demoBackend()..signedIn = true);

    final kpi = find.ancestor(
      of: find.text('PLAN DAYS FINISHED'),
      matching: find.byType(Container),
    );
    expect(find.descendant(of: kpi.first, matching: find.text('12')), findsOne);
    expect(find.text('1 of 3'), findsOne);
    expect(find.text('Level 2 · 20 balloons'), findsNWidgets(2));
    expect(find.text('Level 3 · 10 balloons'), findsOne);
    expect(find.text('NEXT'), findsOne);
    expect(find.text('Edit Plan · every day'), findsOne);
  });

  testWidgets('the rail shows the appointment and the note', (tester) async {
    final backend = three();
    final p = backend.patientsById['P-001']!;
    p.nextAppointment = DateTime(2026, 12, 17, 10, 30);
    p.otNote = (
      text: 'Keep your wrist resting on the table.',
      updatedAt: DateTime(2026, 12, 5, 12),
    );
    await pumpApp(tester, backend);

    expect(find.text('Thu, Dec 17 · 10:30 AM'), findsOne);
    expect(find.text('Keep your wrist resting on the table.'), findsOne);
    expect(find.text('Updated Dec 5'), findsOne);
    expect(find.text('YOUR NOTE TO EVELYN'), findsOne);
  });

  for (final (name, id) in [
    ('an unknown run', 'nope'),
    ("another Patient's run", 'P-002'),
  ]) {
    testWidgets('a deep link to $name says so and Esc closes it', (
      tester,
    ) async {
      final backend = demoBackend()..signedIn = true;
      final other = id == 'nope'
          ? id
          : backend.patientsById['P-002']!.runs.keys.first;
      await pumpApp(tester, backend, at: '/patients/P-001/runs/$other');

      expect(find.text("This run couldn't be found."), findsOne);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(location(tester), '/patients/P-001/runs');
    });
  }

  testWidgets('the Runs tab fits 1024 wide', (tester) async {
    // The Patient header's tabs overflow here too, from before this tab; only
    // overflows from the Runs tab's own code count.
    final overflows = <String>[];
    final onError = FlutterError.onError;
    FlutterError.onError = (d) => overflows.add(d.toString());
    addTearDown(() => FlutterError.onError = onError);
    await pumpApp(
      tester,
      demoBackend()..signedIn = true,
      size: const Size(1024, 768),
    );

    expect(
      overflows.where(
        (e) => e.contains('runs_tab.dart') || e.contains('history_screen.dart'),
      ),
      isEmpty,
    );
    expect(find.text('Every run'), findsOne);
  });

  testWidgets('the panel header is read out with the Level', (tester) async {
    final semantics = tester.ensureSemantics();
    final backend = elevenRuns();
    await pumpApp(
      tester,
      backend,
      at: '/patients/P-001/runs/${idsNewestFirst(backend).first}',
    );

    expect(
      semanticsLabels(tester).where(
        (l) => RegExp(r'Balloon Touch run summary, .*, Level 2$').hasMatch(l),
      ),
      hasLength(1),
    );
    semantics.dispose();
  });
}
