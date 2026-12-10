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
  final start = DateTime(date.year, date.month, date.day);
  final end = DateTime(date.year, date.month, date.day + 1);
  return _progress(_planAt(history, end, inclusive: false), start, runs);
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
  if (plan == null || plan.items.isEmpty) {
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
