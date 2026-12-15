import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'balloon_touch/hub_screen.dart';
import 'cloud/cloud_backend.dart';
import 'cloud/cloud_download.dart';
import 'database.dart';
import 'models.dart';
import 'pairing/pairing_screen.dart';
import 'plan_rules.dart';
import 'profile/profile_screen.dart';
import 'sync/upload_outbox.dart';
import 'theme.dart';
import 'therapist/my_therapist_screen.dart';
import 'todays_plan.dart';
import 'widgets/line_icon.dart';
import 'widgets/dashed_border.dart';

// Red line icons from the Home mockup (docs/design/reference_mockups).
const _balloonIcon =
    '<svg viewBox="0 0 76 84" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><ellipse cx="38" cy="32" rx="24" ry="29"/><path d="M26 20 Q30 11 38 9"/><path d="M34 61 L38 67 L42 61"/><path d="M38 67 Q32 74 40 82"/></svg>';
const _tracingIcon =
    '<svg viewBox="0 0 96 84" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M6 70 C28 10, 46 80, 64 36 S88 16, 90 12" stroke-dasharray="1 9"/><path d="M60 44 L72 30 L80 38 L68 52 Z"/><path d="M60 44 L56 58 L68 52"/></svg>';
const _newIcon =
    '<svg viewBox="0 0 84 84" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><circle cx="42" cy="42" r="34"/><path d="M42 26 V58 M26 42 H58"/></svg>';
const _stethoscopeIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 3v6a4 4 0 0 0 8 0V3"/><path d="M10 13v2a5 5 0 0 0 10 0v-2"/><circle cx="20" cy="11" r="2"/></svg>';
// The flame filled with the fire colour; the stroke takes the icon colour.
const _fireIcon =
    '<svg viewBox="0 0 24 24" fill="#FFD166" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22c4 0 7-2.8 7-7 0-3-1.8-5-3-6.5-.4 1.5-1.3 2.5-2.5 3C14 8 12.5 4.5 10 2 10 6 5 8.5 5 15c0 4.2 3 7 7 7z"/></svg>';
const _flameIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22c4 0 7-2.8 7-7 0-3-1.8-5-3-6.5-.4 1.5-1.3 2.5-2.5 3C14 8 12.5 4.5 10 2 10 6 5 8.5 5 15c0 4.2 3 7 7 7z"/></svg>';

/// What the Home header shows, as last cached: the Patient and their Streak.
typedef _HeaderData = ({
  PatientProfile profile,
  Streak streak,
  PlanProgress progress,
  String? nextPlanDay,
});

