import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../balloon_touch/history_screen.dart';
import '../balloon_touch/metrics.dart';
import '../balloon_touch/run_summary_screen.dart';
import '../balloon_touch/session.dart';
import '../cloud/cloud_backend.dart';
import '../database.dart';
import '../models.dart';
import '../plan_rules.dart';
import '../theme.dart';
import '../widgets/line_icon.dart';
import '../widgets/loading_section.dart';
import 'web_parts.dart';

/// Runs per page of the table before Show more.
const _pageSize = 50;

/// The Accuracy over time chart's scroll view.
@visibleForTesting
const chartKey = ValueKey('accuracy-chart');

/// The accuracy chart's columns.
const _chartRuns = 30;

typedef _Data = ({
  bool ready,
  List<RecordedRun> recorded,

  /// Newest first, as the tablet's screens take them.
  List<RunRecord> runs,
  PatientState? state,
});

/// W4 Runs: KPI cards, Accuracy over time and the Every run table beside
/// the Plan, appointment, note and summary rail, with the Run summary side
/// panel over it when [runId] is set. Numbers come from the tablet's metrics.
class RunsTab extends StatelessWidget {
  const RunsTab({
    super.key,
    required this.backend,
    required this.patientId,
    required this.firstName,
    this.runId,
  });

  final CloudBackend backend;
  final String patientId;
  final String firstName;

  /// The run whose Run summary is open.
  final String? runId;

  Future<_Data> _load() async {
    final recorded = await backend.runs(patientId);
    final state = await backend.patientState(patientId);
    return (
      ready: true,
      recorded: recorded,
      runs: [
        for (final r in recorded.reversed)
          (run: r.run, trials: r.trials, actions: r.actions, pauses: r.pauses),
      ],
      state: state,
    );
  }

  @override
  Widget build(BuildContext context) => LoadingSection<_Data>(
    load: _load,
    placeholder: (
      ready: false,
      recorded: const [],
      runs: const [],
      state: null,
    ),
    builder: (context, data) => _Loaded(
      data: data,
      patientId: patientId,
      firstName: firstName,
      runId: runId,
    ),
  );
}

class _Loaded extends StatefulWidget {
  const _Loaded({
    required this.data,
    required this.patientId,
    required this.firstName,
    required this.runId,
  });

  final _Data data;
  final String patientId;
  final String firstName;
  final String? runId;

  @override
  State<_Loaded> createState() => _LoadedState();
}

class _LoadedState extends State<_Loaded> {
  final _panel = OverlayPortalController();

  /// The table's Difficulty Level, or null for All levels.
  int? _level;
  int _shown = _pageSize;

  /// What had focus when the panel opened, to return it on close.
  FocusNode? _opener;

  String get _base => '/patients/${widget.patientId}/runs';

  @override
  void initState() {
    super.initState();
    _syncPanel();
  }

  @override
  void didUpdateWidget(_Loaded old) {
    super.didUpdateWidget(old);
    _syncPanel();
  }

