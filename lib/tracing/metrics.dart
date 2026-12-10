import 'dart:math' as math;

import '../balloon_touch/session.dart' show Pause, TouchKind;
import 'path_geometry.dart';
import 'session.dart';

class TraceMetrics {
  const TraceMetrics({
    required this.measured,
    required this.inside,
    required this.distance,
    required this.samples,
    required this.excursions,
    required this.interruptions,
    required this.overlapping,
    required this.completion,
    required this.attempt,
  });

  final Duration measured, inside;
  final double distance;
  final int samples, excursions, interruptions, overlapping;
  final Duration? completion, attempt;

  double? get deviation => samples == 0 ? null : distance / samples;
  double? get onTrack => _percentage(inside, measured);
}

double? _percentage(Duration inside, Duration total) => total == Duration.zero
    ? null
    : 100 * inside.inMicroseconds / total.inMicroseconds;

Duration unpausedDuration(
  DateTime start,
  DateTime end,
  Iterable<Pause> pauses,
) {
  var elapsed = end.difference(start);
  for (final pause in pauses) {
    final from = pause.pausedAt.isAfter(start) ? pause.pausedAt : start;
    final resume = pause.resumedAt ?? end;
    final to = resume.isBefore(end) ? resume : end;
    if (to.isAfter(from)) elapsed -= to.difference(from);
  }
  return elapsed.isNegative ? Duration.zero : elapsed;
}

/// Each interval between consecutive primary samples uses its starting
/// sample's corridor classification. The last sample contributes distance
/// but no unobserved tail duration. Invalid entry and overlapping Actions
/// contribute neither distance nor contact time; excursion state starts fresh
/// with each Action, including after pause or cancellation.
TraceMetrics measureTrace({
  required TracePath path,
  required List<RecordedTraceAction> actions,
  required DateTime? firstContact,
  required DateTime? completedAt,
  required DateTime endedAt,
  required Iterable<Pause> pauses,
}) {
  var total = Duration.zero, inside = Duration.zero;
  var deviation = 0.0;
  var count = 0, excursions = 0, interruptions = 0, overlapping = 0;
  DateTime? firstTouch;
  for (final action in actions) {
    if (action.contact == TraceContact.overlapping) {
      overlapping++;
      continue;
    }
    firstTouch ??= action.samples.firstOrNull?.time;
    if (action.contact != TraceContact.primary) continue;
    final kind = action.samples.firstOrNull?.kind;
    if (action.termination == TraceTermination.liftOff &&
        (kind == TouchKind.finger || kind == TouchKind.stylus)) {
      interruptions++;
    }
    TraceSample? previous;
    var wasInside = false;
    for (final sample in action.samples) {
      final distance = path.distance(sample.position);
      final isInside = distance <= path.width / 2;
      deviation += distance;
      count++;
      if (previous != null) {
        final interval = unpausedDuration(previous.time, sample.time, pauses);
        total += interval;
        if (wasInside) {
          inside += interval;
          if (!isInside) excursions++;
        }
      }
      previous = sample;
      wasInside = isInside;
    }
  }
  final start = firstTouch ?? firstContact;
  return TraceMetrics(
    measured: total,
    inside: inside,
    distance: deviation,
    samples: count,
    excursions: excursions,
    interruptions: interruptions,
    overlapping: overlapping,
    completion: firstContact == null || completedAt == null
        ? null
        : unpausedDuration(firstContact, completedAt, pauses),
    attempt: start == null
        ? null
        : unpausedDuration(start, completedAt ?? endedAt, pauses),
  );
}

typedef TraceTotals = ({
  double? completionSeconds,
  double? onTrack,
  double? deviation,
  int attempted,
  int completed,
});

TraceTotals aggregateTraces(Iterable<TraceMetrics> metrics) {
  var total = Duration.zero, inside = Duration.zero, completion = Duration.zero;
  var distance = 0.0;
  var samples = 0, attempted = 0, completed = 0;
  for (final m in metrics) {
    total += m.measured;
    inside += m.inside;
    distance += m.distance;
    samples += m.samples;
    if (m.attempt != null) attempted++;
    if (m.completion case final elapsed?) {
      completion += elapsed;
      completed++;
    }
  }
  return (
    completionSeconds: completed == 0 ? null : seconds(completion) / completed,
    onTrack: _percentage(inside, total),
    deviation: samples == 0 ? null : distance / samples,
    attempted: attempted,
    completed: completed,
  );
}

double seconds(Duration elapsed) =>
    math.max(0, elapsed.inMicroseconds) / Duration.microsecondsPerSecond;
