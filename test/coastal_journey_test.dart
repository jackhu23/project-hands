import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/coastal_journey.dart';
import 'package:hands/theme.dart';

final journeyBoat = find.image(const AssetImage(CoastalJourney.boatAsset));

Future<void> pumpJourney(
  WidgetTester tester, {
  required int completed,
  int total = 5,
  double width = 820,
  double height = HandsSizes.journeyHeight,
  bool reduceMotion = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: CoastalJourney(
                completedTrials: completed,
                balloonCount: total,
                height: height,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'full coastal scene leaves touches to the exercise and shows three clouds',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                ),
                const CoastalExerciseBackdrop(
                  completedTrials: 2,
                  balloonCount: 5,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('coastal-cloud-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('coastal-cloud-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('coastal-cloud-2')), findsOneWidget);
      final scene = tester.getRect(find.byType(CoastalExerciseBackdrop));
      final sea = tester.getRect(find.byType(CoastalJourney));
      expect(
        sea.height,
        closeTo(scene.height * CoastalExerciseBackdrop.seaFraction, 0.01),
      );
      expect(sea.bottom, scene.bottom);
      await tester.tapAt(scene.center);
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'boat bobs without moving forward and stops under Reduce Motion',
    (tester) async {
      await pumpJourney(tester, completed: 1);
      final before = tester.getTopLeft(journeyBoat);
      await tester.pump(const Duration(milliseconds: 650));
      final after = tester.getTopLeft(journeyBoat);
      expect(after.dx, before.dx);
      expect(after.dy, before.dy - 1);
      await pumpJourney(tester, completed: 1, reduceMotion: true);
      final still = tester.getTopLeft(journeyBoat);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getTopLeft(journeyBoat), still);
    },
  );

  testWidgets('water and fish animate gently without advancing the boat', (
    tester,
  ) async {
    await pumpJourney(tester, completed: 1);
    final boat = tester.getTopLeft(journeyBoat);
    final before = tester
        .widget<CustomPaint>(find.byKey(const ValueKey('journey-water')))
        .painter!;
    await tester.pump(const Duration(seconds: 2));
    final after = tester
        .widget<CustomPaint>(find.byKey(const ValueKey('journey-water')))
        .painter!;
    expect(after.shouldRepaint(before), isTrue);
    expect(tester.getTopLeft(journeyBoat).dx, boat.dx);
  });

  testWidgets(
    'reduced motion keeps the water still and can change while open',
    (tester) async {
      await pumpJourney(tester, completed: 1, reduceMotion: true);
      final before = tester
          .widget<CustomPaint>(find.byKey(const ValueKey('journey-water')))
          .painter!;
      await tester.pump(const Duration(seconds: 2));
      final after = tester
          .widget<CustomPaint>(find.byKey(const ValueKey('journey-water')))
          .painter!;
      expect(after.shouldRepaint(before), isFalse);
      await pumpJourney(tester, completed: 1, reduceMotion: false);
      await tester.pump(const Duration(seconds: 2));
      final animated = tester
          .widget<CustomPaint>(find.byKey(const ValueKey('journey-water')))
          .painter!;
      expect(animated.shouldRepaint(after), isTrue);
      await pumpJourney(tester, completed: 1, reduceMotion: true);
      final stopped = tester
          .widget<CustomPaint>(find.byKey(const ValueKey('journey-water')))
          .painter!;
      await tester.pump(const Duration(seconds: 2));
      final still = tester
          .widget<CustomPaint>(find.byKey(const ValueKey('journey-water')))
          .painter!;
      expect(still.shouldRepaint(stopped), isFalse);
    },
  );

  testWidgets('five completed balloons make five equal forward steps', (
    tester,
  ) async {
    await pumpJourney(tester, completed: 0);
    final positions = [tester.getTopLeft(journeyBoat).dx];
    for (var completed = 1; completed <= 5; completed++) {
      await pumpJourney(tester, completed: completed);
      await tester.pump(HandsMotion.journeyStep);
      positions.add(tester.getTopLeft(journeyBoat).dx);
    }
    final step = positions[1] - positions[0];
    expect(step, greaterThan(0));
    for (var i = 1; i < positions.length; i++) {
      expect(positions[i] - positions[i - 1], closeTo(step, 0.01));
    }
    expect(
      tester
          .getRect(find.byType(CoastalJourney))
          .contains(
            tester.getTopLeft(journeyBoat) +
                Offset(
                  tester.getSize(journeyBoat).width * (1279 / 1536),
                  tester.getSize(journeyBoat).height * (801 / 1024),
                ),
          ),
      isTrue,
    );
  });

  testWidgets('visible boat hull aligns with the island base', (tester) async {
    for (final height in [80.0, 176.0]) {
      await pumpJourney(
        tester,
        completed: 5,
        height: height,
        reduceMotion: true,
      );
      final scene = tester.getRect(find.byType(CoastalJourney));
      final boat = tester.getRect(journeyBoat);
      final waterTop = height * (100 / 240);
      final waterHeight = height - waterTop;
      final islandHeight = (waterHeight * .82).clamp(0.0, 75.0);
      final islandBottom =
          scene.top + waterTop + waterHeight / 2 + islandHeight / 2;
      final hullBottom = boat.top + boat.height * (801 / 1024);
      expect(hullBottom, closeTo(islandBottom, .01));
    }
  });

  testWidgets(
    'a step travels through an intermediate position before arriving',
    (tester) async {
      await pumpJourney(tester, completed: 0);
      final start = tester.getTopLeft(journeyBoat).dx;
      await pumpJourney(tester, completed: 1);
      expect(tester.getTopLeft(journeyBoat).dx, closeTo(start, 0.01));
      await tester.pump(const Duration(milliseconds: 200));
      final halfway = tester.getTopLeft(journeyBoat).dx;
      expect(halfway, greaterThan(start));
      await tester.pump(const Duration(milliseconds: 200));
      final arrived = tester.getTopLeft(journeyBoat).dx;
      expect(arrived, greaterThan(halfway));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.getTopLeft(journeyBoat).dx, arrived);
    },
  );

  testWidgets('waiting and rebuilding with the same count never advance it', (
    tester,
  ) async {
    await pumpJourney(tester, completed: 2);
    final position = tester.getTopLeft(journeyBoat);
    await tester.pump(const Duration(seconds: 20));
    await pumpJourney(tester, completed: 2);
    await tester.pump(const Duration(seconds: 20));
    expect(tester.getTopLeft(journeyBoat), position);
  });

  testWidgets('Reduce Motion updates the position without travelling', (
    tester,
  ) async {
    await pumpJourney(tester, completed: 0, reduceMotion: true);
    final start = tester.getTopLeft(journeyBoat).dx;
    await pumpJourney(tester, completed: 1, reduceMotion: true);
    await tester.pump();
    final arrived = tester.getTopLeft(journeyBoat).dx;
    expect(arrived, greaterThan(start));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(journeyBoat).dx, arrived);
  });

  testWidgets('empty and out-of-range counts cannot put it off the route', (
    tester,
  ) async {
    await pumpJourney(tester, completed: 0, reduceMotion: true);
    final start = tester.getTopLeft(journeyBoat);
    for (final (completed, total) in [(-1, 5), (0, 0), (3, 0), (1, -1)]) {
      await pumpJourney(
        tester,
        completed: completed,
        total: total,
        reduceMotion: true,
      );
      await tester.pump();
      expect(tester.getTopLeft(journeyBoat), start);
      expect(tester.takeException(), isNull);
    }
    await pumpJourney(tester, completed: 5, reduceMotion: true);
    await tester.pump();
    final end = tester.getTopLeft(journeyBoat);
    await pumpJourney(tester, completed: 8, reduceMotion: true);
    await tester.pump();
    expect(tester.getTopLeft(journeyBoat), end);
  });

  testWidgets('one balloon is enough to complete a one-balloon journey', (
    tester,
  ) async {
    await pumpJourney(tester, completed: 5);
    final end = tester.getTopLeft(journeyBoat);
    await pumpJourney(tester, completed: 0, total: 1);
    await tester.pump(HandsMotion.journeyStep);
    expect(tester.getTopLeft(journeyBoat).dx, lessThan(end.dx));
    await pumpJourney(tester, completed: 1, total: 1);
    await tester.pump(HandsMotion.journeyStep);
    expect(tester.getTopLeft(journeyBoat).dx, end.dx);
  });

  testWidgets('start and arrival remain inside resized tablet banners', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final width in [520.0, 650.0, 820.0, 880.0]) {
      for (final completed in [0, 5]) {
        await pumpJourney(tester, completed: completed, width: width);
        await tester.pump(HandsMotion.journeyStep);
        final banner = tester.getRect(find.byType(CoastalJourney));
        final boat = tester.getRect(journeyBoat);
        expect(boat.left, greaterThanOrEqualTo(banner.left));
        expect(boat.right, lessThanOrEqualTo(banner.right));
        // The PNG has transparent margins; check its visible artwork.
        final visibleTop = boat.top + boat.height * (223 / 1024);
        final visibleBottom = boat.top + boat.height * (801 / 1024);
        expect(visibleTop, greaterThanOrEqualTo(banner.top));
        expect(visibleBottom, lessThanOrEqualTo(banner.bottom));
        expect(tester.takeException(), isNull);
      }
    }
  });
}