  // After the frame: the portal isn't built yet on the first call.
  void _syncPanel() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final open = widget.data.ready && widget.runId != null;
    if (open == _panel.isShowing) return;
    if (open) {
      _opener = FocusManager.instance.primaryFocus;
      _panel.show();
    } else {
      if (_opener?.context != null) _opener!.requestFocus();
      _opener = null;
      _panel.hide();
    }
  });

  /// Where each Miss lifted off, from the run's last Touch Sample per Miss.
  MissLiftOffs get _missLiftOffs => (runId) async {
    final r = widget.data.recorded.where((r) => r.run.id == runId).firstOrNull;
    if (r == null) return [];
    final trialOf = {for (final t in r.trials) t.id: t.number};
    final lastSample = <String, TouchSampleRow>{};
    for (final s in r.touchSamples) {
      final last = lastSample[s.actionId];
      if (last == null || s.sequence > last.sequence) {
        lastSample[s.actionId] = s;
      }
    }
    return [
      for (final a in r.actions)
        if (a.outcome == ActionOutcome.miss && lastSample[a.id] != null)
          (
            trial: trialOf[a.trialId]!,
            at: Offset(lastSample[a.id]!.x, lastSample[a.id]!.y),
          ),
    ];
  };

  @override
  Widget build(BuildContext context) {
    final runs = widget.data.runs;
    return OverlayPortal(
      controller: _panel,
      overlayChildBuilder: (_) => _RunPanel(
        runs: runs,
        runId: widget.runId,
        missLiftOffs: _missLiftOffs,
        onOpen: (id) => context.go('$_base/$id'),
        onClose: () => context.go(_base),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 20,
        children: [
          Expanded(child: _main(runs)),
          SizedBox(width: 340, child: _rail(runs)),
        ],
      ),
    );
  }

  Widget _main(List<RunRecord> runs) {
    final shown = atLevel(runs, _level);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        _kpis(runs),
        if (runs.isEmpty)
          WebCard(
            padding: const EdgeInsets.all(32),
            child: Text(
              'No runs yet. Runs appear here after ${widget.firstName} '
              'practises on the tablet.',
              textAlign: TextAlign.center,
              style: HandsText.webInfo,
            ),
          )
        else ...[
          _chart(runs),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              Text('Every run', style: HandsText.everyRun),
              LevelFilter(
                levels: levelsOf(runs),
                selected: _level,
                onChanged: (l) => setState(() {
                  _level = l;
                  _shown = _pageSize;
                }),
              ),
            ],
          ),
          RunsTable(
            runs: shown.take(_shown).toList(),
            shrinkWrap: true,
            empty: const SizedBox.shrink(),
            onOpen: (r) => context.go('$_base/${r.run.id}'),
          ),
          if (shown.length > _shown)
            Center(
              child: OutlinedButton(
                onPressed: () => setState(() => _shown += _pageSize),
                child: Text('Show more', style: HandsText.webLabel),
              ),
            ),
          Text(
            'Newest first. Click a run to open its summary.',
            style: HandsText.webInfo,
          ),
        ],
      ],
    );
  }

  Widget _kpis(List<RunRecord> runs) {
    final state = widget.data.state;
    final counts = countRuns(runs);
    final outcomes = countOutcomes([for (final r in runs) ...r.actions]);
    final days = state == null
        ? 0
        : streak(state.planHistory, [
            for (final r in runs) r.run,
          ], DateTime.now()).days;
    final none = runs.isEmpty;
    final latest = none ? null : runAccuracy(runs.first);
    return Row(
      spacing: 14,
      children: [
        Expanded(
          child: _Kpi(
            'ACCURACY',
            none
                ? '—'
                : formatAccuracy(
                    accuracy(pops: outcomes.pops, misses: outcomes.misses),
                  ),
            none
                ? ''
                : 'All ${runs.length} runs · latest ${formatAccuracy(latest)}',
            gradient: true,
          ),
        ),
        Expanded(
          child: _Kpi(
            'RUNS',
            none ? '—' : '${counts.runs}',
            none
                ? ''
                : '${counts.completed} completed · ${counts.stopped} stopped',
          ),
        ),
        Expanded(
          child: _Kpi(
            'PLAN DAYS FINISHED',
            none ? '—' : '$days',
            none ? '' : 'In a row, no missed days',
          ),
        ),
        Expanded(
          child: _Kpi(
            'OVERLAPPING / RUN',
            none ? '—' : counts.overlappingPerRun!.toStringAsFixed(1),
            none ? '' : '${outcomes.overlapping} in ${runs.length} runs',
          ),
        ),
      ],
    );
  }

  Widget _chart(List<RunRecord> runs) {
    // Oldest to newest, the last 30; stopped runs are faded, not left out.
    final points = [
      for (final r in runs.take(_chartRuns).toList().reversed)
        if (runAccuracy(r) case final a?) (r.run, a),
    ];
    final levels = levelsOf(runs);
    Widget legend(String text, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(width: 12, height: 12, color: color),
        Text(text, style: HandsText.legend),
      ],
    );
    return WebCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text('Accuracy over time', style: HandsText.everyRun),
              Wrap(
                spacing: 14,
                children: [
                  for (final l in levels) legend('Level $l', _levelColor(l)),
                  legend('Stopped', _levelColor(0)),
                ],
              ),
            ],
          ),
          SingleChildScrollView(
            key: chartKey,
            // Starts at the newest runs.
            reverse: true,
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 18,
              children: [
                for (final (run, a) in points)
                  _Bar(
                    key: ValueKey(run.id),
                    label:
                        '${DateFormat('MMM d').format(run.startedAt)}, '
                        'level ${run.difficultyLevel}, '
                        '${formatAccuracy(a)}'
                        '${run.outcome == RunOutcome.stopped ? ', stopped' : ''}',
                    value: a,
                    color: _levelColor(run.difficultyLevel),
                    faded: run.outcome == RunOutcome.stopped,
                    x: '${run.startedAt.day}\nL${run.difficultyLevel}',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rail(List<RunRecord> runs) {
    final state = widget.data.state;
    final note = state?.otNote;
    final appointment = state?.nextAppointment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _planCard(runs),
        Semantics(
          button: true,
          child: InkWell(
            onTap: () => context.go('/patients/${widget.patientId}/note'),
            borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: HandsColors.panel,
                borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
              ),
              child: Row(
                spacing: 14,
                children: [
                  lineIcon(calendarIcon, HandsColors.tealDeep, 22),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('NEXT APPOINTMENT', style: HandsText.cardEyebrow),
                        Text(
                          appointment == null
                              ? 'No appointment set'
                              : DateFormat('EEE, MMM d · h:mm a')
                                    .format(appointment.toLocal()),
                          style: HandsText.webLabel,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: HandsColors.borderStrong,
                  ),
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: HandsColors.pinkPill,
            borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'YOUR NOTE TO ${widget.firstName.toUpperCase()}',
                      style: HandsText.cardEyebrow,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.go('/patients/${widget.patientId}/note'),
                    child: const Text('Edit'),
                  ),
                ],
              ),
              Text(note?.text ?? 'No note yet.', style: HandsText.webInfo),
              if (note != null)
                Text(
                  'Updated ${DateFormat('MMM d').format(note.updatedAt.toLocal())}',
                  style: HandsText.webChip,
                ),
            ],
          ),
        ),
        if (runs.isNotEmpty) ...[RunCountsCard(runs), RunsByLevelCard(runs)],
      ],
    );
  }

  Widget _planCard(List<RunRecord> runs) {
    final history = widget.data.state?.planHistory ?? const <PlanVersion>[];
    final p = planProgress(history, [
      for (final r in runs) r.run,
    ], DateTime.now());
    final plan = history.lastOrNull?.plan;
    String item(PlanItem i) =>
        'Level ${i.difficultyLevel} · ${i.trials} balloons';
    Widget row(PlanItem i, {bool done = false, bool next = false}) => Row(
      spacing: 10,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? HandsColors.tealDeep : null,
            border: done
                ? null
                : Border.all(
                    color: next ? HandsColors.red : HandsColors.borderStrong,
                    width: 2,
                  ),
          ),
          child: done
              ? const Icon(Icons.check, size: 15, color: HandsColors.white)
              : null,
        ),
        Expanded(
          child: Text(
            item(i),
            style: done
                ? HandsText.webInfo.copyWith(
                    decoration: TextDecoration.lineThrough,
                  )
                : HandsText.webLabel,
          ),
        ),
        if (next) Text('NEXT', style: HandsText.cardEyebrow),
      ],
    );
    final days = plan == null || plan.weekdays.length == 7
        ? 'every day'
        : ([...plan.weekdays]..sort())
              .map((d) => DateFormat.E().format(DateTime(2026, 1, 4 + d)))
              .join(', ');
    return WebCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(
                child: Text("TODAY'S PLAN", style: HandsText.cardEyebrow),
              ),
              if (p.day == PlanDay.planDay)
                Text(
                  '${p.done.length} of ${p.total}',
                  style: HandsText.webLabel,
                ),
            ],
          ),
          switch (p.day) {
            PlanDay.noPlan => Text('No Plan set.', style: HandsText.webInfo),
            PlanDay.restDay => Text('Rest day.', style: HandsText.webInfo),
            PlanDay.planDay => Column(
              spacing: 10,
              children: [
                for (final i in p.done) row(i, done: true),
                for (final (n, i) in p.notDone.indexed) row(i, next: n == 0),
              ],
            ),
          },
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: () => context.go('/patients/${widget.patientId}/plan'),
                child: Text(
                  plan == null ? 'Set a Plan' : 'Edit Plan · $days',
                  style: HandsText.webLabel.copyWith(
                    color: HandsColors.tealLink,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Level 2 and 3 as the spec colours them; the rest follow the same scale.
/// Level 0 stands for Stopped in the legend.
Color _levelColor(int level) => switch (level) {
  0 => HandsColors.stoppedBar,
  1 => HandsColors.tealMid,
  2 => HandsColors.tealBright,
  3 => HandsColors.tealDeep,
  _ => HandsColors.ink,
};

class _Kpi extends StatelessWidget {
  const _Kpi(this.label, this.value, this.sub, {this.gradient = false});

  final String label, value, sub;
  final bool gradient;

  @override
  Widget build(BuildContext context) {
    final ink = gradient ? HandsColors.white : null;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient ? HandsGradients.brandButton : null,
        color: gradient ? null : HandsColors.white,
        border: gradient ? null : Border.all(color: HandsColors.border),
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: gradient ? HandsText.eyebrowOnTeal : HandsText.cardEyebrow,
          ),
          Text(
            value,
            style: HandsText.webName.copyWith(fontSize: 38, color: ink),
          ),
          Text(sub, style: HandsText.webInfo.copyWith(color: ink)),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.faded,
    required this.x,
  });

  final String label, x;
  final double value;
  final Color color;
  final bool faded;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    excludeSemantics: true,
    child: SizedBox(
      width: 34,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(
            '${(value * 100).round()}',
            style: HandsText.webChip.copyWith(color: HandsColors.ink),
          ),
          Container(
            height: max(4, 110 * value),
            decoration: BoxDecoration(
              color: faded ? color.withValues(alpha: 0.55) : color,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(4),
              ),
            ),
          ),
          Text(x, textAlign: TextAlign.center, style: HandsText.runTime),
        ],
      ),
    ),
  );
}

