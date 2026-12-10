import 'package:flutter_test/flutter_test.dart';
import 'package:hands/database.dart';
import 'package:hands/models.dart';
import 'package:hands/plan_rules.dart';

// Synthetic data only. 2026-03-02 is a Monday.
DateTime day(int d, [int hour = 0]) => DateTime(2026, 3, d, hour);
final today = day(16, 18);

const everyDay = {1, 2, 3, 4, 5, 6, 7};

PlanItem item({int level = 1, int trials = 10, int runs = 1}) => (
  exercise: 'Balloon Touch',
  difficultyLevel: level,
  trials: trials,
  runs: runs,
);

PlanVersion version(
  DateTime from,
  List<PlanItem> items, {
  Set<int> weekdays = everyDay,
}) => (effectiveFrom: from, plan: Plan(weekdays: weekdays, items: items));

var _runId = 0;
ExerciseRunRow run(
  DateTime startedAt, {
  int level = 1,
  int trials = 10,
  RunOutcome outcome = RunOutcome.completed,
}) => ExerciseRunRow(
  id: 'r${_runId++}',
  sessionId: 's',
  exercise: 'Balloon Touch',
  difficultyLevel: level,
  balloonCount: trials,
  areaWidth: 1000,
  areaHeight: 600,
  startedAt: startedAt,
  endedAt: startedAt.add(const Duration(minutes: 2)),
  outcome: outcome,
);

void main() {
  group("today's Plan progress", () {
    test('with no Plan it is a no-Plan day with nothing to do', () {
      final p = planProgress(const [], const [], today);
      expect(p.day, PlanDay.noPlan);
      expect(p.total, 0);
    });

    test('a weekday the Plan does not apply to is a Rest day', () {
      final history = [
        version(day(1), [item()], weekdays: {DateTime.tuesday}),
      ];
      final p = planProgress(history, [run(day(16, 9))], today);
      expect(p.day, PlanDay.restDay);
      expect(p.total, 0);
    });

    test('a run count of 2 is two Plan items, none done yet', () {
      final history = [
        version(day(1), [item(runs: 2), item(level: 2)]),
      ];
      final p = planProgress(history, const [], today);
      expect(p.day, PlanDay.planDay);
      expect(p.done, isEmpty);
      expect(p.next, item());
      expect(p.upcoming, [item(), item(level: 2)]);
      expect(p.total, 3);
    });

    test('a free-practice run with matching settings completes a Plan item '
        '(runs carry no record of how they were started)', () {
      final history = [
        version(day(1), [item(level: 2)]),
      ];
      final p = planProgress(history, [run(day(16, 9), level: 2)], today);
      expect(p.done, [item(level: 2)]);
      expect(p.next, isNull);
      expect(p.total, 1);
    });

    test('a stopped run never completes a Plan item', () {
      final history = [
        version(day(1), [item()]),
      ];
      final p = planProgress(history, [
        run(day(16, 9), outcome: RunOutcome.stopped),
      ], today);
      expect(p.done, isEmpty);
      expect(p.next, item());
    });

    test('each Plan item is done by one run; other runs are Extra runs', () {
      final history = [
        version(day(1), [item(runs: 2), item(level: 2), item(trials: 20)]),
      ];
      final p = planProgress(history, [
        run(day(16, 9)),
        run(day(16, 10), level: 3), // Extra run: no Plan item has level 3
        run(day(16, 11), trials: 20),
        run(day(16, 12), trials: 20), // Extra run: that item is done
      ], today);
      expect(p.done, [item(), item(trials: 20)]);
      expect(p.next, item());
      expect(p.upcoming, [item(level: 2)]);
      expect(p.total, 4);
    });

    test('only runs on that local day count', () {
      final history = [
        version(day(1), [item()]),
      ];
      final p = planProgress(history, [
        run(day(15, 23)),
        run(day(17, 0)),
      ], today);
      expect(p.done, isEmpty);
    });

    test('a Plan changed mid-day applies at once and today\'s runs are '
        'matched again', () {
      final history = [
        version(day(1), [item()]),
        version(day(16, 15), [item(level: 2), item()]),
      ];
      final runs = [run(day(16, 9)), run(day(16, 10), level: 2)];
      final p = planProgress(history, runs, today);
      expect(p.done, [item(level: 2), item()]);
      expect(p.total, 2);
    });
  });
}
