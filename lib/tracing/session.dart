import 'dart:math' as math;
import 'dart:ui';

import '../balloon_touch/session.dart'
    show Pause, SessionStatus, TouchKind, randomId;
import 'path_geometry.dart';

const tracingExercise = 'Tracing';

enum TraceContact { primary, outsideEntry, overlapping }

enum TraceTermination {
  liftOff,
  completed,
  canceled,
  paused,
  stopped,
  trialEnded,
  recording,
  interrupted,
}

typedef TraceInput = ({
  Duration stamp,
  Offset position,
  double? pressure,
  TouchKind kind,
});

typedef TraceSample = ({
  DateTime time,
  Offset position,
  double? pressure,
  TouchKind kind,
});

typedef RecordedTraceAction = ({
  TraceContact contact,
  TraceTermination termination,
  List<TraceSample> samples,
});

class TraceAction {
  TraceAction(this.contact, this.touchdown, TraceInput input)
    : _stamp = input.stamp {
    add(input);
  }

  final id = randomId();
  final TraceContact contact;
  final DateTime touchdown;
  final Duration _stamp;
  final samples = <TraceSample>[];
  TraceTermination? termination;
  DateTime? endedAt;

  void add(TraceInput input) {
    final time = touchdown.add(input.stamp - _stamp);
    samples.add((
      time: samples.isEmpty || !time.isBefore(samples.last.time)
          ? time
          : samples.last.time,
      position: input.position,
      pressure: input.pressure,
      kind: input.kind,
    ));
  }

  void finish(TraceTermination reason, DateTime time) {
    termination = reason;
    endedAt = time.isBefore(samples.last.time) ? samples.last.time : time;
  }
}

class TraceTrial {
  TraceTrial(this.number, this.path, this.presentedAt);

  final id = randomId();
  final int number;
  final TracePath path;
  final DateTime presentedAt;
  final actions = <TraceAction>[];
  DateTime? firstContact, completedAt;
  int _checkpoint = 0;

  double get coverage => _checkpoint / (path.checkpoints.length - 1);
  Offset get reentry => path.checkpoints[_checkpoint];
  bool canEnter(Offset p) =>
      path.contains(p) &&
      (p - reentry).distance <=
          (firstContact == null ? path.endpointRadius : path.reentryRadius);

  // Check short spans between neighboring samples so an ordinary fast move
  // needn't land precisely on a checkpoint. Large jumps are checked only
  // at their destination. This also limits advancement on sparse input.
  bool advance(Offset from, Offset to) {
    final distance = (to - from).distance;
    final steps = distance <= path.spacing * 2
        ? math.max(1, (distance / (path.checkRadius / 2)).ceil())
        : 1;
    final last = path.checkpoints.length - 1;
    for (var i = 1; i <= steps && _checkpoint < last - 1; i++) {
      if (_checkpoint > 0 && distance == 0) break;
      final p = Offset.lerp(from, to, i / steps)!;
      if (path.reachesCheckpoint(_checkpoint + 1, p)) {
        _checkpoint++;
      }
    }
    if (_checkpoint == last - 1 &&
        (path.end - to).distance <= path.endpointRadius &&
        path.contains(to)) {
      _checkpoint = last;
      return true;
    }
    return false;
  }
}

/// One Session and Exercise Run, matching the current one-run app flow.
class TracingSession {
  TracingSession({
    required this.patientId,
    required this.difficulty,
    required this.requested,
    required this.area,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    startedAt = _clock();
    _lastAt = startedAt;
    _present(startedAt);
  }

  final id = randomId(), runId = randomId();
  final String patientId;
  final int difficulty, requested;
  final Size area;
  final DateTime Function() _clock;
  late final DateTime startedAt;
  late DateTime _lastAt;
  DateTime? endedAt;
  SessionStatus status = SessionStatus.running;
  final trials = <TraceTrial>[];
  final pauses = <Pause>[];
  final _actions = <int, TraceAction>{};
  final _held = <int>{};

  DateTime _latest(DateTime at) {
    if (at.isAfter(_lastAt)) _lastAt = at;
    return _lastAt;
  }

  DateTime _now() => _latest(_clock());

  TraceTrial get trial => trials.last;
  int get attempted => trials
      .where((t) => t.actions.any((a) => a.contact != TraceContact.overlapping))
      .length;
  int get completed => trials.where((t) => t.completedAt != null).length;
  bool get ended => endedAt != null;

  void _present(DateTime at) => trials.add(
    TraceTrial(
      trials.length + 1,
      TracePath.forTrial(difficulty, trials.length + 1, area),
      at,
    ),
  );

  void down(int pointer, TraceInput input) {
    if (status != SessionStatus.running || _held.contains(pointer)) return;
    final role = _held.isNotEmpty
        ? TraceContact.overlapping
        : trial.canEnter(input.position)
        ? TraceContact.primary
        : TraceContact.outsideEntry;
    _held.add(pointer);
    final action = TraceAction(role, _now(), input);
    _actions[pointer] = action;
    trial.actions.add(action);
    if (role == TraceContact.primary) trial.firstContact ??= action.touchdown;
  }

  /// Returns true when a Trial completes. Only the valid primary Action can
  /// advance it. Pointer up is a real sample and can reach the endpoint.
  bool move(int pointer, TraceInput input) {
    final action = _actions[pointer];
    if (action == null) return false;
    final previous = action.samples.last.position;
    action.add(input);
    _latest(action.samples.last.time);
    if (action.contact != TraceContact.primary ||
        !trial.advance(previous, input.position)) {
      return false;
    }
    final at = action.samples.last.time;
    action.finish(TraceTermination.completed, at);
    _actions.remove(pointer);
    _finishActions(TraceTermination.trialEnded, at);
    trial.completedAt = at;
    if (completed == requested) {
      endedAt = at;
      status = SessionStatus.completed;
    } else {
      _present(at);
    }
    return true;
  }

  bool up(int pointer, TraceInput input) {
    final completed = move(pointer, input);
    _held.remove(pointer);
    final action = _actions.remove(pointer);
    action?.finish(TraceTermination.liftOff, action.samples.last.time);
    return completed;
  }

  void cancel(int pointer) {
    _held.remove(pointer);
    _actions.remove(pointer)?.finish(TraceTermination.canceled, _now());
  }

  void _finishActions(TraceTermination reason, DateTime at) {
    for (final action in _actions.values) {
      action.finish(reason, at);
    }
    _actions.clear();
  }

  void pause() {
    if (status != SessionStatus.running) return;
    final at = _now();
    _finishActions(TraceTermination.paused, at);
    _held.clear();
    pauses.add(Pause(at));
    status = SessionStatus.paused;
  }

  void resume() {
    if (status != SessionStatus.paused) return;
    pauses.last.resumedAt = _now();
    status = SessionStatus.running;
  }

  void stop() {
    if (ended) return;
    final at = _now();
    _finishActions(TraceTermination.stopped, at);
    if (status == SessionStatus.paused) pauses.last.resumedAt = at;
    _held.clear();
    endedAt = at;
    status = SessionStatus.stopped;
  }
}
