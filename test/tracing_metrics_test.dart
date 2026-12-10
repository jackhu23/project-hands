import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hands/balloon_touch/session.dart' show Pause, TouchKind;
import 'package:hands/tracing/metrics.dart';
import 'package:hands/tracing/path_geometry.dart';
import 'package:hands/tracing/session.dart';

final _path = TracePath.forTrial(1, 1, const Size(1000, 600));
final _origin = DateTime.utc(2026);

DateTime _at(int sec) => _origin.add(Duration(seconds: sec));

RecordedTraceAction _action(
  TraceContact contact,
  TraceTermination termination,
  List<(int, double)> input,
) => (
  contact: contact,
  termination: termination,
  samples: [
    for (final (sec, deviation) in input)
      (
        time: _at(sec),
        position: _path.start + Offset(30, deviation),
        pressure: null,
        kind: TouchKind.finger,
      ),
  ],
);

void main() {
  test(
    'metrics use time weighting, the primary samples and real contact gaps',
    () {
      final metrics = measureTrace(
        path: _path,
        actions: [
          _action(TraceContact.outsideEntry, TraceTermination.liftOff, [
            (-2, 90),
            (-1, 90),
          ]),
          _action(TraceContact.primary, TraceTermination.liftOff, [
            (0, 0),
            (1, 60),
            (4, 80),
            (5, 0),
          ]),
          _action(TraceContact.overlapping, TraceTermination.liftOff, [
            (2, 900),
            (4, 0),
          ]),
          _action(TraceContact.primary, TraceTermination.canceled, [
            (9, 0),
            (13, 0),
          ]),
          _action(TraceContact.primary, TraceTermination.completed, [
            (18, 0),
            (19, 60),
            (20, 0),
          ]),
        ],
        firstContact: _at(0),
        completedAt: _at(20),
        endedAt: _at(20),
        pauses: [Pause(_at(13))..resumedAt = _at(17)],
      );
      expect(metrics.completion, const Duration(seconds: 16));
      expect(metrics.measured, const Duration(seconds: 11));
      expect(metrics.inside, const Duration(seconds: 6));
      expect(metrics.deviation, closeTo(200 / 9, .00001));
      expect(metrics.onTrack, closeTo(600 / 11, .00001));
      expect(metrics.excursions, 2);
      expect(metrics.interruptions, 1);
      expect(metrics.overlapping, 1);
    },
  );

  test('no contact and single samples have honest missing or zero metrics', () {
    TraceMetrics measure(List<RecordedTraceAction> actions) => measureTrace(
      path: _path,
      actions: actions,
      firstContact: actions.isEmpty ? null : _at(0),
      completedAt: null,
      endedAt: _at(5),
      pauses: [],
    );
    final untouched = measure([]);
    expect(untouched.onTrack, isNull);
    expect(untouched.attempt, isNull);
    expect(untouched.deviation, isNull);
    final touched = measure([
      _action(TraceContact.primary, TraceTermination.stopped, [(0, 0)]),
    ]);
    expect(touched.onTrack, isNull);
    expect(touched.completion, isNull);
    expect(touched.attempt, const Duration(seconds: 5));
    expect(touched.deviation, 0);
    expect(touched.interruptions, 0);
  });

  test(
    'aggregation weights underlying duration and samples and completed times',
    () {
      TraceMetrics result(
        int measured,
        int inside,
        double distance,
        int samples,
        int? completed,
      ) => TraceMetrics(
        measured: Duration(seconds: measured),
        inside: Duration(seconds: inside),
        distance: distance,
        samples: samples,
        excursions: 0,
        interruptions: 0,
        overlapping: 0,
        completion: completed == null ? null : Duration(seconds: completed),
        attempt: Duration(seconds: measured),
      );
      final totals = aggregateTraces([
        result(8, 8, 10, 2, 12),
        result(2, 0, 50, 8, 6),
        result(10, 2, 60, 2, null),
      ]);
      expect(totals, (
        completionSeconds: 9.0,
        onTrack: 50.0,
        deviation: 10.0,
        attempted: 3,
        completed: 2,
      ));
      expect(aggregateTraces([]).completionSeconds, isNull);
    },
  );
}
