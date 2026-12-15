import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

import '../database.dart';
import '../models.dart';
import '../plan_rules.dart';
import '../theme.dart';
import '../widgets/gradient_header.dart';
import '../widgets/line_icon.dart';
import '../widgets/loading_section.dart';
import 'exercise_demo.dart';
import 'exercise_screen.dart';
import 'my_progress_tab.dart';
import 'pop_sound.dart';
import 'session.dart';

const _minBalloons = 1, _maxBalloons = 30;

// shortcut: copied from home_screen.dart's red balloon icon; share it once
// both screens can touch line_icon.dart without conflicts.
const _balloonIcon =
    '<svg viewBox="0 0 76 84" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><ellipse cx="38" cy="32" rx="24" ry="29"/><path d="M26 20 Q30 11 38 9"/><path d="M34 61 L38 67 L42 61"/><path d="M38 67 Q32 74 40 82"/></svg>';

/// Starts a Balloon Touch Exercise Run at fixed settings, for the Practice tab
/// and Home's Plan; completes when the Patient comes back.
Future<void> startBalloonTouchRun(
  BuildContext context,
  HandsDatabase database,
  String patientId, {
  required int balloonCount,
  required int difficultyLevel,
}) {
  // Created once here, not in the route builder, which can run again.
  // The app's messenger outlives the hub, so Go again runs can use it.
  final messenger = ScaffoldMessenger.of(context);
  final session = Session(
    patientId: patientId,
    balloonCount: balloonCount,
    difficultyLevel: difficultyLevel,
    onChange: (s) => database.saveSession(s).catchError((Object _) {
      // A failed save mid-run is retried by the next one, and a SnackBar
      // there would cover the stage, so only the run's last save tells.
      if (s.status case SessionStatus.running || SessionStatus.paused) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              "Couldn't save this run. Please tell your therapist.",
            ),
          ),
        );
    }),
  );
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ExerciseScreen(session: session, database: database),
    ),
  );
}

/// The Balloon Touch hub. It opens on Practice (Watch how, run setup and
/// Start); My progress shows how the Patient's runs went.
class BalloonTouchHub extends StatefulWidget {
  const BalloonTouchHub({
    super.key,
    required this.database,
    required this.patientId,
    this.initialTab = 0,
  });

  final HandsDatabase database;
  final String patientId;

  /// 0 for Practice, 1 for My progress.
  final int initialTab;

  @override
  State<BalloonTouchHub> createState() => _BalloonTouchHubState();
}

