import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/hold_practice.dart';

import 'package:hands/balloon_touch/exercise_screen.dart' show PopBurst;

void main() {
  testWidgets('early lift retries; only release after the cue pops', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HoldPractice()));
    final center = tester.getCenter(
      find.bySemanticsLabel('Balloon illustration'),
    );
    await tester.tapAt(center);
    await tester.pump();
    expect(find.textContaining('Wait for'), findsOneWidget);
    final finger = await tester.startGesture(center);
    await tester.pump();
    expect(find.text('Hold'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Lift your finger'), findsOneWidget);
    expect(find.text('Balloon popped!'), findsNothing);
    expect(find.byType(PopBurst), findsNothing);
    await finger.up();
    await tester.pump();
    expect(find.text('Balloon popped!'), findsNothing);
    expect(find.byType(PopBurst), findsOneWidget);
    expect(tester.getCenter(find.byType(PopBurst)), center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 360));
    final burstCanvas = find.descendant(
      of: find.byType(PopBurst),
      matching: find.byType(CustomPaint),
    );
    expect(
      tester.renderObject(burstCanvas),
      paints
        ..line()
        ..path(),
    );
    await tester.pumpAndSettle();
    await tester.pump();
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text('Touch the balloon'), findsOneWidget);
  });
}
