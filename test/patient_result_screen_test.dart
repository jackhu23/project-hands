import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/patient_result_screen.dart';
import 'package:hands/database.dart';

void main() {
  Future<void> showResult(
    WidgetTester tester, {
    bool completed = true,
    bool celebrate = true,
    bool reduceMotion = false,
    VoidCallback? details,
    PatientPlanStreak? planStreak,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: PatientResultScreen(
            patientId: 'P07',
            planStreak: planStreak,
            completed: completed ? 7 : 2,
            planned: 7,
            isComplete: completed,
            celebrate: celebrate,
            onBack: () {},
            onDetails: details ?? () {},
          ),
        ),
      ),
    );
  }

  testWidgets(
    'plan streak appears beside the count and distinguishes no plan',
    (tester) async {
      await showResult(
        tester,
        celebrate: false,
        planStreak: (hasPlan: true, days: 3),
      );
      expect(find.text('3'), findsOneWidget);
      expect(find.text('CURRENT PLAN STREAK'), findsOneWidget);
      expect(find.text('plan days'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('3')).dx,
        greaterThan(tester.getTopLeft(find.text('7/7')).dx),
      );
      await showResult(
        tester,
        celebrate: false,
        planStreak: (hasPlan: false, days: null),
      );
      expect(find.text('No plan yet'), findsOneWidget);
    },
  );

  testWidgets(
    'completed shows real patient and count; details works during confetti',
    (tester) async {
      var opened = false;
      await showResult(tester, details: () => opened = true);
      expect(find.text('Patient: P07'), findsOneWidget);
      expect(find.text('7/7'), findsOneWidget);
      expect(find.text('You reached the lighthouse!'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.ensureVisible(find.text('View session details'));
      await tester.tap(find.text('View session details'));
      expect(opened, isTrue);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('stopped run is neutral and shows partial count', (tester) async {
    await showResult(tester, completed: false);
    expect(find.text('2/7'), findsOneWidget);
    expect(find.text('Session ended'), findsOneWidget);
    expect(find.text('You reached the lighthouse!'), findsNothing);
    expect(tester.binding.transientCallbackCount, 0);
  });
  testWidgets('history entry and reduce motion do not animate', (tester) async {
    await showResult(tester, celebrate: false);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(const SizedBox.shrink());
    await showResult(tester, reduceMotion: true);
    expect(tester.binding.transientCallbackCount, 0);
  });
  testWidgets('leaving while celebrating disposes animation', (tester) async {
    await showResult(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