class _BalloonTouchHubState extends State<BalloonTouchHub>
    with SingleTickerProviderStateMixin {
  /// Null until the remembered Difficulty Level loads; Start waits for it so
  /// a run never starts at a level the Patient can't see.
  int? _level;
  int _balloons = _minBalloons;
  bool? _soundEnabled;
  bool _savingSound = false;
  late int _tab = widget.initialTab;

  /// Today's undone Plan items for this Exercise; empty while loading, on a
  /// Rest day, with no Plan, or if the cache can't be read.
  List<PlanItem> _undone = const [];

  /// Today's Balloon Touch items, done and undone, so RUN n OF m counts only
  /// this Exercise.
  int _planTotal = 0;

  @override
  void initState() {
    super.initState();
    _loadPlan();
    _loadSound();
  }

  Future<void> _loadSound() async {
    bool enabled;
    try {
      enabled = await readSoundPreference(widget.patientId);
    } catch (_) {
      enabled = true;
    }
    if (mounted) setState(() => _soundEnabled = enabled);
  }

  Future<void> _toggleSound() async {
    final enabled = !(_soundEnabled ?? true);
    setState(() => _savingSound = true);
    try {
      await writeSoundPreference(widget.patientId, enabled);
      if (mounted) setState(() => _soundEnabled = enabled);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't save the sound setting.")),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSound = false);
    }
  }

  static bool _isBalloonTouch(PlanItem i) => i.exercise == 'Balloon Touch';

  Future<void> _loadPlan() async {
    try {
      final db = widget.database;
      final state = await db.cachedPatientState();
      final runs = await db.select(db.exerciseRuns).get();
      final p = planProgress(state?.planHistory ?? [], runs, DateTime.now());
      if (!mounted) return;
      setState(() {
        _undone = [
          for (final i in p.notDone)
            if (_isBalloonTouch(i)) i,
        ];
        _planTotal = _undone.length + p.done.where(_isBalloonTouch).length;
      });
    } on Object {
      // shortcut: a failed read shows the old layout, without a retry.
    }
  }

  /// Fades the tab shown in; it starts shown.
  late final _tabFade = AnimationController(
    vsync: this,
    duration: HandsMotion.tabFade,
    value: 1,
  );

  @override
  void dispose() {
    _tabFade.dispose();
    super.dispose();
  }

  void _showTab(int tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    MediaQuery.disableAnimationsOf(context)
        ? _tabFade.value = 1
        : _tabFade.forward(from: 0);
  }

  Future<int> _loadLevel() async =>
      await widget.database.lastDifficultyLevel() ?? minDifficultyLevel;

  Future<void> _start([PlanItem? item]) async {
    await startBalloonTouchRun(
      context,
      widget.database,
      widget.patientId,
      balloonCount: item?.trials ?? _balloons,
      difficultyLevel: item?.difficultyLevel ?? _level!,
    );
    if (mounted) await _loadSound();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        GradientHeader(
          eyebrow: 'EXERCISE',
          title: 'Balloon Touch',
          tabs: const ['Practice', 'My progress'],
          selectedTab: _tab,
          onTab: _showTab,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_tab == 0)
                TextButton.icon(
                  onPressed: _soundEnabled == null || _savingSound
                      ? null
                      : _toggleSound,
                  style: TextButton.styleFrom(
                    foregroundColor: HandsColors.white,
                  ),
                  icon: Icon(
                    _soundEnabled == false
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                  ),
                  label: Text(
                    _soundEnabled == false ? 'Sound off' : 'Sound on',
                  ),
                ),
              Image.asset(
                'assets/logos/carle-health-white.png',
                height: HandsSizes.headerLogoH,
                semanticLabel: 'Carle Health',
              ),
            ],
          ),
        ),
        Expanded(
          // Practice stays mounted, so its level never reloads behind an
          // enabled Start; My progress is built afresh to load the latest runs.
          // shortcut: only the incoming tab fades through; the outgoing one
          // goes at once. Switch to PageTransitionSwitcher if Practice ever
          // keeps no state.
          child: FadeThroughTransition(
            animation: _tabFade,
            secondaryAnimation: kAlwaysDismissedAnimation,
            fillColor: HandsColors.white,
            child: IndexedStack(
              index: _tab,
              sizing: StackFit.expand,
              children: [
                _practice(),
                if (_tab == 1)
                  MyProgressTab(
                    database: widget.database,
                    onPractice: () => _showTab(0),
                  )
                else
                  const SizedBox(),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _practice() => SafeArea(
    top: false,
    child: LayoutBuilder(
      builder: (context, box) {
        const pad = EdgeInsets.fromLTRB(
          HandsSizes.pagePadH,
          HandsSizes.hubPadTop,
          HandsSizes.pagePadH,
          HandsSizes.hubPadBottom,
        );
        final planH = _planSectionH();
        // Scrolls when the Plan shortcuts leave the lower row too short.
        final lowerH = (box.maxHeight - pad.vertical - planH).clamp(
          _undone.isEmpty ? 0.0 : HandsSizes.hubLowerMinH,
          double.infinity,
        );
        return SingleChildScrollView(
          padding: pad,
          child: Column(
            spacing: HandsSizes.gap,
            children: [
              if (_undone.isNotEmpty)
                SizedBox(
                  key: const ValueKey('plan'),
                  height: planH - HandsSizes.gap,
                  child: _planShortcuts(),
                ),
              SizedBox(
                // Keyed, so the Exercise Demo keeps running when the Plan
                // loads.
                key: const ValueKey('lower'),
                height: lowerH,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: HandsSizes.gap,
                  children: [
                    Expanded(child: _WatchHowCard(planned: _undone.isNotEmpty)),
                    Expanded(child: _setupCard()),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  /// The Plan shortcuts and the gap below them; 0 with none.
  double _planSectionH() {
    if (_undone.isEmpty) return 0;
    return HandsSizes.planHeadH + HandsSizes.planCardH + HandsSizes.gap;
  }

  Widget _planShortcuts() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: HandsSizes.gapS,
    children: [
      SizedBox(
        height: HandsSizes.planHeadH - HandsSizes.gapS,
        child: Row(
          children: [
            Expanded(
              child: _oneLine(
                Text("FROM TODAY'S PLAN", style: HandsText.eyebrow),
              ),
            ),
            Text(
              '${_undone.length} left today · set by your therapist',
              style: HandsText.caption,
            ),
          ],
        ),
      ),
      // Next plus one Later; "left today" counts the rest.
      SizedBox(
        height: HandsSizes.planCardH,
        child: Row(
          spacing: HandsSizes.gap,
          children: [
            for (var i = 0; i < 2; i++)
              Expanded(
                child: i < _undone.length
                    ? _PlanCard(
                        item: _undone[i],
                        run: _planTotal - _undone.length + i + 1,
                        of: _planTotal,
                        first: i == 0,
                        onStart: _soundEnabled == null || _savingSound
                            ? null
                            : () => _start(_undone[i]),
                      )
                    : const SizedBox(),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _setupCard() => Container(
    padding: const EdgeInsets.all(HandsSizes.panelPad),
    decoration: BoxDecoration(
      color: HandsColors.white,
      border: Border.all(color: HandsColors.border, width: HandsSizes.borderW),
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _oneLine(
          Text(
            _undone.isEmpty ? 'STEP 2 · SET UP YOUR RUN' : 'OR PRACTISE FREELY',
            style: HandsText.eyebrow,
          ),
        ),
        const SizedBox(height: HandsSizes.panelGap),
        _oneLine(Text('Difficulty Level', style: HandsText.sectionTitle)),
        const SizedBox(height: HandsSizes.controlGap),
        LoadingSection<int>(
          load: _loadLevel,
          placeholder: minDifficultyLevel,
          onLoaded: (level) => setState(() => _level = level),
          builder: (_, _) => _LevelPicker(
            height: _undone.isEmpty
                ? HandsSizes.levelButtonH
                : HandsSizes.planLevelButtonH,
            selected: _level ?? minDifficultyLevel,
            onChanged: (level) => setState(() => _level = level),
          ),
        ),
        const SizedBox(height: HandsSizes.panelGap),
        Row(
          spacing: HandsSizes.controlGap,
          children: [
            Expanded(
              child: _oneLine(Text('Balloons', style: HandsText.sectionTitle)),
            ),
            _Stepper(
              value: _balloons,
              onStep: (step) => setState(
                () => _balloons = (_balloons + step).clamp(
                  _minBalloons,
                  _maxBalloons,
                ),
              ),
            ),
          ],
        ),
        const Spacer(),
        _StartButton(
          onPressed: _level == null || _soundEnabled == null || _savingSound
              ? null
              : _start,
          outline: _undone.isNotEmpty,
          outlineColour: HandsColors.tealDeep,
          height: _undone.isEmpty
              ? HandsSizes.buttonPrimaryH
              : HandsSizes.planFreeStartH,
        ),
      ],
    ),
  );
}

/// Step 1: the Exercise Demo, always looping.
class _WatchHowCard extends StatelessWidget {
  const _WatchHowCard({required this.planned});

  /// Plan shortcuts show above, so the steps are not numbered.
  final bool planned;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(HandsSizes.panelPad),
    decoration: BoxDecoration(
      color: HandsColors.panel,
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HandsSizes.gapS,
      children: [
        _oneLine(
          Text(
            planned ? 'WATCH HOW' : 'STEP 1 · WATCH HOW',
            style: HandsText.eyebrow,
          ),
        ),
        // Loops while the card shows; tickers stop when a route covers it.
        const Expanded(child: ExerciseDemo()),
      ],
    ),
  );
}

/// Scales a one-line label down rather than wrapping it on narrow tablets.
Widget _oneLine(Widget text) => FittedBox(
  fit: BoxFit.scaleDown,
  alignment: Alignment.centerLeft,
  child: text,
);

class _LevelPicker extends StatelessWidget {
  const _LevelPicker({
    required this.height,
    required this.selected,
    required this.onChanged,
  });

  final double height;

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    spacing: HandsSizes.controlGap,
    children: [
      for (var n = minDifficultyLevel; n <= maxDifficultyLevel; n++)
        Expanded(child: _levelButton(n)),
    ],
  );

  Widget _levelButton(int n) {
    final on = n == selected;
    final colour = on ? HandsColors.white : HandsColors.tealLink;
    final radius = BorderRadius.circular(HandsSizes.radiusCard);
    return Semantics(
      button: true,
      selected: on,
      label: 'Difficulty Level $n',
      onTap: () => onChanged(n),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: on ? HandsGradients.brandButton : null,
          color: on ? null : HandsColors.white,
          border: Border.all(
            color: on ? HandsColors.tealDeep : HandsColors.borderControl,
            width: HandsSizes.controlBorderW,
          ),
          borderRadius: radius,
          boxShadow: on
              ? const [
                  BoxShadow(
                    color: HandsColors.shadowStrong,
                    blurRadius: HandsSizes.selectedShadowBlur,
                    offset: Offset(0, HandsSizes.selectedShadowDy),
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => onChanged(n),
            borderRadius: radius,
            child: SizedBox(
              height: height,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: HandsSizes.gapXS / 2,
                children: [
                  ZoneDiagram(level: n, color: colour),
                  Text(
                    '$n',
                    style: HandsText.levelNumber.copyWith(color: colour),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The nested Zone ellipses, with the Zones beyond [level] drawn faint.
class ZoneDiagram extends StatelessWidget {
  const ZoneDiagram({super.key, required this.level, required this.color});

  final int level;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(HandsSizes.zoneDiagramW, HandsSizes.zoneDiagramH),
    painter: _ZonePainter(level, color),
  );
}

class _ZonePainter extends CustomPainter {
  _ZonePainter(this.level, this.color);

  final int level;
  final Color color;

  // Radii from the mockup's 56 × 40 viewBox: outer ring is Zone 4.
  static const _rings = [(26.0, 18.0, 4), (18.0, 12.5, 3), (10.0, 7.0, 2)];

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    for (final (rx, ry, zone) in _rings) {
      canvas.drawOval(
        Rect.fromCenter(center: centre, width: rx * 2, height: ry * 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = color.withValues(alpha: zone <= level ? 1 : 0.25),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: centre, width: 8, height: 6),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_ZonePainter old) =>
      old.level != level || old.color != color;
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.onStep});

  final int value;

  /// Steps rather than values, so taps in one frame all count.
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: HandsSizes.controlGap,
    children: [
      _button(Icons.remove, 'Fewer balloons', value > _minBalloons, -1),
      SizedBox(
        width: HandsSizes.stepperValueW,
        child: Semantics(
          label: '$value balloons',
          liveRegion: true,
          excludeSemantics: true,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: HandsText.stepperValue,
          ),
        ),
      ),
      _button(Icons.add, 'More balloons', value < _maxBalloons, 1),
    ],
  );

  Widget _button(IconData icon, String label, bool enabled, int step) =>
      IconButton(
        onPressed: enabled ? () => onStep(step) : null,
        tooltip: label,
        iconSize: HandsSizes.stepperIcon,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(HandsSizes.stepperButton),
          backgroundColor: HandsColors.white,
          disabledBackgroundColor: HandsColors.white,
          foregroundColor: HandsColors.tealLink,
          disabledForegroundColor: HandsColors.tealLink.withValues(alpha: 0.3),
          side: const BorderSide(
            color: HandsColors.borderStrong,
            width: HandsSizes.controlBorderW,
          ),
        ),
        icon: Icon(icon),
      );
}

/// Start. Gradient by default; [outline] is the quieter one beside Plan
/// shortcuts.
class _StartButton extends StatelessWidget {
  const _StartButton({
    required this.onPressed,
    this.outline = false,
    this.outlineColour = HandsColors.borderStrong,
    this.height = HandsSizes.buttonPrimaryH,
  });

  final VoidCallback? onPressed;
  final bool outline;
  final Color outlineColour;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(HandsSizes.radiusCard);
    final colour = outline ? HandsColors.tealLink : HandsColors.white;
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: outline ? null : HandsGradients.brandButton,
          color: outline ? HandsColors.white : null,
          border: outline
              ? Border.all(
                  color: outlineColour,
                  width: HandsSizes.controlBorderW,
                )
              : null,
          borderRadius: radius,
          boxShadow: outline
              ? null
              : const [
                  BoxShadow(
                    color: HandsColors.shadowStrong,
                    blurRadius: HandsSizes.shadowBlur,
                    offset: Offset(0, HandsSizes.shadowDy),
                  ),
                ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: SizedBox(
              height: height,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: HandsSizes.gapS,
                  children: [
                    Text(
                      'Start',
                      style: HandsText.button.copyWith(color: colour),
                    ),
                    lineIcon(arrowIcon, colour, HandsSizes.startIcon),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One undone Plan item, with its own Start.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.item,
    required this.run,
    required this.of,
    required this.first,
    required this.onStart,
  });

  final PlanItem item;
  final int run, of;

  /// The next item: highlighted, with the gradient Start.
  final bool first;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: HandsSizes.panelPad),
    decoration: BoxDecoration(
      color: first ? HandsColors.panel : HandsColors.white,
      border: Border.all(
        color: first ? HandsColors.borderStrong : HandsColors.border,
        width: HandsSizes.borderW,
      ),
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
    ),
    child: Row(
      spacing: HandsSizes.gapS,
      children: [
        lineIcon(_balloonIcon, HandsColors.red, HandsSizes.planIcon),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _oneLine(
                Text(
                  '${first ? 'NEXT' : 'LATER'} · RUN $run OF $of',
                  style: HandsText.eyebrow,
                ),
              ),
              _oneLine(
                Text(
                  'Level ${item.difficultyLevel} · ${item.trials} balloons',
                  style: HandsText.sectionTitle,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: HandsSizes.planStartW,
          child: _StartButton(
            onPressed: onStart,
            outline: !first,
            height: HandsSizes.planStartH,
          ),
        ),
      ],
    ),
  );
}
