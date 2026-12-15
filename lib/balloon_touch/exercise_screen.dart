import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Action;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../database.dart';
import '../therapist/ot_note_card.dart';
import '../theme.dart';
import 'balloon_illustration.dart';
import 'exercise_demo.dart';
import 'hub_screen.dart';
import 'pop_sound.dart';
import 'run_summary_screen.dart';
import 'session.dart';

/// The Balloon Touch Exercise Run, on the branded stage.
class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({
    super.key,
    required this.session,
    required this.database,
  });

  final Session session;
  final HandsDatabase database;

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen>
    with SingleTickerProviderStateMixin {
  Session get _session => widget.session;
  final _balloonKey = GlobalKey();

  late final AppLifecycleListener _lifecycle;

  /// The balloon's idle float clock, in seconds; stopped under reduce motion.
  late final _life = AnimationController(
    vsync: this,
    upperBound: HandsMotion.balloonFloat.inMilliseconds / 1000,
    duration: HandsMotion.balloonFloat,
  );
  bool _reduceMotion = false;

  /// The last Pop's burst: where, how big, and the float second it froze
  /// at. The next balloon waits for it.
  ({Offset center, double bodyWidth, double? floatAt})? _burst;

  /// A marker for each recent Miss: an id for its key, and where it lifted
  /// off.
  final _markers = <(int, Offset)>[];
  var _markerIds = 0;
  Timer? _announce;

  /// Holds the summary back for the last Pop's burst.
  Timer? _toSummary;
  Timer? _arrivalCue;
  final _sound = popSoundFactory();
  bool? _soundEnabled;

  Future<void> _prepareSound() async {
    final enabled = await _sound.prepare(_session.patientId);
    if (mounted) setState(() => _soundEnabled = enabled);
  }

  void _toggleSound() {
    final enabled = _soundEnabled != true;
    setState(() => _soundEnabled = enabled);
    unawaited(_sound.setEnabled(_session.patientId, enabled));
  }

  @override
  void initState() {
    super.initState();
    // The screen stays on, and the system bars out of reach, for the run.
    unawaited(_prepareSound());
    WakelockPlus.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    // Leaving the foreground pauses a running Exercise Run, as in the demo.
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) _pause();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _reduceMotion ? _life.stop() : _life.repeat();
  }

  @override
  void dispose() {
    _announce?.cancel();
    _toSummary?.cancel();
    _arrivalCue?.cancel();
    unawaited(_sound.dispose());
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _life.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  bool get _paused => _session.status == SessionStatus.paused;

  // Like the demo, pausing drops the balloon and any touch on it. The burst
  // and markers go too, so the next balloon never waits on a burst not shown.
  void _pause() {
    if (_session.status != SessionStatus.running) return;
    setState(() {
      _session.pause();
      _burst = null;
      _markers.clear();
    });
  }

  void _resume() => setState(_session.resume);

  void _watchDemo() {
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ExerciseDemoScreen(onDone: navigator.pop),
      ),
    );
  }

  /// Saves the run as stopped and shows its summary.
  void _end() {
    _session.stop();
    _showSummary();
  }

  // Replaced, so Back never returns into the ended run. The summary's read
  // is queued after the run's last save, so it finds the run saved. The
  // callbacks outlive this screen, so they hold the navigator, not context.
  void _showSummary() {
    final navigator = Navigator.of(context);
    final database = widget.database;
    final session = _session;
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => RunSummaryScreen(
          runs: database.runs,
          missLiftOffs: database.missLiftOffs,
          otNote: () => cachedOtNote(database),
          runId: session.exerciseRun.id,
          patientId: session.patientId,
          // To My progress on a fresh hub.
          onBack: () => navigator.pushAndRemoveUntil(
            MaterialPageRoute<void>(
              builder: (_) => BalloonTouchHub(
                database: database,
                patientId: session.patientId,
                initialTab: 1,
              ),
            ),
            (route) => route.isFirst,
          ),
          onBackToPlan: () => navigator.popUntil((route) => route.isFirst),
          onGoAgain: () {
            final run = session.exerciseRun;
            // Created once here, not in the route builder, which can run again.
            final next = Session(
              patientId: session.patientId,
              balloonCount: run.balloonCount,
              difficultyLevel: run.difficultyLevel,
              onChange: session.onChange,
            );
            navigator.pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ExerciseScreen(session: next, database: database),
              ),
            );
          },
        ),
      ),
    );
  }

  bool _onBody(Offset global) {
    final box = _balloonKey.currentContext?.findRenderObject() as RenderBox?;
    final trial = _session.exerciseRun.activeTrial;
    if (box == null || trial == null) return false;
    return balloonReachContains(
      balloonBodyRect(box.size, trial.bodyWidth),
      box.globalToLocal(global),
    );
  }

  static TouchInput _input(PointerEvent event) => (
    timeStamp: event.timeStamp,
    position: event.localPosition,
    pressure: event.pressure,
    kind: switch (event.kind) {
      PointerDeviceKind.stylus ||
      PointerDeviceKind.invertedStylus => TouchKind.stylus,
      PointerDeviceKind.mouse || PointerDeviceKind.trackpad => TouchKind.mouse,
      _ => TouchKind.finger,
    },
  );

  // The Session labels each Action and applies the popping rule.
  void _down(PointerDownEvent event) {
    if (event.buttons & kPrimaryButton == 0) return;
    setState(
      () => _session.touchDown(
        event.pointer,
        _input(event),
        onBody: _onBody(event.position),
      ),
    );
  }

  void _move(PointerMoveEvent event) =>
      _session.touchMove(event.pointer, _input(event));

  void _up(PointerUpEvent event) {
    if (_session.status != SessionStatus.running) return;
    final trial = _session.exerciseRun.activeTrial;
    setState(() {
      switch (_session.touchUp(
        event.pointer,
        _input(event),
        onBody: _onBody(event.position),
      )) {
        case ActionOutcome.pop:
          if (_soundEnabled == true) unawaited(_sound.play());
          _burst = (
            center: trial!.center,
            bodyWidth: trial.bodyWidth,
            floatAt: _reduceMotion ? null : _life.value,
          );
        case ActionOutcome.miss:
          _markers.add((_markerIds++, event.localPosition));
          _announce?.cancel();
          _announce = Timer(HandsMotion.missAnnounce, () {
            if (!mounted) return;
            SemanticsService.sendAnnouncement(
              View.of(context),
              _missLabel(_session.exerciseRun.misses),
              Directionality.of(context),
            );
          });
        case ActionOutcome.overlappingTouch || null:
      }
    });
    if (_session.status == SessionStatus.completed) {
      // Separate the last note from the arrival chime and let the burst finish.
      _arrivalCue = Timer(HandsMotion.lastPop, () {
        if (_soundEnabled == true &&
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed) {
          unawaited(_sound.playCompletion());
        }
      });
      _toSummary = Timer(HandsMotion.burst, _showSummary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _session.pressingBalloon;
    final radius = BorderRadius.circular(HandsSizes.radiusStage);
    // The system back gesture abandons the run, so it is saved as stopped.
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _session.stop();
      },
      child: Scaffold(
        body: Stack(
          children: [
            // The overlay hides the run from screen readers too.
            ExcludeSemantics(
              excluding: _paused,
              child: _stage(pressed, radius),
            ),
            if (_paused) _pauseOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _stage(bool pressed, BorderRadius radius) => DecoratedBox(
    decoration: const BoxDecoration(gradient: HandsGradients.brand),
    child: SafeArea(
      child: Column(
        children: [
          _band(_session.exerciseRun),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                HandsSizes.stageInset,
                0,
                HandsSizes.stageInset,
                HandsSizes.stageInset,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: HandsGradients.stage,
                  borderRadius: radius,
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  // Only touches in the play area are Actions, and their
                  // positions are relative to its top-left.
                  child: Listener(
                    onPointerDown: _down,
                    onPointerMove: _move,
                    onPointerUp: _up,
                    onPointerCancel: (event) =>
                        setState(() => _session.touchCancel(event.pointer)),
                    behavior: HitTestBehavior.translucent,
                    child: LayoutBuilder(
                      builder: (context, constraints) =>
                          _play(constraints.biggest, pressed),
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

  Widget _play(Size area, bool pressed) {
    // Like the demo, pausing drops the balloon until the run resumes.
    if (_paused) return const SizedBox.expand();
    // Like the demo, a balloon appears once the area has a size.
    if (_burst == null) _session.presentNextTrial(area);
    final trial = _session.exerciseRun.activeTrial;
    // The child's key goes on the Positioned so a sibling coming or going
    // doesn't restart its animation.
    Widget at(Offset c, double side, Widget child) => Positioned(
      key: child.key,
      left: c.dx - side / 2,
      top: c.dy - side / 2,
      child: child,
    );
    return Stack(
      children: [
        const SizedBox.expand(),
        if (trial != null)
          at(
            trial.center,
            trial.bodyWidth * 1.75,
            // Each new balloon springs in from 15 %.
            _Once(
              key: ObjectKey(trial),
              duration: HandsMotion.inflate,
              onDone: () {},
              builder: (context, t) => Transform.scale(
                scale: 0.15 + 0.85 * _spring.transform(t),
                child: _Pulse(
                  holding: pressed,
                  child: BalloonIllustration(
                    key: _balloonKey,
                    bodyWidth: trial.bodyWidth,
                    halo: false,
                    pressed: pressed,
                    label: 'Balloon',
                    motion: _reduceMotion ? null : _life,
                  ),
                ),
              ),
            ),
          ),
        if (_burst case final b?)
          at(
            b.center,
            b.bodyWidth * 1.75,
            PopBurst(
              bodyWidth: b.bodyWidth,
              floatAt: b.floatAt,
              onDone: () => setState(() => _burst = null),
            ),
          ),
        for (final (id, c) in _markers)
          at(
            c,
            HandsSizes.missMarker,
            IgnorePointer(
              key: ValueKey(id),
              child: MissMarker(
                onDone: () =>
                    setState(() => _markers.removeWhere((m) => m.$1 == id)),
              ),
            ),
          ),
      ],
    );
  }

  /// Covers the whole run, band and all.
  Widget _pauseOverlay() {
    final radius = BorderRadius.circular(HandsSizes.radiusCard);
    return Positioned.fill(
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: HandsGradients.pause),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: HandsSizes.pauseGap,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text('Paused', style: HandsText.pausedTitle),
                  ),
                  FilledButton(
                    onPressed: _resume,
                    style: FilledButton.styleFrom(
                      fixedSize: const Size(
                        HandsSizes.pauseButtonW,
                        HandsSizes.keepGoingH,
                      ),
                      backgroundColor: HandsColors.white,
                      shape: RoundedRectangleBorder(borderRadius: radius),
                    ),
                    child: Text('Keep going', style: HandsText.keepGoing),
                  ),
                  // Over the paused run, so its time counts as paused time.
                  OutlinedButton(
                    onPressed: _watchDemo,
                    style: OutlinedButton.styleFrom(
                      fixedSize: const Size(
                        HandsSizes.pauseButtonW,
                        HandsSizes.buttonSecondaryH,
                      ),
                      foregroundColor: HandsColors.white,
                      side: const BorderSide(
                        color: HandsColors.onTealOutline,
                        width: 2,
                      ),
                      shape: RoundedRectangleBorder(borderRadius: radius),
                    ),
                    child: Text(
                      'Watch the demo again',
                      style: HandsText.completeButton,
                    ),
                  ),
                  FilledButton(
                    onPressed: _end,
                    style: FilledButton.styleFrom(
                      fixedSize: const Size(
                        HandsSizes.pauseButtonW,
                        HandsSizes.buttonSecondaryH,
                      ),
                      backgroundColor: HandsColors.pinkPill,
                      shape: RoundedRectangleBorder(borderRadius: radius),
                    ),
                    child: Text('End this run', style: HandsText.endRun),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The logo, the progress pill with the Miss chip, and Pause. The band
  /// grows when the chip drops below the pill.
  Widget _band(ExerciseRun run) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: HandsSizes.runBandPadH,
      vertical: (HandsSizes.runBandH - HandsSizes.runPillH) / 2,
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        // A wider centre fits the chip beside the pill. If even that is too
        // narrow, the chip drops below rather than squeezing either, and the
        // columns stay equal so the controls keep their size.
        final oneLine =
            constraints.maxWidth * 3 / 7 >=
            HandsSizes.runPillMinW +
                HandsSizes.runGroupGap +
                HandsSizes.missChipW;
        final side = oneLine ? 2 : 1, centre = oneLine ? 3 : 1;
        const pill = BoxConstraints(maxWidth: HandsSizes.runPillW);
        final chip = _missChip(run.misses);
        return Row(
          children: [
            Expanded(
              flex: side,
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
              flex: centre,
              child: oneLine
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: HandsSizes.runGroupGap,
                      children: [
                        Flexible(
                          child: ConstrainedBox(
                            constraints: pill,
                            child: _progressPill(run),
                          ),
                        ),
                        chip,
                      ],
                    )
                  : Column(
                      spacing: HandsSizes.runGroupGap,
                      children: [
                        ConstrainedBox(
                          constraints: pill,
                          child: _progressPill(run),
                        ),
                        chip,
                      ],
                    ),
            ),
            // The app is landscape only; this keeps a portrait window from
            // overflowing.
            Expanded(
              flex: side,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: _soundEnabled == false
                          ? 'Enable pop sound'
                          : 'Mute pop sound',
                      color: HandsColors.white,
                      icon: Icon(
                        _soundEnabled == false
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                      ),
                      onPressed: _soundEnabled == null ? null : _toggleSound,
                    ),
                    _pauseButton(),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  /// The run's Miss count, so a Patient sees that Misses count.
  Widget _missChip(int misses) => Semantics(
    label: _missLabel(misses),
    excludeSemantics: true,
    child: Container(
      height: HandsSizes.runPillH,
      padding: const EdgeInsets.symmetric(horizontal: HandsSizes.missChipPadH),
      decoration: BoxDecoration(
        color: HandsColors.white,
        borderRadius: BorderRadius.circular(HandsSizes.radiusPill),
        boxShadow: const [
          BoxShadow(
            color: HandsColors.shadow,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: HandsSizes.missChipGap,
        children: [
          CustomPaint(
            size: const Size.square(HandsSizes.missIcon),
            painter: _MissIconPainter(),
          ),
          _MissCount(misses, bump: _reduceMotion ? 0 : _markerIds),
          Text(misses == 1 ? 'miss' : 'misses', style: HandsText.missWord),
        ],
      ),
    ),
  );

  Widget _pauseButton() => FilledButton(
    onPressed: _paused ? null : _pause,
    style: FilledButton.styleFrom(
      backgroundColor: HandsColors.white,
      foregroundColor: HandsColors.tealDeep,
      disabledBackgroundColor: HandsColors.onTealLine,
      minimumSize: const Size(0, HandsSizes.runPillH),
      padding: const EdgeInsets.symmetric(horizontal: HandsSizes.pausePadH),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: HandsSizes.controlGap,
      children: [
        const Icon(Icons.pause, size: HandsSizes.pauseIcon),
        Text('Pause', style: HandsText.buttonSmall),
      ],
    ),
  );

  Widget _progressPill(ExerciseRun run) => Container(
    height: HandsSizes.runPillH,
    padding: const EdgeInsets.symmetric(horizontal: HandsSizes.runPillPadH),
    decoration: BoxDecoration(
      color: HandsColors.white,
      borderRadius: BorderRadius.circular(HandsSizes.radiusPill),
      boxShadow: const [
        BoxShadow(
          color: HandsColors.shadow,
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      spacing: HandsSizes.panelGap,
      children: [
        Text(
          '${run.completedTrials} of ${run.balloonCount}',
          style: HandsText.runCount,
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(HandsSizes.radiusPill),
            child: Container(
              height: HandsSizes.runBarH,
              color: HandsColors.panel,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: run.completedTrials / run.balloonCount,
                heightFactor: 1,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: HandsGradients.brandButton,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Plays once over [duration], giving [builder] the progress 0 to 1, then
/// calls [onDone].
class _Once extends StatefulWidget {
  const _Once({
    super.key,
    required this.duration,
    required this.onDone,
    required this.builder,
    this.behavior = AnimationBehavior.normal,
  });

  final Duration duration;

  /// Normal plays 20 times faster under reduce motion; preserve doesn't.
  final AnimationBehavior behavior;
  final VoidCallback onDone;
  final Widget Function(BuildContext, double) builder;

  @override
  State<_Once> createState() => _OnceState();
}

class _OnceState extends State<_Once> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: widget.duration,
    animationBehavior: widget.behavior,
  );

  @override
  void initState() {
    super.initState();
    _clock.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    builder: (context, _) => widget.builder(context, _clock.value),
  );
}

/// The respawn's spring, overshooting past full size.
const _spring = Cubic(0.3, 1.6, 0.5, 1);

/// A Pop, as in balloon-pop-spec.md, over 1200 ms: the body squashes,
/// stretches and bursts; motion lines flash; rubber shreds fly out, spin
/// and drop; the string hops and falls. It starts from the float second
/// [floatAt] (null: at rest) so the balloon doesn't jump.
class PopBurst extends StatelessWidget {
  const PopBurst({
    super.key,
    required this.bodyWidth,
    this.floatAt,
    required this.onDone,
  });

  final double bodyWidth;
  final double? floatAt;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => _Once(
    duration: HandsMotion.burst,
    onDone: onDone,
    builder: (context, t) => CustomPaint(
      size: Size.square(bodyWidth * 1.75),
      painter: _BurstPainter(t, bodyWidth, floatAt),
    ),
  );
}

/// CSS-style keyframes: (time, value, easing to the next frame).
double _keys(double t, List<(double, double, Curve)> frames) {
  if (t <= frames.first.$1) return frames.first.$2;
  for (var i = 1; i < frames.length; i++) {
    final (t1, v1, _) = frames[i];
    if (t <= t1) {
      final (t0, v0, curve) = frames[i - 1];
      return v0 + (v1 - v0) * curve.transform((t - t0) / (t1 - t0));
    }
  }
  return frames.last.$2;
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter(this.t, this.bodyWidth, this.floatAt);

  final double t, bodyWidth;
  final double? floatAt;

  static const _gravity = Cubic(0.55, 0, 1, 0.45);
  static const _flash = Cubic(0.2, 0.9, 0.3, 1);
  static const _fling = Cubic(0.12, 0.8, 0.3, 1);

  static final _shredA = Path()
    ..moveTo(-12, -4)
    ..cubicTo(-5, -12, 7, -12, 12, -3)
    ..cubicTo(5, -6, -2, -3, -7, 5)
    ..close();
  static final _shredB = Path()
    ..moveTo(-9, -7)
    ..cubicTo(0, -9, 9, -5, 10, 5)
    ..cubicTo(4, 0, -3, 0, -10, 3)
    ..close();
  static final _shredC = Path()
    ..moveTo(-10, -6)
    ..cubicTo(-2, -10, 8, -8, 11, 0)
    ..cubicTo(4, -3, -3, -1, -8, 6)
    ..close();
  static final _shredD = Path()
    ..moveTo(-8, -6)
    ..cubicTo(0, -8, 8, -4, 9, 4)
    ..cubicTo(3, 0, -3, 0, -9, 2)
    ..close();

  /// Each shred: shape, dark or not, where it flies and its spin (degrees).
  static final _shreds = [
    (_shredA, false, -120.0, -70.0, -260.0),
    (_shredB, true, 118.0, -92.0, 300.0),
    (_shredC, false, -138.0, 28.0, -180.0),
    (_shredA, false, 132.0, 40.0, 220.0),
    (_shredD, true, -40.0, -142.0, 160.0),
    (_shredB, false, 52.0, 112.0, -240.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    enterBalloonArt(canvas, size, bodyWidth, floatAt);

    // The string and knot hop up, then fall and fade.
    if (t < 0.92) {
      const ease = Curves.ease;
      final x = _keys(t, const [(0.27, 0, _gravity), (0.85, 6, ease)]);
      final y = _keys(t, const [
        (0.2, 0, ease),
        (0.27, -10, _gravity),
        (0.85, 190, ease),
        (0.92, 200, ease),
      ]);
      final turn = _keys(t, const [
        (0.2, 0, ease),
        (0.27, -6, _gravity),
        (0.85, 14, ease),
      ]);
      final fade = _keys(t, const [(0.85, 1, ease), (0.92, 0, ease)]);
      canvas
        ..saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade))
        ..translate(100 + x, 203 + y)
        ..rotate(turn * pi / 180)
        ..translate(-100, -203);
      paintBalloonTail(canvas, floatAt);
      canvas.restore();
    }

    // The body squashes, stretches, over-inflates, then is gone.
    if (t < 0.206) {
      double scale(double squash, double stretch) => _keys(t, [
        (0, 1, Curves.easeOut),
        (0.08, squash, Curves.easeInOut),
        (0.15, stretch, Curves.easeIn),
        (0.2, 1.16, Curves.linear),
      ]);
      canvas
        ..save()
        ..translate(100, 121.75)
        ..scale(scale(1.08, 0.94), scale(0.9, 1.08))
        ..translate(-100, -121.75);
      paintBalloonBody(canvas);
      canvas.restore();
    }

    // Eight motion lines flash out from the centre.
    if (t >= 0.2 && t < 0.42) {
      final line = Paint()
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = HandsColors.popLines.withValues(
          alpha: _keys(t, const [(0.2, 1, _flash), (0.42, 0, _flash)]),
        );
      canvas
        ..save()
        ..translate(100, 112)
        ..scale(_keys(t, const [(0.2, 0.6, _flash), (0.42, 1.4, _flash)]));
      for (var i = 0; i < 8; i++) {
        final d = Offset.fromDirection(i * pi / 4);
        canvas.drawLine(d * 72, d * 92, line);
      }
      canvas.restore();
    }

    // The shreds fly out and spin, then drop, shrink and fade.
    if (t >= 0.2 && t < 0.85) {
      final out = _fling.transform(((t - 0.2) / 0.35).clamp(0, 1));
      final drop = Curves.easeIn.transform(((t - 0.55) / 0.3).clamp(0, 1));
      for (final (shape, dark, x, y, spin) in _shreds) {
        final color = dark ? HandsColors.balloonDark : HandsColors.balloon;
        canvas
          ..save()
          ..translate(100 + x * out, 112 + y * out + 60 * drop)
          ..rotate(spin * (out + 0.4 * drop) * pi / 180)
          ..scale(1 - 0.3 * drop)
          ..drawPath(shape, Paint()..color = color.withValues(alpha: 1 - drop))
          ..restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BurstPainter old) =>
      old.t != t || old.bodyWidth != bodyWidth || old.floatAt != floatAt;
}

String _missLabel(int misses) => '$misses ${misses == 1 ? 'miss' : 'misses'}';

/// The Miss chip's icon: a coral ring around a dot.
class _MissIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas
      ..drawCircle(
        c,
        8.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = HandsColors.coral,
      )
      ..drawCircle(c, 3.5, Paint()..color = HandsColors.coral);
  }

  @override
  bool shouldRepaint(_MissIconPainter old) => false;
}

/// The Miss chip's number. Each new count, unless [bump] is off, springs
/// from 1.45 times in coral back to ink.
class _MissCount extends StatelessWidget {
  const _MissCount(this.misses, {required this.bump});

  final int misses;

  /// Lift-off Misses so far; each new one replays the bump, and 0 shows none.
  final int bump;

  Widget _text(Color color) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 14),
    child: Text(
      '$misses',
      textAlign: TextAlign.center,
      style: HandsText.missCount.copyWith(color: color),
    ),
  );

  @override
  Widget build(BuildContext context) => bump == 0
      ? _text(HandsColors.ink)
      : _Once(
          key: ValueKey(bump),
          duration: HandsMotion.missBump,
          onDone: () {},
          builder: (context, t) {
            final k = _spring.transform(t);
            return Transform.scale(
              scale: 1.45 - 0.45 * k,
              child: _text(
                Color.lerp(HandsColors.coral, HandsColors.ink, k.clamp(0, 1))!,
              ),
            );
          },
        );
}

/// A Miss's soft coral ripple, as in miss-marker-spec.md: two rings spread
/// and fade, the second 120 ms behind, round a dot that pops in, then
/// lingers (longer than the spec, at the project lead's request) and fades
/// by 1.2 s. Under reduce motion a ring and the dot just fade over the 1.2 s.
/// Each Miss gets its own, so quick Misses overlap.
class MissMarker extends StatelessWidget {
  const MissMarker({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    const life = HandsMotion.missMarker;
    return _Once(
      duration: life,
      // It already only fades under reduce motion, and must stay to show where.
      behavior: AnimationBehavior.preserve,
      onDone: onDone,
      builder: (context, t) => CustomPaint(
        size: const Size.square(HandsSizes.missMarker),
        painter: _MarkerPainter(t * life.inMilliseconds, reduce: reduce),
      ),
    );
  }
}

class _MarkerPainter extends CustomPainter {
  const _MarkerPainter(this.ms, {required this.reduce});

  /// Milliseconds since the Miss.
  final double ms;
  final bool reduce;

  static const _spread = Cubic(0.2, 0.7, 0.3, 1);
  static final _life = HandsMotion.missMarker.inMilliseconds.toDouble();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    void ring(double scale, double opacity) => canvas.drawCircle(
      c,
      22 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * scale
        ..color = HandsColors.coral.withValues(alpha: opacity),
    );
    void dot(double scale, double opacity) => canvas.drawCircle(
      c,
      6 * scale,
      Paint()..color = HandsColors.coral.withValues(alpha: opacity),
    );

    if (reduce) {
      final opacity = 0.9 * (1 - ms / _life).clamp(0, 1);
      ring(1, opacity);
      dot(1, opacity);
      return;
    }
    // Both rings hold their first frame until they start (CSS fill both).
    for (final delay in const [0, 120]) {
      final k = _spread.transform(((ms - delay) / 900).clamp(0, 1));
      ring(0.3 + 1.3 * k, 0.9 * (1 - k));
    }
    const out = Curves.easeOut;
    // The spec's pop-in and its last 750 ms of fade, with a hold between.
    dot(
      _keys(ms, [
        (0, 0, out),
        (150, 1.25, out),
        (250, 1, out),
        (_life - 750, 1, out),
        (_life, 0.5, out),
      ]),
      _keys(ms, [(_life - 750, 1, out), (_life, 0, out)]),
    );
  }

  @override
  bool shouldRepaint(_MarkerPainter old) =>
      old.ms != ms || old.reduce != reduce;
}

/// The demo's pulse: scale `0.98 + 0.05 × (sin(t·π/2) + 1) / 2`, t in seconds.
/// It holds while [holding] and stays at 1.0 with reduce motion on. Leaving
/// the foreground pauses the run, which takes the balloon off screen. The
/// popping rule hit-tests through the transform, so it tests against the
/// drawn (scaled) shape.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.holding, required this.child});

  final bool holding;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_reduceMotion || widget.holding) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    child: widget.child,
    builder: (context, child) {
      final t = _clock.value * 4;
      final scale = _reduceMotion
          ? 1.0
          : 0.98 + 0.05 * (sin(t * pi / 2) + 1) / 2;
      return Transform.scale(scale: scale, child: child);
    },
  );
}
