import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../balloon_touch/session.dart' show SessionStatus, TouchKind;
import '../database.dart';
import '../theme.dart';
import 'exercise_demo.dart';
import 'recording.dart';
import 'run_summary_screen.dart';
import 'session.dart';
import 'tracing_painter.dart';

class TracingExerciseScreen extends StatefulWidget {
  const TracingExerciseScreen({
    super.key,
    required this.database,
    required this.patientId,
    required this.difficulty,
    required this.paths,
  });

  final HandsDatabase database;
  final String patientId;
  final int difficulty, paths;

  @override
  State<TracingExerciseScreen> createState() => _TracingExerciseScreenState();
}

class _TracingExerciseScreenState extends State<TracingExerciseScreen> {
  late final _recorder = TraceRecorder(widget.database);
  late final AppLifecycleListener _lifecycle;
  late final Timer _checkpoint;
  final _drawing = ValueNotifier(0);
  final _hint = ValueNotifier('Touch Start and follow the path');
  TracingSession? _session;
  bool _dirty = false, _writing = false, _saveFailed = false, _immersive = true;

  @override
  void initState() {
    super.initState();
    unawaited(WakelockPlus.enable());
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) _pause();
      },
    );
    _checkpoint = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_dirty && _session?.ended == false) unawaited(_save());
    });
  }

  void _leaveStage() {
    if (!_immersive) return;
    _immersive = false;
    unawaited(WakelockPlus.disable());
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }

  @override
  void dispose() {
    _checkpoint.cancel();
    _lifecycle.dispose();
    _drawing.dispose();
    _hint.dispose();
    _leaveStage();
    super.dispose();
  }

  void _start(Size area) {
    if (!mounted || _session != null) return;
    setState(() {
      _session = TracingSession(
        patientId: widget.patientId,
        difficulty: widget.difficulty,
        requested: widget.paths,
        area: area,
      );
    });
    _requestSave();
  }

  void _requestSave() {
    _dirty = true;
    unawaited(_save());
  }

  Future<void> _save() async {
    final session = _session!;
    if (_writing) return;
    _writing = true;
    try {
      while (_dirty) {
        _dirty = false;
        final ended = session.ended;
        await _recorder.save(session);
        if (!mounted) return;
        if (_saveFailed) setState(() => _saveFailed = false);
        if (ended) {
          _leaveStage();
          Navigator.of(context).pushReplacement<void, void>(
            MaterialPageRoute(
              builder: (_) => TracingRunSummary(
                database: widget.database,
                runId: session.runId,
                patientId: session.patientId,
              ),
            ),
          );
          return;
        }
      }
    } catch (error, stack) {
      debugPrintStack(
        label: 'Tracing save failed: ${error.runtimeType}',
        stackTrace: stack,
      );
      _dirty = true;
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      _writing = false;
    }
  }

  void _pause() {
    final session = _session;
    if (session?.status != SessionStatus.running) return;
    setState(session!.pause);
    _requestSave();
  }

  void _resume() {
    setState(_session!.resume);
    _updateHint();
    _requestSave();
  }

  void _end() {
    setState(_session!.stop);
    _requestSave();
  }

  static TraceInput _input(PointerEvent event) => (
    stamp: event.timeStamp,
    position: event.localPosition,
    pressure: event.pressureMax > event.pressureMin ? event.pressure : null,
    kind: switch (event.kind) {
      PointerDeviceKind.stylus ||
      PointerDeviceKind.invertedStylus => TouchKind.stylus,
      PointerDeviceKind.mouse || PointerDeviceKind.trackpad => TouchKind.mouse,
      _ => TouchKind.finger,
    },
  );

  void _updateHint() {
    final trial = _session!.trial;
    final primary = trial.actions
        .where((a) => a.contact == TraceContact.primary)
        .lastOrNull;
    _hint.value = switch (primary) {
      null => 'Touch Start and follow the path',
      TraceAction(termination: null, samples: final samples)
          when (samples.last.position - trial.path.end).distance <=
              trial.path.endpointRadius =>
        'Return to the ring and follow the path',
      TraceAction(termination: null, samples: final samples) =>
        trial.path.contains(samples.last.position)
            ? 'Follow the path to Finish'
            : 'Move back toward the path',
      _ => 'Touch near the ring to keep going',
    };
  }

  void _pointer(PointerEvent event) {
    final session = _session!;
    if (session.status != SessionStatus.running) return;
    var advanced = false;
    switch (event) {
      case PointerDownEvent() when event.buttons & kPrimaryButton != 0:
        session.down(event.pointer, _input(event));
      case PointerMoveEvent():
        advanced = session.move(event.pointer, _input(event));
      case PointerUpEvent():
        advanced = session.up(event.pointer, _input(event));
      case PointerCancelEvent():
        session.cancel(event.pointer);
      default:
        return;
    }
    _dirty = true;
    _updateHint();
    _drawing.value++;
    if (advanced) setState(() {});
    if (advanced || event is PointerUpEvent || event is PointerCancelEvent) {
      _requestSave();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final paused = session?.status == SessionStatus.paused;
    final ended = session?.ended ?? false;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: HandsGradients.brand),
          child: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  excluding: paused || ended,
                  child: Column(
                    children: [
                      _band(session),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            HandsSizes.stageInset,
                            0,
                            HandsSizes.stageInset,
                            HandsSizes.stageInset,
                          ),
                          child: LayoutBuilder(
                            builder: (context, box) {
                              if (session == null) {
                                final area = box.biggest;
                                WidgetsBinding.instance.addPostFrameCallback(
                                  (_) => _start(area),
                                );
                                return const SizedBox.expand();
                              }
                              return _stage(session);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (paused || ended) _overlay(ended),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _band(TracingSession? session) {
    final number = session?.trial.number ?? 1;
    return SizedBox(
      height: HandsSizes.runBandH,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: HandsSizes.runBandPadH),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Image.asset(
                  'assets/logos/carle-health-white.png',
                  height: HandsSizes.runLogoH,
                  semanticLabel: 'Carle Health',
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: HandsColors.white,
                  borderRadius: BorderRadius.circular(HandsSizes.radiusPill),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$number of ${widget.paths}',
                      style: HandsText.sectionTitle,
                    ),
                    LinearProgressIndicator(
                      value: (session?.completed ?? 0) / widget.paths,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(
                        HandsSizes.radiusPill,
                      ),
                      backgroundColor: HandsColors.panel,
                      color: HandsColors.tealMid,
                      semanticsLabel: 'Paths completed',
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: _button(
                  'Pause',
                  session == null ? null : _pause,
                  icon: Icons.pause,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stage(TracingSession session) {
    final trial = session.trial;
    return ClipRRect(
      borderRadius: BorderRadius.circular(HandsSizes.radiusStage),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: HandsGradients.stage),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              child: SizedBox.fromSize(
                size: session.area,
                child: Listener(
                  key: const ValueKey('tracing-play-area'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _pointer,
                  onPointerMove: _pointer,
                  onPointerUp: _pointer,
                  onPointerCancel: _pointer,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: TracingPainter(
                        path: trial.path,
                        area: session.area,
                        traces: () => trial.actions
                            .where((a) => a.contact == TraceContact.primary)
                            .map((a) => a.samples),
                        reentry: () =>
                            trial.firstContact == null ? null : trial.reentry,
                        repaint: _drawing,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.all(HandsSizes.gapS),
                  child: ValueListenableBuilder(
                    valueListenable: _hint,
                    builder: (_, hint, _) => Semantics(
                      liveRegion: true,
                      child: Text(
                        _saveFailed ? 'Saving will retry shortly' : hint,
                        style: HandsText.body,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _overlay(bool ended) => DecoratedBox(
    decoration: const BoxDecoration(gradient: HandsGradients.pause),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(HandsSizes.gap),
        child: SizedBox(
          width: HandsSizes.pauseButtonW,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: HandsSizes.pauseGap,
            children: [
              Text(
                ended
                    ? (_saveFailed
                          ? "Couldn't save this run"
                          : 'Saving your run…')
                    : 'Paused',
                style: HandsText.screenTitle,
                textAlign: TextAlign.center,
              ),
              if (ended && !_saveFailed)
                const Center(
                  child: CircularProgressIndicator(color: HandsColors.white),
                ),
              if (ended && _saveFailed) _button('Try again', _requestSave),
              if (!ended) ...[
                _button('Keep going', _resume),
                _button('Watch the demo again', () => showTracingDemo(context)),
                _button('End this run', _end, color: HandsColors.pinkPill),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _button(
    String label,
    VoidCallback? onPressed, {
    IconData? icon,
    Color color = HandsColors.white,
  }) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, HandsSizes.minTouch),
      backgroundColor: color,
      foregroundColor: HandsColors.tealDeep,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: HandsSizes.gapXS,
      children: [
        if (icon != null) Icon(icon),
        Text(label, style: HandsText.buttonSmall),
      ],
    ),
  );
}
