import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../plan_rules.dart';
import '../theme.dart';
import '../todays_plan.dart';
import '../widgets/line_icon.dart';
import 'web_parts.dart';

const _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _newItem = (
  exercise: balloonTouch,
  difficultyLevel: 2,
  trials: 10,
  runs: 1,
);

const _gripIcon =
    '<svg viewBox="0 0 24 24" fill="currentColor"><circle cx="9" cy="6" r="1.6"/><circle cx="15" cy="6" r="1.6"/><circle cx="9" cy="12" r="1.6"/><circle cx="15" cy="12" r="1.6"/><circle cx="9" cy="18" r="1.6"/><circle cx="15" cy="18" r="1.6"/></svg>';
const _minusIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"><path d="M5 12h14"/></svg>';

/// The Plan items and Plan days of a Plan, edited in place. It keeps its own
/// draft and reports every change; give it a new key to reset it to
/// [initial]. Standalone, so Add Patient can embed it.
class PlanEditor extends StatefulWidget {
  const PlanEditor({super.key, required this.initial, required this.onChanged});

  final Plan initial;
  final ValueChanged<Plan> onChanged;

  @override
  State<PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends State<PlanEditor> {
  // Plan items have no IDs, so each row gets one here to keep its field and
  // focus when rows move.
  late final List<({int id, PlanItem item})> _rows = [
    for (final (n, i) in widget.initial.items.indexed) (id: n, item: i),
  ];
  late int _nextId;
  late final Set<int> _weekdays = {...widget.initial.weekdays};

  @override
  void initState() {
    super.initState();
    // Set here, not lazily: rows can go before the first add reads it.
    _nextId = _rows.length;
  }

  void _change(VoidCallback edit) {
    setState(edit);
    widget.onChanged(
      Plan(weekdays: _weekdays, items: [for (final r in _rows) r.item]),
    );
  }

  void _set(int n, PlanItem Function(PlanItem) edit) =>
      _change(() => _rows[n] = (id: _rows[n].id, item: edit(_rows[n].item)));

  void _move(int from, int to) {
    if (to < 0 || to >= _rows.length) return;
    _change(() => _rows.insert(to, _rows.removeAt(from)));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 20,
    children: [
      WebCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              children: [
                Semantics(
                  header: true,
                  child: Text('Plan items', style: HandsText.webStateTitle),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    'Done in this order on each plan day. Drag to reorder.',
                    style: HandsText.webInfo.copyWith(fontSize: 13),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            if (_rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No Plan yet. Add the first Plan item.',
                  style: HandsText.webInfo,
                  textAlign: TextAlign.center,
                ),
              )
            else ...[
              const _Headings(),
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorderItem: _move,
                children: [
                  for (final (n, r) in _rows.indexed)
                    _ItemRow(
                      key: ValueKey(r.id),
                      index: n,
                      item: r.item,
                      onMove: (by) => _move(n, n + by),
                      onChanged: (edit) => _set(n, edit),
                      onRemove: () => _change(() => _rows.removeAt(n)),
                    ),
                ],
              ),
            ],
            OutlinedButton.icon(
              onPressed: () =>
                  _change(() => _rows.add((id: _nextId++, item: _newItem))),
              icon: lineIcon(plusIcon, HandsColors.tealDeep, 16),
              label: Text(
                'Add Plan item',
                style: HandsText.webLabel.copyWith(color: HandsColors.tealDeep),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                side: const BorderSide(color: HandsColors.borderStrong),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
                ),
              ),
            ),
          ],
        ),
      ),
      WebCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Semantics(
              header: true,
              child: Text('Plan days', style: HandsText.webStateTitle),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var d = 1; d <= 7; d++)
                  _DayToggle(
                    day: d,
                    on: _weekdays.contains(d),
                    onTap: () => _change(
                      () => _weekdays.contains(d)
                          ? _weekdays.remove(d)
                          : _weekdays.add(d),
                    ),
                  ),
              ],
            ),
            Text(
              "Rest days are skipped and don't break the Streak.",
              style: HandsText.webInfo,
            ),
          ],
        ),
      ),
    ],
  );
}

class _Headings extends StatelessWidget {
  const _Headings();

