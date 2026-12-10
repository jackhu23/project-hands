import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'models.dart';
import 'plan_rules.dart';
import 'theme.dart';
import 'widgets/line_icon.dart';

const _tickIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l5 5L19 7"/></svg>';
const _leafIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M11 20A7 7 0 0 1 9.8 6.1C15.5 5 17 4.5 19 2c1 2 2 4.2 2 8 0 5.5-4.8 10-10 10z"/><path d="M2 21c0-3 1.9-5.5 6-7"/></svg>';
const _cloudOffIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22.6 16.9A5 5 0 0 0 18 10h-1.3A8 8 0 0 0 9 4.1M5.8 5.8A8 8 0 0 0 7 20h11M2 2l20 20"/></svg>';

const _doneColour = Color(0xFFB9D9E2);

/// The one Exercise a Patient can play so far.
const balloonTouch = 'Balloon Touch';

/// Whether a Plan item can be started from Home.
bool canStart(PlanItem i) => i.exercise == balloonTouch;

const _chevronIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"/></svg>';

/// Whether the Patient has finished every Plan item today.
bool allDone(PlanProgress p) =>
    p.day == PlanDay.planDay && p.notDone.isEmpty && p.done.isNotEmpty;

/// The weekday name of the next Plan day after [today], or null if none.
String? nextPlanDayName(Plan? plan, DateTime today) {
  if (plan == null) return null;
  for (var n = 1; n <= 7; n++) {
    final d = DateTime(today.year, today.month, today.day + n);
    if (plan.weekdays.contains(d.weekday)) return DateFormat('EEEE').format(d);
  }
  return null;
}

/// The line under the "Today's plan" title, if any.
String? planSubline(PlanProgress? p, String firstName) {
  if (p == null) return null;
  if (allDone(p)) {
    return '${p.total} of ${p.total} done. Great work'
        '${firstName.isEmpty ? '' : ', $firstName'}!';
  }
  return switch (p.day) {
    PlanDay.planDay =>
      'Set by your therapist. ${p.done.length} of ${p.total} done',
    PlanDay.noPlan => 'Pull down to check for a new plan.',
    PlanDay.restDay => null,
  };
}

/// The Plan panel on Home: each Plan item as done, next or upcoming, or the
/// Rest day or no-Plan copy. A null [progress] is still loading.
class PlanPanel extends StatelessWidget {
  const PlanPanel({
    super.key,
    required this.progress,
    required this.nextPlanDay,
    required this.onStart,
  });

  final PlanProgress? progress;
  final String? nextPlanDay;

