import 'package:flutter/material.dart';

import '../database.dart';
import '../theme.dart';
import '../widgets/gradient_header.dart';
import '../widgets/line_icon.dart';
import '../widgets/loading_section.dart';
import 'exercise_demo.dart';
import 'exercise_screen.dart';
import 'history_screen.dart';
import 'path_geometry.dart';
import 'tracing_painter.dart';

class TracingHub extends StatefulWidget {
  const TracingHub({
    super.key,
    required this.database,
    required this.patientId,
  });

  final HandsDatabase database;
  final String patientId;

  @override
  State<TracingHub> createState() => _TracingHubState();
}

class _TracingHubState extends State<TracingHub> {
  static const _maxPaths = 30;
  int _tab = 0, _paths = 1;
  int? _level;

  void _start() {
    final level = _level!;
    final paths = _paths;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => TracingExerciseScreen(
          database: widget.database,
          patientId: widget.patientId,
          difficulty: level,
          paths: paths,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        GradientHeader(
          eyebrow: 'EXERCISE',
          title: 'Tracing',
          tabs: const ['Practice', 'My progress'],
          selectedTab: _tab,
          onTab: (tab) => setState(() => _tab = tab),
        ),
        Expanded(
          child: IndexedStack(
            index: _tab,
            sizing: StackFit.expand,
            children: [
              _practice(),
              if (_tab == 1)
                TracingHistory(
                  database: widget.database,
                  onPractice: () => setState(() => _tab = 0),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _practice() => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(HandsSizes.gap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HandsSizes.gap,
        children: [
          Expanded(
            child: Card(
              color: HandsColors.panel,
              child: Padding(
                padding: const EdgeInsets.all(HandsSizes.panelPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: HandsSizes.gapS,
                  children: [
                    Text('STEP 1 · WATCH HOW', style: HandsText.eyebrow),
                    const _Preview(),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, HandsSizes.minTouch),
                      ),
                      onPressed: () => showTracingDemo(context),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Watch how'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(HandsSizes.panelPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: HandsSizes.gapS,
                  children: [
                    Text('STEP 2 · SET UP YOUR RUN', style: HandsText.eyebrow),
                    Text('Difficulty Level', style: HandsText.sectionTitle),
                    LoadingSection<int>(
                      load: () async =>
                          await widget.database.lastTracingDifficulty() ?? 1,
                      placeholder: 1,
                      onLoaded: (level) => setState(() => _level = level),
                      builder: (_, _) => Row(
                        spacing: HandsSizes.controlGap,
                        children: [
                          for (
                            var level = 1;
                            level <= corridorWidths.length;
                            level++
                          )
                            Expanded(
                              child: Semantics(
                                selected: _level == level,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(
                                      0,
                                      HandsSizes.levelButtonH,
                                    ),
                                    backgroundColor: _level == level
                                        ? HandsColors.tealDeep
                                        : null,
                                    foregroundColor: _level == level
                                        ? HandsColors.white
                                        : HandsColors.tealDeep,
                                  ),
                                  onPressed: _level == null
                                      ? null
                                      : () => setState(() => _level = level),
                                  child: Text('Level $level'),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Row(
                      spacing: HandsSizes.controlGap,
                      children: [
                        Expanded(
                          child: Text('Paths', style: HandsText.sectionTitle),
                        ),
                        _step(-1, Icons.remove, 'Fewer paths'),
                        Text('$_paths', style: HandsText.cardTitle),
                        _step(1, Icons.add, 'More paths'),
                      ],
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: _level == null
                            ? null
                            : HandsGradients.brandButton,
                        borderRadius: BorderRadius.circular(
                          HandsSizes.radiusCard,
                        ),
                      ),
                      child: FilledButton(
                        onPressed: _level == null ? null : _start,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            double.infinity,
                            HandsSizes.buttonPrimaryH,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              HandsSizes.radiusCard,
                            ),
                          ),
                          backgroundColor: Colors.transparent,
                          foregroundColor: HandsColors.white,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: HandsSizes.gapXS,
                          children: [
                            Text(
                              'Start',
                              style: HandsText.buttonSmall.copyWith(
                                color: _level == null
                                    ? HandsColors.inkMuted
                                    : HandsColors.white,
                              ),
                            ),
                            lineIcon(
                              arrowIcon,
                              _level == null
                                  ? HandsColors.inkMuted
                                  : HandsColors.white,
                              HandsSizes.startIcon,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _step(int delta, IconData icon, String tooltip) => IconButton.outlined(
    tooltip: tooltip,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      fixedSize: const Size.square(HandsSizes.stepperButton),
    ),
    onPressed: _paths + delta < 1 || _paths + delta > _maxPaths
        ? null
        : () => setState(() => _paths += delta),
  );
}

class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1.7,
    child: LayoutBuilder(
      builder: (_, box) => CustomPaint(
        painter: TracingPainter(
          area: box.biggest,
          path: TracePath.forTrial(2, 1, box.biggest),
        ),
      ),
    ),
  );
}