  @override
  Widget build(BuildContext context) {
    Widget h(String t, {double? w}) => SizedBox(
      width: w,
      child: Text(
        t,
        style: HandsText.webEyebrow.copyWith(
          color: HandsColors.inkMuted,
          fontSize: 11,
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < _wideRowW + _rowChrome
          ? const SizedBox.shrink()
          : _headings(h),
    );
  }

  Widget _headings(Widget Function(String, {double? w}) h) {
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12 + 20 + 8, 0, 12, 0),
        child: Row(
          spacing: 8,
          children: [
            Expanded(child: h('EXERCISE')),
            h('DIFFICULTY LEVEL', w: _levelW),
            h('TRIALS', w: _trialsW),
            h('RUNS', w: _runsW),
            const SizedBox(width: 34),
          ],
        ),
      ),
    );
  }
}

const _levelW = 152.0;
const _trialsW = 64.0;
const _runsW = 108.0;

/// The inline row's fixed parts: grip (20), the three columns, remove (34)
/// and the gaps between its six children, plus a least width for the exercise.
const _wideRowW = 20 + _levelW + _trialsW + _runsW + 34 + 5 * 8 + 110.0;

/// What an item row's container takes off its width: 12 padding and a 1 px
/// border on each side.
const _rowChrome = 26.0;

/// Item rows narrower than [_wideRowW] stack their controls under the exercise.

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    super.key,
    required this.index,
    required this.item,
    required this.onMove,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final PlanItem item;
  final ValueChanged<int> onMove;
  final void Function(PlanItem Function(PlanItem)) onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final trialsBad = item.trials < 1 || item.trials > maxTrials;
    final bad =
        trialsBad || item.difficultyLevel < 1 || item.difficultyLevel > 4;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true): () =>
            onMove(-1),
        const SingleActivator(LogicalKeyboardKey.arrowDown, alt: true): () =>
            onMove(1),
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: HandsColors.zebra,
            borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
            border: Border.all(
              color: bad ? HandsColors.red : HandsColors.border,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final grip = ReorderableDragStartListener(
                index: index,
                child: Semantics(
                  label: 'Reorder Plan item ${index + 1}',
                  hint: 'Drag, or press Alt and the up or down arrow',
                  child: SizedBox(
                    key: const ValueKey('grip'),
                    width: 20,
                    child: lineIcon(_gripIcon, HandsColors.inkMuted, 20),
                  ),
                ),
              );
              final exercise = Expanded(
                child: Semantics(
                  label: 'Exercise',
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: item.exercise,
                    style: HandsText.webInput,
                    onChanged: (v) => onChanged(
                      (i) => (
                        exercise: v ?? i.exercise,
                        difficultyLevel: i.difficultyLevel,
                        trials: i.trials,
                        runs: i.runs,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: balloonTouch,
                        child: Text(balloonTouch),
                      ),
                      DropdownMenuItem(
                        value: 'Tracing',
                        enabled: false,
                        child: Text('Tracing (coming soon)'),
                      ),
                    ],
                  ),
                ),
              );
              final level = SizedBox(
                width: _levelW,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var l = 1; l <= 4; l++)
                      _LevelButton(
                        level: l,
                        selected: item.difficultyLevel == l,
                        onTap: () => onChanged(
                          (i) => (
                            exercise: i.exercise,
                            difficultyLevel: l,
                            trials: i.trials,
                            runs: i.runs,
                          ),
                        ),
                      ),
                  ],
                ),
              );
              final trials = SizedBox(
                width: _trialsW,
                child: Semantics(
                  label: 'Trials',
                  child: TextFormField(
                    key: const ValueKey('trials'),
                    initialValue: '${item.trials}',
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: HandsText.webInput,
                    decoration: webInputDecoration().copyWith(
                      isDense: true,
                      errorText: trialsBad ? '1 to $maxTrials' : null,
                      errorStyle: HandsText.webError.copyWith(fontSize: 11),
                    ),
                    onChanged: (t) => onChanged(
                      (i) => (
                        exercise: i.exercise,
                        difficultyLevel: i.difficultyLevel,
                        trials: int.tryParse(t) ?? 0,
                        runs: i.runs,
                      ),
                    ),
                  ),
                ),
              );
              final runs = SizedBox(
                width: _runsW,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _RoundButton(
                      key: const ValueKey('runs-minus'),
                      label: 'Fewer runs',
                      icon: _minusIcon,
                      onTap: item.runs > 1
                          ? () => onChanged(
                              (i) => (
                                exercise: i.exercise,
                                difficultyLevel: i.difficultyLevel,
                                trials: i.trials,
                                runs: i.runs - 1,
                              ),
                            )
                          : null,
                    ),
                    Text('×${item.runs}', style: HandsText.webLabel),
                    _RoundButton(
                      key: const ValueKey('runs-plus'),
                      label: 'More runs',
                      icon: plusIcon,
                      onTap: item.runs >= maxRuns
                          ? null
                          : () => onChanged(
                              (i) => (
                                exercise: i.exercise,
                                difficultyLevel: i.difficultyLevel,
                                trials: i.trials,
                                runs: i.runs + 1,
                              ),
                            ),
                    ),
                  ],
                ),
              );
              final remove = _RoundButton(
                key: const ValueKey('remove'),
                label: 'Remove Plan item ${index + 1}',
                icon: closeIcon,
                filled: true,
                onTap: onRemove,
              );
              // Too narrow for one line: the controls wrap under the exercise.
              if (box.maxWidth < _wideRowW) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Row(spacing: 8, children: [grip, exercise, remove]),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [level, trials, runs],
                    ),
                  ],
                );
              }
              return Row(
                spacing: 8,
                children: [grip, exercise, level, trials, runs, remove],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LevelButton extends StatelessWidget {
  const _LevelButton({
    required this.level,
    required this.selected,
    required this.onTap,
  });

  final int level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Level $level',
    excludeSemantics: true,
    child: InkWell(
      key: ValueKey('level-$level'),
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? HandsColors.tealDeep : HandsColors.white,
          border: Border.all(color: HandsColors.borderControl),
        ),
        child: Text(
          '$level',
          style: HandsText.webLabel.copyWith(
            color: selected ? HandsColors.white : HandsColors.tealLink,
          ),
        ),
      ),
    ),
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final String icon;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? HandsColors.panel : HandsColors.white,
          border: filled ? null : Border.all(color: HandsColors.borderControl),
        ),
        child: lineIcon(
          icon,
          onTap == null ? HandsColors.borderControl : HandsColors.tealDeep,
          14,
        ),
      ),
    ),
  );
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({required this.day, required this.on, required this.onTap});

  final int day;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: on,
    label: _days[day - 1],
    excludeSemantics: true,
    child: InkWell(
      key: ValueKey('day-$day'),
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? HandsColors.tealDeep : HandsColors.white,
          border: Border.all(color: HandsColors.borderControl),
        ),
        child: Text(
          _days[day - 1][0],
          style: HandsText.webLabel.copyWith(
            fontSize: 17,
            color: on ? HandsColors.white : HandsColors.tealLink,
          ),
        ),
      ),
    ),
  );
}

