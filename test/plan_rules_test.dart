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
    test('a Plan whose items all have no runs is a no-Plan day', () {
      final p = planProgress(
        [
          version(day(1), [item(runs: 0)]),
        ],
        [run(day(16, 9))],
        today,
      );
      expect(p.day, PlanDay.noPlan);
    });

    test('a UTC date (as from the cloud) is read as its local day', () {
      final history = [
        version(day(1), [item()]),
      ];
      // Late or early local times land on another UTC date in most zones.
      for (final t in [day(16, 21), DateTime(2026, 3, 16, 0, 30)]) {
        final p = planProgress(history, [run(day(16, 9))], t.toUtc());
        expect(p.done, [item()], reason: '$t');
      }
    });
  });

  group('Streak, the 7 cases in 03-data-and-api.md section 4', () {
    // A Plan day finished by one run of each item, at 9 am.
    List<ExerciseRunRow> finish(List<int> days, [int level = 1]) => [
      for (final d in days) run(day(d, 9), level: level),
    ];
    List<int> days(int from, int to) => [for (var d = from; d <= to; d++) d];

    final evelyn = [
      version(day(4), [item(), item(level: 2), item(level: 3)]),
    ];
    final evelynLast12 = [
      for (final level in [1, 2, 3]) ...finish(days(4, 15), level),
    ];

    test('Evelyn, every day, last 12 days finished, today 1 of 3', () {
      final s = streak(evelyn, [...evelynLast12, run(day(16, 9))], today);
      expect(s.days, 12);
      expect(s.advancedToday, isFalse);
    });

    test('...then she finishes today', () {
      final s = streak(evelyn, [
        ...evelynLast12,
        for (final level in [1, 2, 3]) run(day(16, 9), level: level),
      ], today);
      expect(s.days, 13);
      expect(s.advancedToday, isTrue);
    });

    test('Rosa M/W/F: a Rest day neither counts nor breaks the Streak', () {
      final rosa = [
        version(day(4), [item()], weekdays: {1, 3, 5}),
      ];
      // Wed 4, Fri 6, Mon 9, Wed 11, Fri 13, Mon 16 finished; today Tue 17.
      final s = streak(rosa, finish([4, 6, 9, 11, 13, 16]), day(17, 18));
      expect(s.days, 6);
      expect(s.advancedToday, isFalse);
    });

    test('a Plan day missed yesterday, today in progress', () {
      final s = streak(
        [
          version(day(10), [item(), item(level: 2)]),
        ],
        [...finish(days(10, 14)), ...finish(days(10, 14), 2), run(day(16, 9))],
        today,
      );
      expect(s.days, 0);
      expect(s.advancedToday, isFalse);
    });

    test('no Plan ever', () {
      final s = streak(const [], finish(days(10, 16)), today);
      expect(s.days, 0);
      expect(s.advancedToday, isFalse);
    });

    test('the OT adds an item at 5 pm after all items were done', () {
      final s = streak(
        [
          version(day(10), [item()]),
          version(day(14, 17), [item(), item(level: 2)]),
          version(day(16, 17), [item(), item(level: 3)]),
        ],
        [
          ...finish(days(10, 16)),
          ...finish([15, 16], 2),
        ],
        today,
      );
      expect(s.days, 7);
      expect(s.advancedToday, isTrue);
    });

    test('the Plan is created today and finished', () {
      final s = streak(
        [
          version(day(16, 10), [item()]),
        ],
        finish(days(10, 16)),
        today,
      );
      expect(s.days, 1);
      expect(s.advancedToday, isTrue);
    });
  });

  group('Streak, beyond the spec cases', () {
    test('a Plan day the OT turns into a Rest day at noon, unfinished, is '
        'skipped', () {
      // 2026-03-15 is a Sunday.
      final s = streak(
        [
          version(day(10), [item()]),
          version(day(15, 12), [item()], weekdays: {1, 2, 3, 4, 5, 6}),
        ],
        [
          for (final d in [10, 11, 12, 13, 14, 16]) run(day(d, 9)),
        ],
        today,
      );
      expect(s.days, 6);
      expect(s.advancedToday, isTrue);
    });

    test('a Plan whose items all have no runs never counts', () {
      final s = streak(
        [
          version(day(10), [item(runs: 0)]),
        ],
        [for (var d = 10; d <= 16; d++) run(day(d, 9))],
        today,
      );
      expect(s.days, 0);
      expect(s.advancedToday, isFalse);
    });

    test('UTC Plan times and today (as from the cloud) use local days', () {
      // Saved at 21:00 local on the 14th, which is often the 15th in UTC.
      final s = streak(
        [
          version(day(14, 21).toUtc(), [item()]),
        ],
        [run(day(14, 22)), run(day(15, 9)), run(day(16, 9))],
        day(16, 21).toUtc(),
      );
      expect(s.days, 3);
      expect(s.advancedToday, isTrue);
    });
  });
}