/// The Run summary over the page, from the right, with Newer and Older run;
/// Esc closes it and ← and → move between runs. No Patient-only actions.
class _RunPanel extends StatefulWidget {
  const _RunPanel({
    required this.runs,
    required this.runId,
    required this.missLiftOffs,
    required this.onOpen,
    required this.onClose,
  });

  /// Newest first.
  final List<RunRecord> runs;
  final String? runId;
  final MissLiftOffs missLiftOffs;
  final ValueChanged<String> onOpen;
  final VoidCallback onClose;

  @override
  State<_RunPanel> createState() => _RunPanelState();
}

class _RunPanelState extends State<_RunPanel> {
  final _focus = FocusNode(debugLabel: 'Run summary', skipTraversal: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// The run [by] places newer (negative) or older (positive), if any.
  String? _step(int by) {
    final i = widget.runs.indexWhere((r) => r.run.id == widget.runId);
    final j = i + by;
    return i < 0 || j < 0 || j >= widget.runs.length
        ? null
        : widget.runs[j].run.id;
  }

  VoidCallback? _stepper(int by) =>
      _step(by) == null ? null : () => _go(_step(by));

  void _go(String? id) {
    if (id != null) widget.onOpen(id);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final key = e.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      widget.onClose();
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _go(_step(-1));
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _go(_step(1));
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget _nav(String tooltip, IconData icon, VoidCallback? onTap) => IconButton(
    onPressed: onTap,
    tooltip: tooltip,
    color: HandsColors.white,
    disabledColor: HandsColors.onTealLine,
    style: IconButton.styleFrom(
      fixedSize: const Size.square(HandsSizes.backButton),
      backgroundColor: HandsColors.onTealFill,
      side: const BorderSide(color: HandsColors.onTealLine),
    ),
    icon: Icon(icon),
  );

  @override
  Widget build(BuildContext context) {
    // Closing hides the portal a frame after the URL changes.
    if (widget.runId == null) return const SizedBox.shrink();
    final width = min(780.0, MediaQuery.sizeOf(context).width);
    // The scope keeps Tab inside; the barrier blocks the page for pointers
    // and screen readers.
    return FocusScope(
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        child: Stack(
          children: [
            ModalBarrier(
              color: const Color(0x73000000),
              onDismiss: widget.onClose,
              semanticsLabel: 'Close run summary',
            ),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: width,
                child: RunSummaryScreen(
                  // A new run loads afresh.
                  key: ValueKey(widget.runId),
                  runs: () async => widget.runs,
                  missLiftOffs: widget.missLiftOffs,
                  runId: widget.runId!,
                  panel: true,
                  backLabel: 'Close',
                  onBack: widget.onClose,
                  headerTrailing: Row(
                    spacing: 8,
                    children: [
                      _nav('Newer run', Icons.chevron_left, _stepper(-1)),
                      _nav('Older run', Icons.chevron_right, _stepper(1)),
                      _nav('Close', Icons.close, widget.onClose),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
