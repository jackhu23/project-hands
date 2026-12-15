import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/patient_result_screen.dart';

void main() {
  Widget screen({
    bool completed = true,
    bool celebrate = true,
    bool reduceMotion = false,
    VoidCallback? onDetails,
  }) => MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: PatientResultScreen(
          patientId: 'P-014',
          completed: completed ? 7 : 2,
          planned: 7,
          isComplete: completed,
          celebrate: celebrate,
          onBack: () {},
          onDetails: onDetails ?? () {},
        ),
      ),
    ),
  );

  final confetti = find.byKey(const ValueKey('finish-confetti'));

  testWidgets(
    'celebrates a fresh completion once and allows immediate navigation',
    (tester) async {
      var opened = 0;
      await tester.pumpWidget(screen(onDetails: () => opened++));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Patient P-014'), findsOneWidget);
      expect(find.text('7 of 7 balloons popped'), findsOneWidget);
      expect(confetti, findsOneWidget);
      await tester.tap(find.text('View session details'));
      expect(opened, 1);
      await tester.pump(const Duration(seconds: 3));
      expect(confetti, findsNothing);
      await tester.pumpWidget(screen());
      expect(confetti, findsNothing);
    },
  );

  testWidgets('an early stop shows the actual count and skips celebration', (
    tester,
  ) async {
    await tester.pumpWidget(screen(completed: false));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Session ended'), findsOneWidget);
    expect(find.text('2 of 7 balloons popped'), findsOneWidget);
    expect(confetti, findsNothing);
  });

  testWidgets(
    'a historical completion retains its result without replaying confetti',
    (tester) async {
      await tester.pumpWidget(screen(celebrate: false));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Practice complete!'), findsOneWidget);
      expect(confetti, findsNothing);
    },
  );

  testWidgets(
    'reduced motion stops confetti immediately and turning motion back on does not replay it',
    (tester) async {
      await tester.pumpWidget(screen());
      await tester.pump(const Duration(milliseconds: 150));
      expect(confetti, findsOneWidget);
      await tester.pumpWidget(screen(reduceMotion: true));
      expect(confetti, findsNothing);
      await tester.pumpWidget(screen());
      expect(confetti, findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(screen(reduceMotion: true));
      expect(confetti, findsNothing);
    },
  );
}
