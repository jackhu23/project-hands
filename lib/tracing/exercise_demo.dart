import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/gradient_header.dart';
import 'path_geometry.dart';
import 'tracing_painter.dart';

Future<void> showTracingDemo(BuildContext context) => Navigator.of(context)
    .push<void>(MaterialPageRoute(builder: (_) => const TracingDemoScreen()));

class TracingDemoScreen extends StatefulWidget {
  const TracingDemoScreen({super.key});

  @override
  State<TracingDemoScreen> createState() => _TracingDemoScreenState();
}

class _TracingDemoScreenState extends State<TracingDemoScreen>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.stop();
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        const GradientHeader(
          eyebrow: 'EXERCISE DEMO',
          title: 'Watch how to trace',
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(HandsSizes.gap),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: HandsGradients.stage,
                borderRadius: BorderRadius.circular(HandsSizes.radiusStage),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final area = constraints.biggest;
                  final path = TracePath.forTrial(2, 1, area);
                  return AnimatedBuilder(
                    animation: _animation,
                    builder: (_, _) {
                      final t = ((_animation.value - .10) / .80).clamp(
                        0.0,
                        1.0,
                      );
                      final index = t * (path.checkpoints.length - 1);
                      final at = Offset.lerp(
                        path.checkpoints[index.floor()],
                        path.checkpoints[index.ceil()],
                        index % 1,
                      )!;
                      final detour = math.max(0.0, 1 - (t - .50).abs() / .18);
                      final guide = at + Offset(0, path.width * 1.2 * detour);
                      return CustomPaint(
                        size: area,
                        painter: TracingPainter(
                          path: path,
                          area: area,
                          guide: guide,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Text(
            'Touch Start and follow the path. If you drift outside, come back to '
            'the path and keep going. If you lift, touch near where you left off.',
            style: HandsText.body,
            textAlign: TextAlign.center,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: HandsSizes.gap),
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(180, HandsSizes.minTouch),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ),
      ],
    ),
  );
}
