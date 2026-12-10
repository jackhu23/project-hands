import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../balloon_touch/session.dart' show Pause, TrialStatus;
import '../database.dart';
import '../theme.dart';
import '../widgets/gradient_header.dart';
import '../widgets/loading_section.dart';
import 'exercise_screen.dart';
import 'metrics.dart';
import 'recording.dart';
import 'session.dart';
import 'tracing_painter.dart';

typedef TraceReport = ({
  RunRecord record,
  List<RecordedTraceTrial> trials,
  List<TraceMetrics> metrics,
  TraceTotals totals,
});

Future<TraceReport> loadTraceReport(
  HandsDatabase database,
  RunRecord record,
) async {
  final trials = await loadTraceTrials(database, record);
  final pauses = [
    for (final p in record.pauses) Pause(p.pausedAt)..resumedAt = p.resumedAt,
  ];
  final metrics = [
    for (final t in trials)
      measureTrace(
        path: t.path,
        actions: t.actions,
        firstContact: t.row.firstTracingAt,
        completedAt: t.row.completedAt,
        endedAt: record.run.endedAt!,
        pauses: pauses,
      ),
  ];
  return (
    record: record,
    trials: trials,
    metrics: metrics,
    totals: aggregateTraces(metrics),
  );
}

String tracePercent(double? value) =>
    value == null ? '—' : '${value.toStringAsFixed(0)}%';
String _seconds(double? value) =>
    value == null ? '—' : '${value.toStringAsFixed(1)} s';
String _pixels(double? value) =>
    value == null ? '—' : '${value.toStringAsFixed(1)} px';

class TracingRunSummary extends StatelessWidget {
  const TracingRunSummary({
    super.key,
    required this.database,
    required this.runId,
    this.patientId,
  });

  final HandsDatabase database;
  final String runId;
  final String? patientId;

  Future<TraceReport?> _load() async {
    final record = await database.tracingRun(runId);
    return record == null ? null : loadTraceReport(database, record);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        const GradientHeader(eyebrow: 'RUN SUMMARY', title: 'Tracing results'),
        Expanded(
          child: LoadingSection<TraceReport?>(
            load: _load,
            placeholder: null,
            builder: (context, report) => report == null
                ? const Center(child: Text('Run details unavailable'))
                : _results(context, report),
          ),
        ),
      ],
    ),
  );

  Widget _results(BuildContext context, TraceReport report) {
    final run = report.record.run;
    final complete = run.outcome == RunOutcome.completed;
    final totals = report.totals;
    final navigator = Navigator.of(context);
    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.all(HandsSizes.gap),
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: HandsGradients.brand,
              borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
            ),
            padding: const EdgeInsets.all(HandsSizes.gap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  complete ? 'RUN COMPLETED' : 'RUN STOPPED',
                  style: HandsText.eyebrowOnTeal,
                ),
                Text(
                  complete ? 'Well done!' : 'Good practice!',
                  style: HandsText.screenTitle,
                ),
                Text(
                  '${totals.completed} of ${run.requestedPaths} paths completed · '
                  '${totals.attempted} attempted · Level ${run.difficultyLevel}',
                  style: HandsText.bodyOnTeal,
                ),
                Text(
                  DateFormat.yMMMd().add_jm().format(run.startedAt),
                  style: HandsText.bannerMeta,
                ),
              ],
            ),
          ),
          const SizedBox(height: HandsSizes.gapS),
          Row(
            spacing: HandsSizes.gapS,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Stat(
                  label: 'Completion time',
                  value: _seconds(totals.completionSeconds),
                  description: totals.completed > 1
                      ? 'Average per completed path'
                      : 'Completed paths',
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'On-track percentage',
                  value: tracePercent(totals.onTrack),
                  description: 'Share of measured contact time',
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'Path deviation',
                  value: _pixels(totals.deviation),
                  description: 'Mean across valid tracing samples',
                ),
              ),
            ],
          ),
          const SizedBox(height: HandsSizes.gap),
          Wrap(
            spacing: HandsSizes.gapS,
            runSpacing: HandsSizes.gapS,
            children: [
              if (patientId case final patient?)
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(150, HandsSizes.minTouch),
                  ),
                  onPressed: () => navigator.pushReplacement<void, void>(
                    MaterialPageRoute(
                      builder: (_) => TracingExerciseScreen(
                        database: database,
                        patientId: patient,
                        difficulty: run.difficultyLevel,
                        paths: run.requestedPaths!,
                      ),
                    ),
                  ),
                  child: const Text('Go again'),
                ),
              if (patientId != null)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(150, HandsSizes.minTouch),
                  ),
                  onPressed: navigator.pop,
                  child: const Text('Back to Tracing'),
                ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, HandsSizes.minTouch),
                ),
                onPressed: () => navigator.popUntil((route) => route.isFirst),
                child: const Text("Back to today's plan"),
              ),
            ],
          ),
          const SizedBox(height: HandsSizes.gap),
          Text('Path details', style: HandsText.sectionTitle),
          Text(
            'Run duration ${_seconds(seconds(run.endedAt!.difference(run.startedAt)))}'
            ' · ${report.record.pauses.length} pauses'
            ' · Play area ${run.areaWidth.round()} × ${run.areaHeight.round()} logical px',
            style: HandsText.body,
          ),
          for (final (i, trial) in report.trials.indexed)
            _TrialDetails(trial: trial, metrics: report.metrics[i], run: run),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.description,
  });

  final String label, value, description;

  @override
  Widget build(BuildContext context) => Card(
    color: HandsColors.panel,
    child: Padding(
      padding: const EdgeInsets.all(HandsSizes.gapS),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: HandsText.sectionTitle),
          Semantics(
            label: value == '—' ? 'Unavailable' : null,
            excludeSemantics: value == '—',
            child: Text(value, style: HandsText.cardTitle),
          ),
          Text(description, style: HandsText.body),
        ],
      ),
    ),
  );
}