/// Home, "Today's plan": the hero with the Plan, and a card per Exercise.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.database,
    required this.backend,
    required this.patientId,
    this.onRefresh,
    this.outbox,
  });

  final HandsDatabase database;
  final CloudBackend backend;
  final String patientId;

  /// Opening Home, returning to the foreground and pull-to-refresh call it
  /// before Home re-reads the local database. Defaults to a [CloudDownload].
  final Future<void> Function()? onRefresh;

  /// The app's, which sends ended runs. The offline note shows while its
  /// last send or the [CloudDownload]'s last refresh failed, and either one
  /// finding the session ended sends the tablet back to Pairing.
  final UploadOutbox? outbox;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  /// What Home last loaded; null while loading or with nothing cached.
  _HeaderData? _last;

  /// Whether the first load has finished, so "nothing cached" isn't loading.
  bool _loaded = false;

  /// Shows the "+1" beside the Streak badge until it finishes.
  bool _plusOne = false;

  HandsDatabase get database => widget.database;
  late final _download = CloudDownload(database, widget.backend);
  String get patientId => widget.patientId;

  /// Both syncs' failures, for the offline note, and their ended sessions.
  late final _syncFailed = [_download.failed, ?widget.outbox?.failed];
  late final _sessionEnded = [
    _download.sessionEnded,
    ?widget.outbox?.sessionEnded,
  ];
  var _leftForPairing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    for (final ended in _sessionEnded) {
      ended.addListener(_onSessionEnded);
    }
    // The cache shows at once, then whatever the download brings.
    unawaited(_reload().then((_) => _refresh()));
  }

  Animation<double>? _covered;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Home shows again once whatever covered it has gone.
    final a = ModalRoute.of(context)?.secondaryAnimation;
    if (a == _covered) return;
    _covered?.removeStatusListener(_onCovered);
    _covered = a?..addStatusListener(_onCovered);
  }

  void _onCovered(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      unawaited(_reload());
      _onSessionEnded();
    }
  }

  /// The OT ended this tablet's session (a PIN reset on the web): back to
  /// Pairing, keeping unsent runs. Waits until Home shows, so a run under
  /// way isn't torn down. shortcut: a dialog (PopupRoute) directly over Home
  /// doesn't drive _onCovered, so Home would stay after it closes; none
  /// opens there today.
  void _onSessionEnded() {
    if (_leftForPairing || !mounted) return;
    if (!_sessionEnded.any((ended) => ended.value)) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _leftForPairing = true;
    unawaited(
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => PairingScreen(
            database: database,
            backend: widget.backend,
            unpairedByOt: true,
          ),
        ),
        (_) => false,
      ),
    );
  }

  @override
  void dispose() {
    for (final ended in _sessionEnded) {
      ended.removeListener(_onSessionEnded);
    }
    _covered?.removeStatusListener(_onCovered);
    WidgetsBinding.instance.removeObserver(this);
    _download.dispose();
    super.dispose();
  }

  /// A tablet left on Home overnight must not show yesterday's Plan, nor
  /// miss what the OT changed meanwhile.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_reload().then((_) => _refresh()));
    }
  }

  Future<void> _reload() async {
    final state = await database.cachedPatientState();
    if (state == null || state.profile.patientId != patientId) {
      if (mounted) {
        setState(() {
          _last = null;
          _loaded = true;
        });
      }
      return;
    }
    final runs = await database.runsForPatient(patientId);
    final now = DateTime.now();
    final data = (
      profile: state.profile,
      streak: streak(state.planHistory, runs, now),
      progress: planProgress(state.planHistory, runs, now),
      nextPlanDay: nextPlanDayName(state.planHistory.lastOrNull?.plan, now),
    );
    // The "+1" plays the first time Home sees today's Plan finished, and
    // only while Home shows: not under the Run summary it just opened.
    final play =
        mounted &&
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        data.streak.advancedToday &&
        await database.claimPlusOne(state.profile.patientId, now);
    if (mounted) {
      setState(() {
        _last = data;
        _loaded = true;
        if (play) _plusOne = true;
      });
    }
  }

  Future<void> _startItem(PlanItem item) async {
    await startBalloonTouchRun(
      context,
      database,
      patientId,
      balloonCount: item.trials,
      difficultyLevel: item.difficultyLevel,
    );
    if (mounted) await _reload();
  }

  Future<void> _refresh() async {
    await (widget.onRefresh ?? _download.refresh)();
    if (mounted) await _reload();
  }

  /// Opens [page], and refreshes the header when the Patient comes back: a
  /// finished run may have advanced the Streak.
  Future<void> _open(BuildContext context, Widget Function() page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page()));
    if (!mounted) return;
    unawaited(_reload());
  }

  Future<void> _clearAll(BuildContext context) async {
    await database.clearAll();
    if (!context.mounted) return;
    unawaited(_reload());
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('All data cleared')));
  }

  /// [card], as a skeleton while Home loads; still tappable.
  Widget _skeleton(Widget card) =>
      Skeletonizer(enabled: !_loaded, ignorePointers: false, child: card);

  @override
  Widget build(BuildContext context) {
    final progress = _last?.progress;
    final next = progress?.next;
    final planned = next != null && canStart(next);
    final finished = progress != null && allDone(progress);
    final cards = [
      _ExerciseCard(
        icon: _balloonIcon,
        eyebrow: planned
            ? 'NEXT UP · RUN ${progress!.done.length + 1} OF ${progress.total}'
            : finished
            ? 'PRACTISE ANY TIME'
            : 'READY WHEN YOU ARE',
        title: 'Balloon Touch',
        body: planned
            ? 'Level ${next.difficultyLevel} · ${next.trials} '
                  '${next.trials == 1 ? 'balloon' : 'balloons'}'
            : finished
            ? "Extra practice is always welcome. It won't change your plan."
            : 'Pop each balloon with one finger.',
        highlight: planned,
        cta: 'Start',
        onTap: () => _open(
          context,
          () => BalloonTouchHub(database: database, patientId: patientId),
        ),
      ),
      const _ExerciseCard(
        icon: _tracingIcon,
        eyebrow: 'COMING SOON',
        title: 'Tracing',
        body: 'Follow the path with your finger or stylus.',
      ),
      const _ExerciseCard(
        icon: _newIcon,
        eyebrow: 'COMING IN SPRING',
        title: 'New exercise',
        body: "A third exercise will appear here when it's ready.",
      ),
    ];
    final still = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final heroH = (box.maxHeight / 2).clamp(
            HandsSizes.heroMinH,
            HandsSizes.heroMaxH,
          );
          final stack = Stack(
            // Every child is positioned, so the Stack fills the screen and
            // the cards below the hero still take taps.
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: _Hero(
                  height: heroH,
                  header: _last,
                  loaded: _loaded,
                  plusOne: _plusOne,
                  onPlusOneDone: () => setState(() => _plusOne = false),
                  onStart: _startItem,
                  onProfile: () => _open(
                    context,
                    () => ProfileScreen(
                      database: database,
                      backend: widget.backend,
                      onPhotoChanged: _refresh,
                    ),
                  ),
                  onTherapist: () => _open(
                    context,
                    () => MyTherapistScreen(database: database),
                  ),
                  // Compiled out of release builds, so a Patient can't wipe
                  // their history.
                  onClearAll: kDebugMode ? () => _clearAll(context) : null,
                ),
              ),
              Positioned(
                left: HandsSizes.heroPadH,
                right: HandsSizes.heroPadH,
                top: heroH - HandsSizes.cardOverlap,
                bottom: HandsSizes.gap,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: HandsSizes.exerciseCardMaxH,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: HandsSizes.gap,
                      children: [
                        for (final (i, card) in cards.indexed)
                          // The skeleton sits inside the entrance, so loading
                          // doesn't replay it.
                          Expanded(
                            child: still
                                ? _skeleton(card)
                                : _skeleton(card)
                                      .animate(delay: HandsMotion.stagger * i)
                                      .fadeIn(duration: HandsMotion.entrance)
                                      .slideY(
                                        begin: HandsSizes.entranceSlide,
                                        end: 0,
                                        duration: HandsMotion.entrance,
                                        curve: Curves.easeOut,
                                      ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: HandsSizes.heroPadH,
                right: HandsSizes.heroPadH,
                bottom: HandsSizes.gapXS,
                child: ListenableBuilder(
                  listenable: Listenable.merge(_syncFailed),
                  builder: (_, _) => Center(
                    child: _syncFailed.any((failed) => failed.value)
                        ? const OfflineNote()
                        : const SizedBox(),
                  ),
                ),
              ),
            ],
          );
          return RefreshIndicator(
            onRefresh: _refresh,
            backgroundColor: HandsColors.white,
            color: HandsColors.tealDeep,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                width: box.maxWidth,
                height: box.maxHeight,
                child: stack,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.height,
    required this.header,
    required this.loaded,
    required this.plusOne,
    required this.onPlusOneDone,
    required this.onStart,
    required this.onProfile,
    required this.onTherapist,
    required this.onClearAll,
  });

  final double height;
  final _HeaderData? header;

  /// False while Home first loads; with [header] null after, nothing is cached.
  final bool loaded;
  final bool plusOne;
  final VoidCallback onPlusOneDone;
  final void Function(PlanItem item) onStart;
  final VoidCallback onProfile, onTherapist;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEEE · d MMMM').format(DateTime.now());
    final progress =
        header?.progress ??
        (loaded ? const PlanProgress(PlanDay.noPlan, [], []) : null);
    final done = progress != null && allDone(progress);
    final subline = planSubline(
      progress,
      header?.profile.fullName.trim().split(RegExp(r'\s+')).first ?? '',
    );
    return Container(
      height: height,
      decoration: const BoxDecoration(gradient: HandsGradients.brand),
      padding: const EdgeInsets.fromLTRB(
        HandsSizes.heroPadH,
        HandsSizes.heroPadTop,
        HandsSizes.heroPadH,
        0,
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onLongPress: onClearAll,
                  child: Image.asset(
                    'assets/logos/carle-health-white.png',
                    height: HandsSizes.logoH,
                    semanticLabel: 'Carle Health',
                  ),
                ),
                const SizedBox(width: HandsSizes.gap),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    // Only the text gives way (ellipsis), so the targets keep their
                    // size.
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: HandsSizes.headerItemGap,
                      children: [
                        if (header case final h? when h.streak.days > 0)
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: HandsSizes.gapXS,
                              children: [
                                Flexible(child: _StreakBadge(h.streak)),
                                if (plusOne) PlusOneChip(onDone: onPlusOneDone),
                              ],
                            ),
                          ),
                        if (header case final h?)
                          Flexible(
                            child: _PatientChip(h.profile, onTap: onProfile),
                          )
                        else if (!loaded)
                          const Flexible(child: _PatientChipSkeleton()),
                        Flexible(child: _TherapistButton(onTherapist)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: HandsSizes.heroGap),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: HandsSizes.gapS,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: HandsSizes.pillPadH,
                            vertical: HandsSizes.pillPadV,
                          ),
                          decoration: BoxDecoration(
                            color: HandsColors.pinkPill,
                            borderRadius: BorderRadius.circular(
                              HandsSizes.radiusPill,
                            ),
                          ),
                          child: Text(
                            date.toUpperCase(),
                            style: HandsText.pill,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            done ? 'All done for today' : "Today's plan",
                            style: done
                                ? HandsText.heroTitle.copyWith(fontSize: 48)
                                : HandsText.heroTitle,
                          ),
                        ),
                        if (subline != null)
                          Text(subline, style: HandsText.bodyOnTeal),
                      ],
                    ),
                  ),
                  const SizedBox(width: HandsSizes.gap),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: HandsSizes.planMaxW,
                      ),
                      child: PlanPanel(
                        progress: progress,
                        nextPlanDay: header?.nextPlanDay,
                        onStart: onStart,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge(this.streak);

  final Streak streak;

  @override
  Widget build(BuildContext context) {
    final fire = streak.advancedToday;
    final n = streak.days;
    return Semantics(
      label:
          'Streak: $n ${n == 1 ? 'day' : 'days'}'
          '${fire ? ', up one today' : ''}',
      excludeSemantics: true,
      child: Container(
        height: HandsSizes.headerH,
        padding: const EdgeInsets.symmetric(horizontal: HandsSizes.pillPadH),
        decoration: BoxDecoration(
          color: fire ? null : HandsColors.onTealFill,
          gradient: fire ? HandsGradients.fire : null,
          border: fire ? null : Border.all(color: HandsColors.onTealLine),
          borderRadius: BorderRadius.circular(HandsSizes.radiusPill),
          boxShadow: fire
              ? const [
                  BoxShadow(
                    color: Color(0x73E8590C),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: HandsSizes.gapXS,
          children: [
            lineIcon(
              fire ? _fireIcon : _flameIcon,
              fire ? HandsColors.white : HandsColors.redOnTeal,
              HandsSizes.chipIcon,
            ),
            Flexible(
              child: Text(
                '$n-day streak',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: fire
                    ? HandsText.chipName.copyWith(fontWeight: FontWeight.w900)
                    : HandsText.chip,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PatientChip extends StatelessWidget {
  const _PatientChip(this.profile, {required this.onTap});

  final PatientProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final names = profile.fullName.trim().split(RegExp(r'\s+'));
    final first = names.first;
    // A blank name has neither a first name nor initials.
    final initials = first.isEmpty
        ? ''
        : (first[0] + (names.length > 1 ? names.last[0] : '')).toUpperCase();
    const photo = HandsSizes.chipPhoto;
    final fallback = Container(
      width: photo,
      height: photo,
      alignment: Alignment.center,
      color: HandsColors.panel,
      child: Text(initials, style: HandsText.buttonSmall),
    );
    return Semantics(
      label: first.isEmpty ? 'My profile' : 'My profile, $first',
      button: true,
      excludeSemantics: true,
      child: Material(
        color: HandsColors.onTealFill,
        shape: const StadiumBorder(
          side: BorderSide(color: HandsColors.onTealLine),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            height: HandsSizes.headerH,
            padding: const EdgeInsets.only(
              left: HandsSizes.gapXS,
              right: HandsSizes.pillPadH,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: HandsSizes.gapXS,
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: HandsColors.white, width: 2),
                  ),
                  child: ClipOval(
                    child: profile.photo == null
                        ? fallback
                        : Image.memory(
                            profile.photo!,
                            width: photo,
                            height: photo,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => fallback,
                          ),
                  ),
                ),
                Flexible(
                  child: Text(
                    first,
                    style: HandsText.chipName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The chip's placeholder while Home loads.
class _PatientChipSkeleton extends StatelessWidget {
  const _PatientChipSkeleton();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: Skeletonizer(
        containersColor: HandsColors.skeleton,
        child: _PatientChip(
          PatientProfile(
            patientId: '',
            fullName: 'Loading name',
            birthday: DateTime(2000),
            startDate: DateTime(2000),
          ),
          onTap: () {},
        ),
      ),
    ),
  );
}

class _TherapistButton extends StatelessWidget {
  const _TherapistButton(this.onPressed);

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: HandsColors.panel,
      foregroundColor: HandsColors.tealDeep,
      minimumSize: const Size(0, HandsSizes.headerH),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      ),
    ),
    icon: lineIcon(_stethoscopeIcon, HandsColors.tealDeep, HandsSizes.chipIcon),
    label: Text(
      'My therapist',
      style: HandsText.buttonSmall,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  );
}

/// An Exercise's card. Without [onTap] it is a dashed placeholder.
class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.body,
    this.cta,
    this.onTap,
    this.highlight = false,
  });

  final String icon, eyebrow, title, body;
  final String? cta;

  /// The Plan's next run: a panel fill and a stronger border.
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final placeholder = onTap == null;
    final radius = BorderRadius.circular(HandsSizes.radiusCard);
    final content = Padding(
      padding: const EdgeInsets.all(HandsSizes.cardPad),
      child: Column(
        children: [
          // Scales down rather than overflowing on a short card.
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: box.maxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      lineIcon(icon, HandsColors.red, HandsSizes.iconSize),
                      const SizedBox(height: HandsSizes.gap),
                      Text(eyebrow, style: HandsText.eyebrow),
                      const SizedBox(height: HandsSizes.gapXS),
                      Text(title, style: HandsText.cardTitle),
                      const SizedBox(height: HandsSizes.gapXS),
                      Text(body, style: HandsText.body),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (cta case final cta?)
            Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: HandsSizes.gapXS,
                  children: [
                    Text(cta, style: HandsText.link),
                    lineIcon(
                      arrowIcon,
                      HandsColors.tealDeep,
                      HandsSizes.ctaIcon,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: highlight ? HandsColors.panel : HandsColors.white,
        borderRadius: radius,
        border: placeholder
            ? null
            : Border.all(
                color: highlight
                    ? HandsColors.borderStrong
                    : HandsColors.border,
                width: HandsSizes.borderW,
              ),
        boxShadow: const [
          BoxShadow(
            color: HandsColors.shadow,
            blurRadius: HandsSizes.shadowBlur,
            offset: Offset(0, HandsSizes.shadowDy),
          ),
        ],
      ),
      child: placeholder
          ? CustomPaint(
              foregroundPainter: DashedBorder(),
              child: Semantics(hint: 'Not available yet', child: content),
            )
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Semantics(button: true, child: content),
              ),
            ),
    );
  }
}
