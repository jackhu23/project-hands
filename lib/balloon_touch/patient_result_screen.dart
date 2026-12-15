import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'balloon_illustration.dart';

/// First view of a patient’s saved Balloon Touch result.
class PatientResultScreen extends StatefulWidget {
  const PatientResultScreen({
    super.key,
    required this.patientId,
    required this.completed,
    required this.planned,
    required this.isComplete,
    required this.celebrate,
    required this.onBack,
    required this.onDetails,
    this.onSystemBack,
  });

  final String patientId;
  final int completed, planned;
  final bool isComplete, celebrate;
  final VoidCallback onBack, onDetails;
  final VoidCallback? onSystemBack;

  @override
  State<PatientResultScreen> createState() => _PatientResultScreenState();
}

class _PatientResultScreenState extends State<PatientResultScreen>
    with SingleTickerProviderStateMixin {
  late final _confetti = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  bool _checkedCelebration = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_checkedCelebration) {
      _checkedCelebration = true;
      if (widget.celebrate && widget.isComplete && !reduceMotion) {
        _confetti.forward();
      }
    } else if (reduceMotion && _confetti.isAnimating) {
      _confetti.reset();
    }
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Widget _card() {
    final count =
        '${widget.completed} of ${widget.planned} '
        '${widget.planned == 1 ? 'balloon' : 'balloons'} popped';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: HandsColors.white,
        border: Border.all(color: HandsColors.border),
        borderRadius: BorderRadius.circular(HandsSizes.radiusStage),
      ),
      child: Column(
        children: [
          if (widget.isComplete) ...[
            const SizedBox(
              height: 168,
              child: Align(
                alignment: Alignment.topCenter,
                child: ExcludeSemantics(
                  child: BalloonIllustration(bodyWidth: 72, halo: false),
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],
          Semantics(
            header: true,
            child: Text(
              widget.isComplete ? 'Practice complete!' : 'Session ended',
              textAlign: TextAlign.center,
              style: HandsText.screenTitle.copyWith(color: HandsColors.ink),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            count,
            textAlign: TextAlign.center,
            style: HandsText.sectionTitle,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.onSystemBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onSystemBack?.call();
      },
      child: Scaffold(
        backgroundColor: HandsColors.zebra,
        body: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: HandsGradients.brand,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Text(
                          'H.A.N.D.S.',
                          style: HandsText.sectionTitle.copyWith(
                            color: HandsColors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Patient ${widget.patientId}',
                            textAlign: TextAlign.end,
                            style: HandsText.demoCaption.copyWith(
                              color: HandsColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 700),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _card(),
                              const SizedBox(height: 24),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  FilledButton(
                                    onPressed: widget.onBack,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: HandsColors.tealHeading,
                                      foregroundColor: HandsColors.white,
                                      textStyle: HandsText.buttonSmall,
                                      minimumSize: const Size(
                                        0,
                                        HandsSizes.minTouch,
                                      ),
                                    ),
                                    child: const Text('Back to my exercises'),
                                  ),
                                  OutlinedButton(
                                    onPressed: widget.onDetails,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: HandsColors.tealLink,
                                      side: const BorderSide(
                                        color: HandsColors.tealHeading,
                                      ),
                                      textStyle: HandsText.buttonSmall,
                                      minimumSize: const Size(
                                        0,
                                        HandsSizes.minTouch,
                                      ),
                                    ),
                                    child: const Text('View session details'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confetti,
                  builder: (_, _) => _confetti.isAnimating
                      ? CustomPaint(
                          key: const ValueKey('finish-confetti'),
                          painter: _ConfettiPainter(_confetti.value),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    const colors = [
      HandsColors.tealBright,
      HandsColors.tealDeep,
      HandsColors.red,
      HandsColors.balloon,
    ];
    for (var i = 0; i < 48; i++) {
      final x = random.nextDouble() * size.width;
      final delay = random.nextDouble() * .35;
      final speed = .75 + random.nextDouble() * .45;
      final y = ((t - delay) * speed) * (size.height + 80) - 40;
      if (y < 0 || y > size.height) continue;
      final paint = Paint()..color = colors[i % colors.length];
      canvas.save();
      canvas.translate(x + math.sin(t * 8 + i) * 12, y);
      canvas.rotate(t * 5 + i);
      canvas.drawRect(const Rect.fromLTWH(-4, -6, 8, 12), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.t != t;
}
