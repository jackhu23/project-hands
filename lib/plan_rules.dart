import 'package:flutter/foundation.dart';

import 'database.dart';
import 'models.dart';

/// What a day is for the Patient's Plan.
enum PlanDay { planDay, restDay, noPlan }

/// Today's Plan progress: each Plan item on its own (a [PlanItem] with
/// `runs: 1`), in Plan order.
@immutable
class PlanProgress {
  const PlanProgress(this.day, this.done, this.notDone);

  final PlanDay day;
  final List<PlanItem> done;
  final List<PlanItem> notDone;

  PlanItem? get next => notDone.firstOrNull;
  List<PlanItem> get upcoming => notDone.skip(1).toList();
  int get total => done.length + notDone.length;
}

/// The Plan progress of the local [date], under the newest Plan version
/// that day.
PlanProgress planProgress(
  List<PlanVersion> history,
  List<ExerciseRunRow> runs,
  DateTime date,
) {
  final start = _localDay(date);
  final end = DateTime(start.year, start.month, start.day + 1);
  return _progress(_planAt(history, end, inclusive: false), start, runs);
}

/// Local midnight of [t]; cloud timestamps arrive in UTC.
DateTime _localDay(DateTime t) {
  final l = t.toLocal();
  return DateTime(l.year, l.month, l.day);
}

/// The newest Plan in [history] (oldest first) in effect at [instant].
Plan? _planAt(
  List<PlanVersion> history,
  DateTime instant, {
  bool inclusive = true,
}) => history
    .where(
      (v) => inclusive
          ? !v.effectiveFrom.isAfter(instant)
          : v.effectiveFrom.isBefore(instant),
    )
    .lastOrNull
    ?.plan;

PlanProgress _progress(Plan? plan, DateTime start, List<ExerciseRunRow> runs) {
  if (plan == null || plan.items.every((i) => i.runs < 1)) {
    return const PlanProgress(PlanDay.noPlan, [], []);
  }
  if (!plan.weekdays.contains(start.weekday)) {
    return const PlanProgress(PlanDay.restDay, [], []);
  }
  final items = [
    for (final i in plan.items)
      for (var n = 0; n < i.runs; n++)
        (
          exercise: i.exercise,
          difficultyLevel: i.difficultyLevel,
          trials: i.trials,
          runs: 1,
        ),
  ];
  final end = DateTime(start.year, start.month, start.day + 1);
  final done = List.filled(items.length, false);
  final dayRuns =
      runs
          .where(
            (r) =>
                r.outcome == RunOutcome.completed &&
                !r.startedAt.isBefore(start) &&
                r.startedAt.isBefore(end),
          )
          .toList()
        ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  for (final r in dayRuns) {
    // Plan items have no IDs: a run completes the first undone one with its
    // settings, however it was started.
    final i = items.indexed
        .where(
          (e) =>
              !done[e.$1] &&
              e.$2.exercise == r.exercise &&
              e.$2.difficultyLevel == r.difficultyLevel &&
              e.$2.trials == r.balloonCount,
        )
        .firstOrNull;
    if (i != null) done[i.$1] = true;
  }
  return PlanProgress(
    PlanDay.planDay,
    [
      for (final (n, i) in items.indexed)
        if (done[n]) i,
    ],
    [
      for (final (n, i) in items.indexed)
        if (!done[n]) i,
    ],
  );
}

const maxTrials = 30;
const maxRuns = 5;

/// Whether [plan] can be saved: at least one Plan day, and every Plan item
/// has a Level of 1 to 4, 1 to [maxTrials] Trials and 1 to [maxRuns] runs.
bool planIsValid(Plan plan) =>
    plan.weekdays.isNotEmpty &&
    plan.items.every(
      (i) =>
          i.difficultyLevel >= 1 &&
          i.difficultyLevel <= 4 &&
          i.trials >= 1 &&
          i.trials <= maxTrials &&
          i.runs >= 1 &&
          i.runs <= maxRuns,
    );

/// The Streak on the local day of [today], and whether today added to it.
typedef Streak = ({int days, bool advancedToday});

/// Consecutive finished Plan days counting back from [today]. A Plan day is
/// finished under either the version in effect at its 00:00 or its newest
/// version, so an OT edit never breaks the Streak; for the same reason a day
/// that either version makes a Rest day or no-Plan day is skipped. Today
/// counts only once finished.
Streak streak(
  List<PlanVersion> history,
  List<ExerciseRunRow> runs,
  DateTime today,
) {
  // true: finished, false: breaks the Streak, null: skipped.
  bool? finished(DateTime start) {
    final end = DateTime(start.year, start.month, start.day + 1);
    final both = [
      _progress(_planAt(history, start), start, runs),
      _progress(_planAt(history, end, inclusive: false), start, runs),
    ];
    if (both.any((p) => p.day == PlanDay.planDay && p.notDone.isEmpty)) {
      return true;
    }
    return both.any((p) => p.day != PlanDay.planDay) ? null : false;
  }

  final start = _localDay(today);
  final advancedToday = finished(start) ?? false;
  var days = advancedToday ? 1 : 0;
  if (history.isEmpty) return (days: days, advancedToday: advancedToday);
  final first = _localDay(history.first.effectiveFrom);
  for (
    var d = DateTime(start.year, start.month, start.day - 1);
    !d.isBefore(first);
    d = DateTime(d.year, d.month, d.day - 1)
  ) {
    final f = finished(d);
    if (f == false) break;
    if (f == true) days++;
  }
  return (days: days, advancedToday: advancedToday);
}
