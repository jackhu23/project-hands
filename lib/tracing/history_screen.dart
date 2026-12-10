import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database.dart';
import '../theme.dart';
import '../widgets/gradient_header.dart';
import '../widgets/loading_section.dart';
import 'run_summary_screen.dart';

class TracingHistory extends StatefulWidget {
  const TracingHistory({
    super.key,
    required this.database,
    this.all = false,
    this.onPractice,
  });

  final HandsDatabase database;
  final bool all;
  final VoidCallback? onPractice;

  @override
  State<TracingHistory> createState() => _TracingHistoryState();
}

class _TracingHistoryState extends State<TracingHistory> {
  int? _level;

  @override
  Widget build(BuildContext context) {
    final body = LoadingSection<List<RunRecord>>(
      load: widget.database.tracingRuns,
      placeholder: const [],
      builder: (_, runs) => _results(runs),
    );
    if (!widget.all) return body;
    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(
            eyebrow: 'MY PROGRESS',
            title: 'All Tracing runs',
          ),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _results(List<RunRecord> runs) {
    final filtered = runs
        .where((r) => _level == null || r.run.difficultyLevel == _level)
        .toList();
    final levels = runs.map((r) => r.run.difficultyLevel).toSet().toList()
      ..sort();
    final navigator = Navigator.of(context);
    return ListView(
      padding: const EdgeInsets.all(HandsSizes.gap),
      children: [
        if (runs.isEmpty) ...[
          Text('No Tracing runs yet', style: HandsText.sectionTitle),
          if (widget.onPractice != null)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, HandsSizes.minTouch),
                ),
                onPressed: widget.onPractice,
                child: const Text('Go to Practice'),
              ),
            ),
        ] else ...[
          Wrap(
            spacing: HandsSizes.gapXS,
            children: [
              for (final level in <int?>[null, ...levels])
                SizedBox(
                  height: HandsSizes.minTouch,
                  child: ChoiceChip(
                    label: Text(level == null ? 'All levels' : 'Level $level'),
                    selected: _level == level,
                    onSelected: (_) => setState(() => _level = level),
                  ),
                ),
            ],
          ),
          const SizedBox(height: HandsSizes.gap),
          if (!widget.all) ...[
            Text('On-track time over time', style: HandsText.sectionTitle),
            LoadingSection<List<TraceReport>>(
              key: ValueKey(_level),
              load: () async => [
                for (final run in filtered.take(8).toList().reversed)
                  await loadTraceReport(widget.database, run),
              ],
              placeholder: const [],
              builder: (_, reports) => _Trend(reports: reports),
            ),
            const SizedBox(height: HandsSizes.gap),
          ],
          Text(
            widget.all ? '${filtered.length} runs' : 'Recent runs',
            style: HandsText.sectionTitle,
          ),
          for (final r in widget.all ? filtered : filtered.take(4))
            Card(
              child: ListTile(
                minTileHeight: HandsSizes.minTouch,
                title: Text(
                  DateFormat.yMMMd().add_jm().format(r.run.startedAt),
                ),
                subtitle: Text(
                  'Level ${r.run.difficultyLevel} · ${r.run.outcome == RunOutcome.completed ? 'Completed' : 'Stopped'} · '
                  '${r.trials.where((t) => t.completedAt != null).length} of ${r.run.requestedPaths} paths',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => navigator.push<void>(
                  MaterialPageRoute(
                    builder: (_) => TracingRunSummary(
                      database: widget.database,
                      runId: r.run.id,
                    ),
                  ),
                ),
              ),
            ),
          if (!widget.all)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, HandsSizes.minTouch),
                ),
                onPressed: () => navigator.push<void>(
                  MaterialPageRoute(
                    builder: (_) =>
                        TracingHistory(database: widget.database, all: true),
                  ),
                ),
                child: const Text('See all runs'),
              ),
            ),
        ],
      ],
    );
  }
}

class _Trend extends StatelessWidget {
  const _Trend({required this.reports});

  final List<TraceReport> reports;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(HandsSizes.gapS),
      child: Column(
        spacing: HandsSizes.gapXS,
        children: [
          for (final report in reports)
            Row(
              spacing: HandsSizes.gapS,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    '${DateFormat.MMMd().format(report.record.run.startedAt)} · L${report.record.run.difficultyLevel}',
                  ),
                ),
                Expanded(
                  child: report.totals.onTrack == null
                      ? const SizedBox()
                      : ExcludeSemantics(
                          child: LinearProgressIndicator(
                            value: report.totals.onTrack! / 100,
                            minHeight: HandsSizes.runBarH,
                            borderRadius: BorderRadius.circular(
                              HandsSizes.radiusPill,
                            ),
                            color: HandsColors.tealMid,
                            backgroundColor: HandsColors.panel,
                          ),
                        ),
                ),
                SizedBox(
                  width: 64,
                  child: Text(tracePercent(report.totals.onTrack)),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}
