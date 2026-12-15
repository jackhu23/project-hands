import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/balloon_illustration.dart';
import 'package:hands/balloon_touch/coastal_journey.dart';
import 'package:hands/balloon_touch/exercise_demo.dart';
import 'package:hands/balloon_touch/exercise_screen.dart';
import 'package:hands/balloon_touch/session.dart';
import 'package:hands/balloon_touch/pop_sound.dart';
import 'package:hands/theme.dart';

import 'tablet_sizes.dart';
import 'test_app.dart';

/// The balloon pulses forever, so pumpAndSettle would never return; this
/// pumps past any route transition instead.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  // Past a Pop's 1.2 s burst, then the next balloon's inflate.
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> startRun(WidgetTester tester, {int balloons = 3}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(tester);
  await tester.tap(find.text('Balloon Touch'));
  await settle(tester);
  for (var i = 1; i < balloons; i++) {
    await tester.tap(find.byTooltip('More balloons'));
  }
  await tester.tap(find.text('Start'));
  await settle(tester);
}

final balloon = find.bySemanticsLabel('Balloon');

/// The body's centre: the balloon is drawn with its body centred.
Offset bodyCenter(WidgetTester tester) => tester.getCenter(balloon);

/// The same spot, allowing for rounding through the pulse's transform.
Matcher sameSpot(Offset spot) => isA<Offset>().having(
  (o) => (o - spot).distance,
  'distance',
  lessThan(1e-6),
);

/// The knot hangs just under the body (120 wide, 150 tall).
Offset knot(WidgetTester tester) => bodyCenter(tester) + const Offset(0, 83);

/// Inside the balloon's square but off the body.
Offset offBody(WidgetTester tester) =>
    tester.getTopLeft(balloon) + const Offset(4, 4);

Future<void> touch(WidgetTester tester, Offset down, [Offset? up]) async {
  final gesture = await tester.startGesture(down);
  if (up != null) await gesture.moveTo(up);
  await gesture.up();
  await settle(tester);
}

Future<void> touchWith(
  WidgetTester tester,
  Offset at, {
  int? pointer,
  PointerDeviceKind kind = PointerDeviceKind.touch,
  int buttons = kPrimaryButton,
}) async {
  final gesture = await tester.startGesture(
    at,
    pointer: pointer,
    kind: kind,
    buttons: buttons,
  );
  await gesture.up();
  await settle(tester);
}

ExerciseRun currentRun(WidgetTester tester) => tester
    .widget<ExerciseScreen>(find.byType(ExerciseScreen))
    .session
    .exerciseRun;

/// The play area the balloons are placed in.
Rect playArea(WidgetTester tester) =>
    tester.getRect(find.byKey(const ValueKey('coastal-play-area')));

/// The first Miss marker's painting.
RenderObject markerPaint(WidgetTester tester) => tester.renderObject(
  find.descendant(
    of: find.byType(MissMarker).first,
    matching: find.byType(CustomPaint),
  ),
);

Animation<double>? motion(WidgetTester tester) =>
    tester.widget<BalloonIllustration>(find.byType(BalloonIllustration)).motion;

class CountingPopSound implements PopSound {
  int plays = 0;
  int arrivals = 0;
  bool stored = true;
  bool failPlayback = false;
  @override
  Future<bool> prepare(String patientId) async => stored;
  @override
  Future<void> setEnabled(String patientId, bool enabled) async {
    stored = enabled;
  }

  @override
  Future<void> play() async {
    plays++;
    if (failPlayback) throw StateError('audio failed');
  }

