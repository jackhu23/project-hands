import 'dart:io';

import 'package:flutter/widgets.dart' show Navigator, Text, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/main.dart' as app;
import 'package:hands/tracing/path_geometry.dart';
import 'package:integration_test/integration_test.dart';

/// Device smoke test: launches the real app on an emulator or simulator and
/// plays both exercises the way a Patient would, saving screenshots along
/// the way. Run it with `flutter drive` (see README, "Testing on the other
/// platform"); the device's own database is used, so it may hold earlier runs.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var shots = 0;

  Future<void> screenshot(WidgetTester tester, String name) async {
    // Android draws through a platform surface the screenshot can't read.
    if (shots == 0 && Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
    }
    // Android's capture can hold an old frame until new ones are drawn.
    for (var i = 0; i < 3; i++) {
      binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 100));
    }
    await binding.takeScreenshot('${++shots}-$name');
  }

  /// Fails with a screenshot of what was on screen instead.
  Future<Never> failWithScreenshot(WidgetTester tester, String reason) async {
    await screenshot(tester, 'FAILED');
    fail(reason);
  }

  /// Pumps until [finder] shows. The balloon and demo animate forever, so
  /// pumpAndSettle would never return, and devices in CI can be slow.
  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    final end = DateTime.now().add(const Duration(seconds: 30));
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) {
        await failWithScreenshot(tester, 'Never appeared: $finder');
      }
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> tapWhenShown(WidgetTester tester, Finder finder) async {
    await waitFor(tester, finder);
    await tester.tap(finder.first);
    await tester.pump();
  }

  testWidgets('a Patient plays both exercises and finds each in My progress', (
    tester,
  ) async {
    await app.main();
    await waitFor(tester, find.text('Balloon Touch'));
    await screenshot(tester, 'home');

    await tapWhenShown(tester, find.text('Balloon Touch'));
    await tapWhenShown(tester, find.bySemanticsLabel('Difficulty Level 1'));
    await waitFor(tester, find.bySemanticsLabel(RegExp('^Demonstration')));
    // The demo holds a still frame under reduce motion, so it must be off.
    expect(
      binding.platformDispatcher.accessibilityFeatures.disableAnimations,
      isFalse,
      reason: 'the Watch how demo should be playing',
    );
    // Let the demo reach its Pop.
    await tester.pump(const Duration(seconds: 3));
    await screenshot(tester, 'hub');

    await tapWhenShown(tester, find.text('Start'));
    final balloon = find.bySemanticsLabel('Balloon');
    final summary = find.text('BALLOONS POPPED');
    await waitFor(tester, balloon);
    await screenshot(tester, 'run');
    // Pop every balloon, however many the hub was set to (at most 30).
    final end = DateTime.now().add(const Duration(minutes: 3));
    while (summary.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) {
        await failWithScreenshot(tester, 'The run never ended');
      }
      if (balloon.evaluate().isNotEmpty) {
        await tester.tap(balloon);
        // Past the pop burst, before the next balloon or the summary.
        await tester.pump(const Duration(seconds: 2));
      } else {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }
    await waitFor(tester, find.text('RUN COMPLETE'));
    // Past the summary's entry motion: the banner, cards and bars come in.
    await tester.pump(const Duration(seconds: 2));
    await screenshot(tester, 'run-summary');
    // This run's date and time, to find the same run again from My progress.
    final startedAt = find.textContaining(RegExp(r'^\d{1,2} \w{3} \d{4} · '));
    final runTime = tester.widget<Text>(startedAt).data!;

    await tapWhenShown(tester, find.byTooltip('Back to my progress'));
    final row = find.bySemanticsLabel(RegExp('^Open run summary'));
    await waitFor(tester, row);
    await tester.pump(const Duration(seconds: 1));
    await screenshot(tester, 'my-progress');

    // Newest first, so the top row is the run just played.
    await tapWhenShown(tester, row);
    await waitFor(tester, find.text(runTime));
    await tester.pump(const Duration(seconds: 1));
    await screenshot(tester, 'run-summary-from-my-progress');

    Navigator.of(tester.element(find.text(runTime)))
        .popUntil((route) => route.isFirst);
    await tapWhenShown(tester, find.text('Tracing').hitTestable());
    await tapWhenShown(tester, find.text('Level 1').hitTestable());
    await tapWhenShown(tester, find.text('Start').hitTestable());
    final surface = find.byKey(const ValueKey('tracing-play-area'));
    await waitFor(tester, surface);
    await screenshot(tester, 'tracing-run');

    final area = tester.getRect(surface);
    final path = TracePath.forTrial(1, 1, area.size);
    final gesture = await tester.startGesture(area.topLeft + path.start);
    const interval = Duration(milliseconds: 25);
    var stamp = Duration.zero;
    for (final p in path.checkpoints.skip(1)) {
      stamp += interval;
      await tester.pump(interval);
      await gesture.moveTo(area.topLeft + p, timeStamp: stamp);
    }
    await gesture.up(timeStamp: stamp + interval);

    await waitFor(tester, find.text('Well done!'));
    expect(find.text('100%'), findsOneWidget);
    await screenshot(tester, 'tracing-summary');
    await tapWhenShown(tester, find.text('Back to Tracing').hitTestable());
    await tapWhenShown(tester, find.text('My progress').hitTestable());
    final played = find.text('Level 1 · Completed · 1 of 1 paths');
    await tapWhenShown(tester, played.hitTestable());
    await waitFor(tester, find.text('Path 1 · Completed'));
    await screenshot(tester, 'tracing-summary-from-my-progress');
  });
}