  /// Starts exactly that Plan item as a run.
  final void Function(PlanItem item) onStart;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final rows = <Widget>[
      if (p == null)
        for (var i = 0; i < 3; i++) _row(text: 'Balloon Touch · Level 1 · 10')
      else if (p.day == PlanDay.planDay) ...[
        for (final item in p.done) _row(text: _slotText(item), done: true),
        for (final (i, item) in p.notDone.indexed)
          _row(
            text: _slotText(item),
            next: i == 0,
            onTap: canStart(item) ? () => onStart(item) : null,
          ),
      ] else
        _note(p),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(HandsSizes.gapXS),
      decoration: BoxDecoration(
        color: HandsColors.onTealFill,
        border: Border.all(color: HandsColors.onTealLine),
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      ),
      // Scrolls rather than overflows when the Plan has many slots.
      child: SingleChildScrollView(
        child: Skeletonizer(
          enabled: p == null,
          child: Column(spacing: HandsSizes.gapXS, children: rows),
        ),
      ),
    );
  }

  static String _slotText(PlanItem i) =>
      '${i.exercise} · Level ${i.difficultyLevel} · ${i.trials} '
      '${i.trials == 1 ? 'balloon' : 'balloons'}';

  Widget _note(PlanProgress p) => Container(
    constraints: const BoxConstraints(minHeight: HandsSizes.planRowH),
    padding: const EdgeInsets.symmetric(
      horizontal: HandsSizes.pillPadH,
      vertical: HandsSizes.gapXS,
    ),
    alignment: Alignment.centerLeft,
    child: p.day == PlanDay.restDay
        ? Row(
            spacing: HandsSizes.gapS,
            children: [
              lineIcon(_leafIcon, HandsColors.white, 40),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rest day: no plan today.',
                      style: HandsText.bodyOnTeal.copyWith(
                        color: HandsColors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'You can still practise if you like.',
                      style: HandsText.bodyOnTeal,
                    ),
                    Text(
                      'Your streak is safe on rest days.'
                      '${nextPlanDay == null ? '' : ' Next plan day: $nextPlanDay'}',
                      style: HandsText.bodyOnTeal,
                    ),
                  ],
                ),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Your therapist hasn't set a plan yet",
                style: HandsText.bodyOnTeal,
              ),
              Text(
                'You can still practise any exercise below.',
                style: HandsText.bodyOnTeal,
              ),
            ],
          ),
  );

  Widget _row({
    required String text,
    bool done = false,
    bool next = false,
    VoidCallback? onTap,
  }) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      side: done
          ? BorderSide.none
          : BorderSide(
              color: next
                  ? HandsColors.red
                  : HandsColors.white.withValues(alpha: 0.7),
              width: next ? 3 : 1.5,
            ),
    );
    final style = HandsText.chip.copyWith(
      color: next ? HandsColors.ink : HandsColors.white,
      fontWeight: next ? FontWeight.w800 : FontWeight.w700,
    );
    return Semantics(
      button: onTap != null,
      excludeSemantics: true,
      label: '$text, ${done ? 'done' : (next ? 'next' : 'upcoming')}',
      child: Material(
        color: next ? HandsColors.white : Colors.transparent,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Container(
            constraints: const BoxConstraints(minHeight: HandsSizes.planRowH),
            padding: const EdgeInsets.symmetric(horizontal: HandsSizes.gapS),
            child: Row(
              spacing: HandsSizes.gapXS,
              children: [
                if (done)
                  Container(
                    width: 30,
                    height: 30,
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: HandsColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: lineIcon(_tickIcon, HandsColors.tealDeep, 18),
                  ),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: done
                        ? style.copyWith(
                            color: _doneColour,
                            decoration: TextDecoration.lineThrough,
                          )
                        : style,
                  ),
                ),
                if (done)
                  Text('Done', style: style.copyWith(color: _doneColour))
                else ...[
                  if (next && onTap != null)
                    Text(
                      'NEXT',
                      style: HandsText.eyebrow.copyWith(fontSize: 14),
                    ),
                  if (onTap != null)
                    lineIcon(
                      next ? arrowIcon : _chevronIcon,
                      next ? HandsColors.red : HandsColors.white,
                      HandsSizes.ctaIcon,
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Offline: your runs are saved and will upload later", as a calm pill.
class OfflineNote extends StatelessWidget {
  const OfflineNote({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: HandsSizes.pillPadH,
      vertical: HandsSizes.pillPadV,
    ),
    decoration: BoxDecoration(
      color: HandsColors.panel,
      borderRadius: BorderRadius.circular(HandsSizes.radiusPill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: HandsSizes.gapXS,
      children: [
        lineIcon(_cloudOffIcon, HandsColors.tealDeep, HandsSizes.chipIcon),
        Flexible(
          child: Text(
            'Offline: your runs are saved and will upload later',
            style: HandsText.buttonSmall.copyWith(fontSize: 16),
          ),
        ),
      ],
    ),
  );
}

/// The "+1" beside the fire Streak badge: it pops in, holds, floats up and
/// fades over about 3.2 s, then calls [onDone]. With reduced motion it shows
/// still for 3 s.
class PlusOneChip extends StatefulWidget {
  const PlusOneChip({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<PlusOneChip> createState() => _PlusOneChipState();
}

class _PlusOneChipState extends State<PlusOneChip>
    with SingleTickerProviderStateMixin {
  // A ticker, not a Timer, so a leaving page leaves nothing pending.
  // preserve: the still 3 s under reduce motion must not skip to its end.
  late final _c =
      AnimationController(
        vsync: this,
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      });
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _c.duration = MediaQuery.disableAnimationsOf(context)
        ? const Duration(seconds: 3)
        : const Duration(milliseconds: 3200);
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: HandsSizes.gapXS),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HandsColors.white,
        borderRadius: BorderRadius.circular(HandsSizes.radiusPill),
      ),
      child: Text(
        '+1',
        style: HandsText.chip.copyWith(
          color: const Color(0xFFB23A0A),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return chip;
    // Pops in (0.6, 1.2, 1), holds, then from 0.75 floats up and fades.
    final pop = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.6, end: 1.2), weight: 3),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 2),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 25),
    ]).animate(CurvedAnimation(parent: _c, curve: const Interval(0, 0.75)));
    final leave = CurvedAnimation(parent: _c, curve: const Interval(0.75, 1));
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: 1 - leave.value,
        child: Transform.translate(
          offset: Offset(0, -16 * leave.value),
          child: Transform.scale(scale: pop.value, child: child),
        ),
      ),
      child: chip,
    );
  }
}