/// How Today's plan will look on the Patient's tablet: the first Plan day's
/// rows, each run on its own row.
class PlanPreview extends StatelessWidget {
  const PlanPreview({super.key, required this.plan, required this.firstName});

  final Plan plan;
  final String firstName;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // Today may be a Rest day, so show the next Plan day's rows.
    final day =
        [for (var n = 0; n < 7; n++) DateTime(now.year, now.month, now.day + n)]
            .where((d) => plan.weekdays.contains(d.weekday))
            .firstOrNull ??
        now;
    final progress = planProgress(
      [(effectiveFrom: DateTime(2000), plan: plan)],
      const [],
      day,
    );
    final every = plan.weekdays.length == 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          "PREVIEW · ${firstName.toUpperCase()}'S TABLET",
          style: HandsText.webEyebrow.copyWith(fontSize: 12),
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: HandsGradients.brand,
            borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Text(
                "Today's plan",
                style: HandsText.webTitle.copyWith(
                  color: HandsColors.white,
                  fontSize: 26,
                ),
              ),
              Text(
                'Plan days: ${every ? 'every day' : [for (final d in plan.weekdays.toList()..sort()) _days[d - 1].substring(0, 3)].join(', ')}',
                style: HandsText.webInfo.copyWith(
                  color: HandsColors.onTealMuted,
                ),
              ),
              PlanPanel(progress: progress, nextPlanDay: null, onStart: (_) {}),
            ],
          ),
        ),
        Text(
          'Each run is its own row on the tablet. The first undone row is '
          'marked NEXT.',
          style: HandsText.webInfo.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}