  @override
  Future<void> playCompletion() async {
    arrivals++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets(
    'sound plays once per pop, can be muted, and failures do not stop play',
    (tester) async {
      await pumpApp(tester);
      final sound = CountingPopSound();
      popSoundFactory = () => sound;
      await tester.tap(find.text('Balloon Touch'));
      await settle(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('More balloons'));
      }
      await tester.tap(find.text('Start'));
      await settle(tester);
      await touch(tester, offBody(tester));
      expect(sound.plays, 0);
      await touch(tester, bodyCenter(tester));
      expect(sound.plays, 1);
      await tester.tap(find.byTooltip('Mute pop sound'));
      await tester.pump();
      expect(sound.stored, false);
      await touch(tester, bodyCenter(tester));
      expect(sound.plays, 1);
      await tester.tap(find.byTooltip('Enable pop sound'));
      await tester.pump();
      sound.failPlayback = true;
      await touch(tester, bodyCenter(tester));
      expect(sound.plays, 2);
      expect(currentRun(tester).completedTrials, 3);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('arrival cue waits for the boat and respects mute', (
    tester,
  ) async {
    await pumpApp(tester);
    final sound = CountingPopSound();
    popSoundFactory = () => sound;
    await tester.tap(find.text('Balloon Touch'));
    await settle(tester);
    await tester.tap(find.text('Start'));
    await settle(tester);
    await tester.tapAt(bodyCenter(tester));
    await tester.pump();
    expect(sound.plays, 1);
    expect(sound.arrivals, 0);
    await tester.pump(const Duration(milliseconds: 399));
    expect(sound.arrivals, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(sound.arrivals, 1);
    await settle(tester);
  });

  testWidgets('a muted final pop plays neither note nor arrival', (
    tester,
  ) async {
    await pumpApp(tester);
    final sound = CountingPopSound();
    popSoundFactory = () => sound;
    await tester.tap(find.text('Balloon Touch'));
    await settle(tester);
    await tester.tap(find.text('Start'));
    await settle(tester);
    await tester.tap(find.byTooltip('Mute pop sound'));
    await tester.pump();
    await tester.tapAt(bodyCenter(tester));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 401));
    expect(sound.plays, 0);
    expect(sound.arrivals, 0);
    await settle(tester);
  });

  testWidgets('Start opens the run on the branded stage with one balloon', (
    tester,
  ) async {
    await startRun(tester);

    expect(find.bySemanticsLabel('Carle Health'), findsOneWidget);
    expect(find.text('0 of 3 balloons'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Pause'), findsOneWidget);
    // One Pause button, and no Home or Finish to end a run by accident.
    for (final tooltip in ['Home', 'Finish']) {
      expect(find.byTooltip(tooltip), findsNothing);
    }
    expect(find.text('H.A.N.D.S'), findsNothing);
    expect(find.byTooltip('Settings'), findsNothing);
    expect(balloon, findsOneWidget);
    expect(find.bySemanticsLabel('0 of 3 balloons completed'), findsOneWidget);

    final scene = tester.getRect(find.byType(CoastalExerciseBackdrop));
    final area = playArea(tester);
    expect(scene.left, area.left);
    expect(scene.right, area.right);
    expect(scene.top, area.top);
    expect(area.height, closeTo(scene.height * .80, .01));
    expect(scene.bottom, 800 - HandsSizes.stageInset);
    expect(area.height, greaterThan(400), reason: 'room remains for reaching');
  });

  testWidgets('every balloon of a run appears inside the play area', (
    tester,
  ) async {
    await startRun(tester, balloons: 10);
    for (var i = 0; i < 10; i++) {
      final c = bodyCenter(tester);
      // Body and knot at the largest pulse; the string may be cut off.
      final drawn = Rect.fromLTRB(c.dx - 62, c.dy - 78, c.dx + 62, c.dy + 138);
      expect(playArea(tester).intersect(drawn), drawn, reason: '#$i');
      await touch(tester, c);
    }
  });

  testWidgets('a Pop plays the burst, then the next balloon appears', (
    tester,
  ) async {
    await startRun(tester);
    final c = bodyCenter(tester);
    await tester.tapAt(c);
    await tester.pump();

    final burst = find.byType(PopBurst);
    expect(burst, findsOneWidget);
    expect(tester.getCenter(burst), sameSpot(c));
    expect(tester.getSize(burst), const Size.square(210));
    expect(balloon, findsNothing);
    expect(find.text('1 of 3 balloons'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1150));
    expect(balloon, findsNothing);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(burst, findsNothing);
    expect(balloon, findsOneWidget);
  });

  testWidgets('a Miss shows a ripple marker at the lift-off point', (
    tester,
  ) async {
    await startRun(tester);
    final off = offBody(tester);
    final gesture = await tester.startGesture(bodyCenter(tester));
    await gesture.moveTo(off);
    await gesture.up();
    await tester.pump();

    final marker = find.byType(MissMarker);
    expect(marker, findsOneWidget);
    expect(tester.getCenter(marker), sameSpot(off));
    expect(balloon, findsOneWidget, reason: 'nothing waits on the marker');
    // Two rings and the dot.
    expect(markerPaint(tester), paintsExactlyCountTimes(#drawCircle, 3));
    await tester.pump(const Duration(milliseconds: 1180));
    expect(marker, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pump();
    expect(marker, findsNothing);
    expect(find.text('0 of 3 balloons'), findsOneWidget);
  });

  testWidgets('quick Misses each keep their own marker', (tester) async {
    await startRun(tester);
    final a = offBody(tester), b = a + const Offset(0, 20);
    await tester.tapAt(a);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tapAt(b);
    await tester.pump();

    final marker = find.byType(MissMarker);
    expect(marker, findsNWidgets(2));
    expect(tester.getCenter(marker.first), sameSpot(a));
    expect(tester.getCenter(marker.last), sameSpot(b));
    // The first ends on its own clock, not restarted by the second.
    await tester.pump(const Duration(milliseconds: 910));
    await tester.pump();
    expect(marker, findsOneWidget);
    expect(tester.getCenter(marker), sameSpot(b));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(marker, findsNothing);
  });

  testWidgets('under reduce motion the marker only fades, over 1.2 s', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await startRun(tester);
    await tester.tapAt(offBody(tester));
    await tester.pump();
    final marker = find.byType(MissMarker);
    expect(marker, findsOneWidget);
    // One ring and the dot, at full size from the start and still midway.
    for (final ms in [0, 600]) {
      await tester.pump(Duration(milliseconds: ms));
      expect(
        markerPaint(tester),
        paints
          ..circle(radius: 22)
          ..circle(radius: 6),
      );
      expect(markerPaint(tester), paintsExactlyCountTimes(#drawCircle, 2));
    }
    await tester.pump(const Duration(milliseconds: 610));
    await tester.pump();
    expect(marker, findsNothing);
  });

  group('full coastal exercise', () {
    final boat = find.image(const AssetImage(CoastalJourney.boatAsset));

    testWidgets(
      'a real Pop advances the boat while a Miss leaves it in place',
      (tester) async {
        await startRun(tester);
        final start = tester.getTopLeft(boat).dx;
        await touch(tester, offBody(tester));
        expect(tester.getTopLeft(boat).dx, start);
        await tester.tapAt(bodyCenter(tester));
        await tester.pump();
        expect(currentRun(tester).completedTrials, 1);
        expect(tester.getTopLeft(boat).dx, closeTo(start, 0.01));
        await tester.pump(const Duration(milliseconds: 200));
        final halfway = tester.getTopLeft(boat).dx;
        expect(halfway, greaterThan(start));
        await tester.pump(const Duration(milliseconds: 200));
        final arrived = tester.getTopLeft(boat).dx;
        expect(arrived, greaterThan(halfway));
        await settle(tester);
        await touch(tester, offBody(tester));
        expect(currentRun(tester).completedTrials, 1);
        expect(tester.getTopLeft(boat).dx, arrived);
      },
    );

    testWidgets('the final step arrives before the run opens its summary', (
      tester,
    ) async {
      await startRun(tester, balloons: 1);
      final start = tester.getTopLeft(boat).dx;
      await tester.tapAt(bodyCenter(tester));
      await tester.pump();
      expect(currentRun(tester).completedTrials, 1);
      await tester.pump(const Duration(milliseconds: 200));
      final halfway = tester.getTopLeft(boat).dx;
      await tester.pump(const Duration(milliseconds: 200));
      final arrived = tester.getTopLeft(boat).dx;
      expect(halfway, greaterThan(start));
      expect(arrived, greaterThan(halfway));
      expect(find.byType(ExerciseScreen), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 99));
      expect(tester.getTopLeft(boat).dx, arrived);
      await settle(tester);
      expect(find.text('JOURNEY COMPLETE'), findsOneWidget);
    });

    testWidgets('Misses stay recorded with markers and no numerical feedback', (
      tester,
    ) async {
      await startRun(tester);
      tester.takeAnnouncements();
      final off = offBody(tester);
      await tester.tapAt(off);
      await tester.pump();
      expect(find.byType(MissMarker), findsOneWidget);
      expect(tester.getCenter(find.byType(MissMarker)), sameSpot(off));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tapAt(off);
      await tester.pump();
      expect(currentRun(tester).misses, 2);
      expect(currentRun(tester).completedTrials, 0);
      expect(find.byType(MissMarker), findsNWidgets(2));
      expect(find.text('miss'), findsNothing);
      expect(find.text('misses'), findsNothing);
      expect(find.bySemanticsLabel(RegExp(r'^\d+ misses?$')), findsNothing);
      expect(find.text('0 of 3 balloons'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeAnnouncements(), isEmpty);
    });

    testWidgets('a Pop and an Overlapping Touch do not add recorded Misses', (
      tester,
    ) async {
      await startRun(tester);
      final first = await tester.startGesture(offBody(tester), pointer: 1);
      final second = await tester.startGesture(bodyCenter(tester), pointer: 2);
      await second.up();
      await tester.pump();
      await first.up();
      await tester.pump();
      expect(currentRun(tester).misses, 1);
      await touch(tester, bodyCenter(tester));
      expect(currentRun(tester).misses, 1);
      expect(currentRun(tester).completedTrials, 1);
    });

    testWidgets('recorded Misses and progress survive Pause and Resume', (
      tester,
    ) async {
      await startRun(tester);
      await touch(tester, offBody(tester));
      await touch(tester, bodyCenter(tester));
      final boatPosition = tester.getTopLeft(boat);
      await tester.tap(find.widgetWithText(FilledButton, 'Pause'));
      await settle(tester);
      await tester.tap(find.text('Keep going'));
      await settle(tester);
      expect(currentRun(tester).misses, 1);
      expect(tester.getTopLeft(boat), boatPosition);
      expect(find.text('1 of 3 balloons'), findsOneWidget);
      expect(
        find.bySemanticsLabel('1 of 3 balloons completed'),
        findsOneWidget,
      );
      expect(find.text('miss'), findsNothing);
    });

    testWidgets('touching the journey artwork records no Action', (
      tester,
    ) async {
      await startRun(tester);
      final sea = tester.getRect(find.byType(CoastalExerciseBackdrop));
      await tester.tapAt(Offset(sea.left + 10, sea.bottom - 10));
      await tester.pump();
      expect(
        currentRun(tester).trials.expand((trial) => trial.actions),
        isEmpty,
      );
      expect(find.byType(MissMarker), findsNothing);
      expect(find.text('0 of 3 balloons'), findsOneWidget);
    });

    testWidgets('the sky and sea fit and Pause remains usable on tablets', (
      tester,
    ) async {
      await startRun(tester, balloons: 30);
      for (final size in tabletSizes) {
        tester.view.physicalSize = size;
        await tester.pump();
        final scene = tester.getRect(find.byType(CoastalExerciseBackdrop));
        final sky = playArea(tester);
        expect(scene.left, HandsSizes.stageInset);
        expect(scene.right, size.width - HandsSizes.stageInset);
        expect(sky.height, closeTo(scene.height * .80, .01));
        final pause = tester.getRect(
          find.widgetWithText(FilledButton, 'Pause'),
        );
        expect(pause.height, greaterThanOrEqualTo(HandsSizes.minTouch));
        expect(pause.bottom, lessThanOrEqualTo(scene.top));
        expect(find.text('0 of 30 balloons'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'at $size');
      }
    });
  });

  testWidgets('a Pop shows no Miss marker', (tester) async {
    await startRun(tester);
    await tester.tapAt(bodyCenter(tester));
    await tester.pump();
    expect(find.byType(MissMarker), findsNothing);
  });

  testWidgets('an Overlapping Touch shows no Miss marker', (tester) async {
    await startRun(tester);
    final first = await tester.startGesture(offBody(tester), pointer: 1);
    final second = await tester.startGesture(bodyCenter(tester), pointer: 2);
    await second.up();
    await tester.pump();
    expect(find.byType(MissMarker), findsNothing);
    await first.up();
  });

  testWidgets('a touch during the burst does nothing', (tester) async {
    await startRun(tester);
    final c = bodyCenter(tester);
    await tester.tapAt(c);
    await tester.pump();
    await tester.tapAt(c);
    await tester.pump();
    expect(find.byType(MissMarker), findsNothing);
    await settle(tester);
    expect(find.text('1 of 3 balloons'), findsOneWidget);
    expect(balloon, findsOneWidget);
  });

  testWidgets('pausing mid-burst still brings the next balloon on Resume', (
    tester,
  ) async {
    await startRun(tester);
    await tester.tapAt(bodyCenter(tester));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.widgetWithText(FilledButton, 'Pause'));
    await settle(tester);
    await tester.tap(find.text('Keep going'));
    await tester.pump();
    expect(find.byType(PopBurst), findsNothing);
    expect(balloon, findsOneWidget);
  });

  testWidgets('the balloon floats', (tester) async {
    await startRun(tester);
    final clock = motion(tester)!;
    final before = clock.value;
    await tester.pump(const Duration(milliseconds: 300));
    expect(clock.value, isNot(before));
  });

  testWidgets('the float leaves the string out of the hit area', (
    tester,
  ) async {
    await startRun(tester);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 700));
      // The string, under the knot.
      await touch(tester, knot(tester) + const Offset(0, 16));
      expect(find.text('0 of 3 balloons'), findsOneWidget, reason: '#$i');
    }
    await touch(tester, bodyCenter(tester));
    expect(find.text('1 of 3 balloons'), findsOneWidget);
  });

  testWidgets('the float stops under reduce motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await startRun(tester);
    expect(motion(tester), isNull);
  });

  for (final (name, end) in [
    (
      'the back gesture stops it',
      (WidgetTester t) async {
        await t.binding.handlePopRoute();
        await settle(t);
      },
    ),
    (
      'every balloon is popped',
      (WidgetTester t) async {
        for (var i = 0; i < 3; i++) {
          await touch(t, bodyCenter(t));
        }
      },
    ),
  ]) {
    testWidgets('the screen stays on and system bars hide during a run, and '
        'both come back when $name', (tester) async {
      final modes = <Object?>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setEnabledSystemUIMode') {
          modes.add(call.arguments);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await startRun(tester);
      expect(wakelock.on, isTrue);
      expect(modes, ['SystemUiMode.immersiveSticky']);

      await end(tester);
      expect(wakelock.on, isFalse);
      expect(modes.last, 'SystemUiMode.edgeToEdge');
    });
  }

  testWidgets('the run stage fits every tablet size', (tester) async {
    await expectFitsTablets(tester, () => startRun(tester));
  });

  testWidgets('starting and ending on the body pops the balloon', (
    tester,
  ) async {
    await startRun(tester);
    final first = bodyCenter(tester);

    await touch(tester, first);

    expect(find.text('1 of 3 balloons'), findsOneWidget);
    expect(find.bySemanticsLabel('1 of 3 balloons completed'), findsOneWidget);
    expect(balloon, findsOneWidget);
    expect(bodyCenter(tester), isNot(first));
  });

  testWidgets('a drag that stays on the body pops', (tester) async {
    await startRun(tester);
    await touch(
      tester,
      bodyCenter(tester),
      bodyCenter(tester) + const Offset(20, 30),
    );
    expect(find.text('1 of 3 balloons'), findsOneWidget);
  });

  testWidgets('starting off the body does not pop', (tester) async {
    await startRun(tester);
    await touch(tester, offBody(tester), bodyCenter(tester));
    expect(find.text('0 of 3 balloons'), findsOneWidget);
  });

  testWidgets('starting outside the balloon does not pop', (tester) async {
    await startRun(tester);
    final outside = tester.getTopLeft(balloon) - const Offset(10, 10);
    await touch(tester, outside, bodyCenter(tester));
    expect(find.text('0 of 3 balloons'), findsOneWidget);
  });

  testWidgets('ending off the body does not pop', (tester) async {
    await startRun(tester);
    await touch(tester, bodyCenter(tester), offBody(tester));
    expect(find.text('0 of 3 balloons'), findsOneWidget);
  });

  testWidgets('starting on the knot does not pop', (tester) async {
    await startRun(tester);
    await touch(tester, knot(tester), bodyCenter(tester));
    expect(find.text('0 of 3 balloons'), findsOneWidget);
  });

  testWidgets('a cancelled pointer does not pop', (tester) async {
    await startRun(tester);
    final gesture = await tester.startGesture(bodyCenter(tester));
    await gesture.cancel();
    await settle(tester);
    expect(find.text('0 of 3 balloons'), findsOneWidget);
  });

  testWidgets('a second finger is ignored while the first is down', (
    tester,
  ) async {
    await startRun(tester);
    final first = await tester.startGesture(bodyCenter(tester), pointer: 1);
    final second = await tester.startGesture(bodyCenter(tester), pointer: 2);
    await second.up();
    await tester.pump();
    expect(find.text('0 of 3 balloons'), findsOneWidget);

    await first.up();
    await settle(tester);
    expect(find.text('1 of 3 balloons'), findsOneWidget);
  });

  for (final (name, firstDown) in [
    ('off the body', offBody),
    ('on the knot', knot),
    (
      'outside the balloon',
      (WidgetTester t) => t.getTopLeft(balloon) - const Offset(10, 10),
    ),
  ]) {
    testWidgets('a second finger is ignored while the first rests $name', (
      tester,
    ) async {
      await startRun(tester);
      final first = await tester.startGesture(firstDown(tester), pointer: 1);
      await touchWith(tester, bodyCenter(tester), pointer: 2);
      expect(find.text('0 of 3 balloons'), findsOneWidget);
      await first.up();
    });
  }

  for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.stylus]) {
    testWidgets('a ${kind.name} pops the balloon too', (tester) async {
      await startRun(tester);
      await touchWith(tester, bodyCenter(tester), kind: kind);
      expect(find.text('1 of 3 balloons'), findsOneWidget);
    });
  }

  testWidgets('a right click does not pop', (tester) async {
    await startRun(tester);
    await touchWith(
      tester,
      bodyCenter(tester),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    expect(find.text('0 of 3 balloons'), findsOneWidget);
  });

  testWidgets('the balloon darkens only while pressed on the body', (
    tester,
  ) async {
    await startRun(tester);
    bool pressed() => tester
        .widget<BalloonIllustration>(find.byType(BalloonIllustration))
        .pressed;

    final off = await tester.startGesture(offBody(tester));
    await tester.pump();
    expect(pressed(), isFalse);
    await off.up();

    final on = await tester.startGesture(bodyCenter(tester));
    await tester.pump();
    expect(pressed(), isTrue);
    await on.cancel();
    await tester.pump();
    expect(pressed(), isFalse);
  });

  // Portrait and landscape tablets, in logical pixels.
  for (final size in const [
    Size(1194, 834),
    Size(834, 1194),
    Size(1280, 800),
    Size(800, 1280),
  ]) {
    testWidgets('the run and its Run summary fit $size', (tester) async {
      await pumpApp(tester, null, size);
      await tester.tap(find.text('Balloon Touch'));
      await settle(tester);
      await tester.tap(find.text('Start'));
      await settle(tester);

      final area = playArea(tester);
      // The body and knot, not the empty corners of the balloon's square.
      final c = bodyCenter(tester);
      // At the largest pulse, ×1.03.
      final drawn = Rect.fromLTRB(
        c.dx - 61.8,
        c.dy - 77.25,
        c.dx + 61.8,
        c.dy + 88.6,
      );
      expect(area.intersect(drawn), drawn);

      await touch(tester, bodyCenter(tester));
      await settle(tester);
      expect(find.text('JOURNEY COMPLETE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  group('pause', () {
    final pauseButton = find.widgetWithText(FilledButton, 'Pause');
    final overlay = find.ancestor(
      of: find.text('Paused'),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            (w.decoration as BoxDecoration).gradient == HandsGradients.pause,
      ),
    );
    final keepGoing = find.widgetWithText(FilledButton, 'Keep going');
    final endRun = find.widgetWithText(FilledButton, 'End this run');
    final watchDemo = find.widgetWithText(
      OutlinedButton,
      'Watch the demo again',
    );

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await settle(tester);
    }

    void expectPauseOverlay(WidgetTester tester) {
      expect(overlay, findsOneWidget);
      expect(keepGoing, findsOneWidget);
      expect(endRun, findsOneWidget);
      expect(balloon, findsNothing);
      expect(tester.widget<FilledButton>(pauseButton).onPressed, isNull);
    }

    testWidgets('Pause covers the whole screen with the overlay', (
      tester,
    ) async {
      await startRun(tester);
      await tapAndSettle(tester, pauseButton);
      expectPauseOverlay(tester);
      expect(tester.getRect(overlay), Offset.zero & const Size(1280, 800));
      expect(tester.getSize(keepGoing), const Size(460, 88));
      expect(tester.getSize(endRun), const Size(460, 68));
      // The run behind is hidden from screen readers.
      final semantics = tester.ensureSemantics();
      await tester.pump();
      expect(find.semantics.byLabel('Carle Health'), findsNothing);
      expect(find.semantics.byLabel('Keep going'), findsOne);
      semantics.dispose();
    });

    testWidgets('the overlay fits every tablet', (tester) async {
      await expectFitsTablets(tester, () async {
        await startRun(tester);
        await tapAndSettle(tester, pauseButton);
      });
      expectPauseOverlay(tester);
    });

    testWidgets('Watch the demo again plays it while the run stays paused', (
      tester,
    ) async {
      await startRun(tester);
      final session = tester
          .widget<ExerciseScreen>(find.byType(ExerciseScreen))
          .session;
      await tapAndSettle(tester, pauseButton);

      await tapAndSettle(tester, watchDemo);
      expect(find.byType(ExerciseDemo), findsOneWidget);
      await tester.pump(ExerciseDemo.length);
      await settle(tester);

      expect(find.byType(ExerciseDemo), findsNothing);
      expectPauseOverlay(tester);
      expect(session.status, SessionStatus.paused);
      expect(session.exerciseRun.pauses.single.resumedAt, isNull);
      expect(session.exerciseRun.trials.expand((t) => t.actions), isEmpty);

      await tapAndSettle(tester, watchDemo);
      await tapAndSettle(tester, find.text('Skip'));
      expectPauseOverlay(tester);
    });

    testWidgets('End this run lands on the stopped Run summary', (
      tester,
    ) async {
      await startRun(tester);
      await touch(tester, bodyCenter(tester));
      final session = tester
          .widget<ExerciseScreen>(find.byType(ExerciseScreen))
          .session;
      await tapAndSettle(tester, pauseButton);

      await tapAndSettle(tester, endRun);

      expect(session.status, SessionStatus.stopped);
      expect(find.byType(ExerciseScreen), findsNothing);
      expect(find.text('SESSION ENDED'), findsOneWidget);
    });

    testWidgets('Resume brings back the same balloon at the same spot', (
      tester,
    ) async {
      await startRun(tester);
      await touch(tester, bodyCenter(tester));
      final spot = bodyCenter(tester);

      await tapAndSettle(tester, pauseButton);
      // Touching where the balloon was does nothing while paused, unless it
      // sat where a button now is.
      if (![
        keepGoing,
        watchDemo,
        endRun,
      ].any((b) => tester.getRect(b).contains(spot))) {
        await touch(tester, spot);
      }
      await tapAndSettle(tester, keepGoing);

      expect(find.text('Paused'), findsNothing);
      expect(bodyCenter(tester), sameSpot(spot));
      expect(find.text('1 of 3 balloons'), findsOneWidget);
      expect(tester.widget<FilledButton>(pauseButton).onPressed, isNotNull);
      await touch(tester, spot);
      expect(find.text('2 of 3 balloons'), findsOneWidget);
    });

    testWidgets('a hold from before a pause cannot pop after Resume', (
      tester,
    ) async {
      await startRun(tester);
      final spot = bodyCenter(tester);
      final hold = await tester.startGesture(spot, pointer: 1);
      await tester.pump();

      await touchWith(tester, tester.getCenter(pauseButton), pointer: 2);
      await touchWith(tester, tester.getCenter(keepGoing), pointer: 3);
      await hold.up();
      await settle(tester);

      expect(find.text('0 of 3 balloons'), findsOneWidget);
      expect(
        tester
            .widget<BalloonIllustration>(find.byType(BalloonIllustration))
            .pressed,
        isFalse,
      );
      await touch(tester, spot);
      expect(find.text('1 of 3 balloons'), findsOneWidget);
    });

    // Lifecycle changes must follow the order the platform reports them in.
    const leave = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    for (var i = 0; i < leave.length; i++) {
      testWidgets('going ${leave[i].name} pauses the Exercise Run', (
        tester,
      ) async {
        await startRun(tester);
        final spot = bodyCenter(tester);

        for (final state in leave.take(i + 1)) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await settle(tester);
        for (final state in [
          ...leave.take(i).toList().reversed,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await settle(tester);

        // It stays paused on return until the Patient resumes.
        expectPauseOverlay(tester);
        await tapAndSettle(tester, keepGoing);
        expect(bodyCenter(tester), sameSpot(spot));
      });
    }
  });

  group('pulse', () {
    /// The balloon's drawn scale: its square is 1.75 × 120 wide unscaled.
    double scale(WidgetTester tester) => tester.getRect(balloon).width / 210;

    /// Samples the scale every 50 ms for [seconds].
    Future<List<double>> sample(
      WidgetTester tester, [
      double seconds = 4,
    ]) async {
      final out = <double>[];
      for (var i = 0; i < seconds * 20; i++) {
        out.add(scale(tester));
        await tester.pump(const Duration(milliseconds: 50));
      }
      return out;
    }

    Future<void> pumpToScale(WidgetTester tester, double target) async {
      for (var i = 0; i < 400 && (scale(tester) - target).abs() > 5e-4; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(scale(tester), closeTo(target, 5e-4));
    }

    testWidgets('scales 0.98 to 1.03 on a 4-second sine', (tester) async {
      await startRun(tester);
      final s = await sample(tester, 6);
      final period = s.sublist(0, 80);
      expect(period.reduce(max), closeTo(1.03, 1e-3));
      expect(period.reduce(min), closeTo(0.98, 1e-3));
      for (var i = 0; i < 40; i++) {
        // A 4-second period, and half a period later it mirrors about 1.005.
        expect(s[i + 80], closeTo(s[i], 1e-6), reason: '#$i');
        expect(s[i + 40], closeTo(2 * 1.005 - s[i], 1e-6), reason: '#$i');
      }
    });

    testWidgets('holds while pressed and resumes on lift', (tester) async {
      await startRun(tester);
      final gesture = await tester.startGesture(bodyCenter(tester));
      await tester.pump();
      final held = scale(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(scale(tester), held);

      await gesture.moveTo(offBody(tester));
      await gesture.up();
      expect((await sample(tester, 1)).toSet(), hasLength(greaterThan(1)));
    });

    testWidgets('pulses again after resuming from the background', (
      tester,
    ) async {
      await startRun(tester);
      // Flutter rejects jumping between paused and resumed, so walk there.
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester);
      await tester.tap(find.text('Keep going'));
      await tester.pump();
      expect((await sample(tester, 1)).toSet(), hasLength(greaterThan(1)));
    });

    testWidgets('stays at 1.0 with reduce motion on', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await startRun(tester);
      expect(await sample(tester), everyElement(closeTo(1.0, 1e-9)));
    });

    testWidgets('reduce motion switched mid-run stops and restarts it', (
      tester,
    ) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await startRun(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      expect(await sample(tester, 1), everyElement(closeTo(1.0, 1e-9)));

      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pump();
      expect((await sample(tester, 1)).toSet(), hasLength(greaterThan(1)));
    });

    // The float's reach is 67 px right of the centre at rest, here 12 px up.
    Offset rightEdge(WidgetTester tester, double dx) {
      final c = bodyCenter(tester);
      return Offset(c.dx + dx, c.dy - 12 * scale(tester));
    }

    testWidgets('at 1.03 a touch just outside the unscaled reach pops', (
      tester,
    ) async {
      await startRun(tester);
      await pumpToScale(tester, 1.03);
      await touch(tester, rightEdge(tester, 68));
      expect(find.text('1 of 3 balloons'), findsOneWidget);
    });

    testWidgets('at 0.98 a touch just inside the unscaled reach misses', (
      tester,
    ) async {
      await startRun(tester);
      await pumpToScale(tester, 0.98);
      await touch(tester, rightEdge(tester, 66.5));
      expect(find.text('0 of 3 balloons'), findsOneWidget);
    });
  });

  test('balloon body is 1.25 times as tall as it is wide', () {
    const rect = Rect.fromLTWH(10, 20, 120, 150);
    final bounds = balloonBodyPath(rect).getBounds();

    expect(bounds.left, closeTo(10, 0.5));
    expect(bounds.top, closeTo(20, 0.5));
    expect(bounds.width, closeTo(120, 0.5));
    expect(bounds.height, closeTo(150, 0.5));
    expect(balloonBodyPath(rect).contains(rect.center), isTrue);
    expect(balloonBodyPath(rect).contains(rect.topLeft), isFalse);
  });
}