class _TrialDetails extends StatelessWidget {
  const _TrialDetails({
    required this.trial,
    required this.metrics,
    required this.run,
  });

  final RecordedTraceTrial trial;
  final TraceMetrics metrics;
  final ExerciseRunRow run;

  @override
  Widget build(BuildContext context) {
    final complete = trial.row.status == TrialStatus.completed;
    final elapsed = metrics.completion ?? metrics.attempt;
    final area = Size(run.areaWidth, run.areaHeight);
    final shown = (trial.row.completedAt ?? run.endedAt!).difference(
      trial.row.presentedAt,
    );
    return Card(
      child: ExpansionTile(
        minTileHeight: HandsSizes.minTouch,
        title: Text(
          'Path ${trial.row.number} · ${complete ? 'Completed' : 'Incomplete'}',
        ),
        childrenPadding: const EdgeInsets.all(HandsSizes.gapS),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: HandsSizes.gap,
            runSpacing: HandsSizes.gapXS,
            children: [
              Text(
                '${complete ? 'Completion time' : 'Attempt duration'}  ${_seconds(elapsed == null ? null : seconds(elapsed))}',
              ),
              Text('On-track  ${tracePercent(metrics.onTrack)}'),
              Text('Path deviation  ${_pixels(metrics.deviation)}'),
              Text('Off-track events  ${metrics.excursions}'),
              Text('Interruptions  ${metrics.interruptions}'),
              Text('Time path was shown  ${_seconds(seconds(shown))}'),
              Text('Overlapping touches  ${metrics.overlapping}'),
              Text('Measured contact  ${_seconds(seconds(metrics.measured))}'),
              Text(
                'Ordered coverage  ${tracePercent(trial.row.traceCoverage! * 100)}',
              ),
              Text('Corridor width  ${_pixels(trial.path.width)}'),
              Text('Template ${trial.path.id} · version ${trial.path.version}'),
            ],
          ),
          const SizedBox(height: HandsSizes.gapS),
          Semantics(
            image: true,
            label: 'Reference path with recorded tracing. A ring marks each new contact and each exit from the path.',
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: AspectRatio(
                  aspectRatio: area.aspectRatio,
                  child: CustomPaint(
                    painter: TracingPainter(
                      path: trial.path,
                      area: area,
                      traces: () => trial.actions
                          .where((a) => a.contact == TraceContact.primary)
                          .map((a) => a.samples),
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
}
