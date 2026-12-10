import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../database.dart';
import '../theme.dart';

/// A quiet patient-facing result for a single saved exercise run.
class PatientResultScreen extends StatefulWidget {
  const PatientResultScreen({
    super.key,
    required this.patientId,
    required this.completed,
    required this.planned,
    this.planStreak,
    required this.isComplete,
    required this.celebrate,
    required this.onBack,
    required this.onDetails,
    this.onSystemBack,
  });
  final String patientId;
  final int completed, planned;
  final PatientPlanStreak? planStreak;
  final bool isComplete, celebrate;
  final VoidCallback onBack, onDetails;
  final VoidCallback? onSystemBack;

  @override
  State<PatientResultScreen> createState() => _PatientResultScreenState();
}

class _PatientResultScreenState extends State<PatientResultScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (widget.celebrate &&
          widget.isComplete &&
          !MediaQuery.disableAnimationsOf(context)) {
        _confetti.forward();
      }
    }
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Widget _resultCard({
    required String value,
    required String label,
    String? caption,
  }) => Container(
    constraints: const BoxConstraints(minHeight: 112),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: HandsColors.white,
      border: Border.all(color: HandsColors.border),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: HandsText.sectionTitle.copyWith(
            fontSize: value.length > 6 ? 20 : 32,
            color: HandsColors.tealHeading,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: HandsText.buttonSmall.copyWith(
            fontSize: 14,
            color: HandsColors.ink,
          ),
        ),
        if (caption != null)
          Text(
            caption,
            style: HandsText.buttonSmall.copyWith(
              fontSize: 13,
              color: HandsColors.inkMuted,
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    const ink = HandsColors.ink;
    const teal = HandsColors.tealHeading;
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
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Text(
                          'H.A.N.D.S.',
                          style: HandsText.sectionTitle.copyWith(color: teal),
                        ),
                        const Spacer(),
                        Text(
                          'Patient: ${widget.patientId}',
                          style: HandsText.buttonSmall.copyWith(color: ink),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 700),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.isComplete)
                                  SizedBox(
                                    width: 42,
                                    height: 42,
                                    child: CustomPaint(painter: _StarPainter()),
                                  ),
                                Text(
                                  widget.isComplete
                                      ? 'JOURNEY COMPLETE'
                                      : 'SESSION ENDED',
                                  style: HandsText.buttonSmall.copyWith(
                                    color: HandsColors.red,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  widget.isComplete
                                      ? 'You reached the lighthouse!'
                                      : 'Session ended',
                                  textAlign: TextAlign.center,
                                  style: HandsText.sectionTitle.copyWith(
                                    fontSize: 30,
                                    color: ink,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (widget.isComplete)
                                  SizedBox(
                                    height: 180,
                                    width: 180,
                                    child: CustomPaint(
                                      painter: _LighthousePainter(),
                                    ),
                                  ),
                                const SizedBox(height: 12),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 500,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _resultCard(
                                          value:
                                              '${widget.completed}/${widget.planned}',
                                          label: 'BALLOONS',
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _resultCard(
                                          value: widget.planStreak == null
                                              ? 'Unavailable'
                                              : !widget.planStreak!.hasPlan
                                              ? 'No plan yet'
                                              : '${widget.planStreak!.days ?? 0}',
                                          label: 'CURRENT PLAN STREAK',
                                          caption:
                                              widget.planStreak?.hasPlan == true
                                              ? 'plan days'
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: 440,
                                  child: FilledButton(
                                    onPressed: widget.onBack,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: teal,
                                      minimumSize: const Size(0, 56),
                                    ),
                                    child: Text(
                                      'Back to my exercises',
                                      style: HandsText.buttonSmall.copyWith(
                                        color: HandsColors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: 440,
                                  child: OutlinedButton(
                                    onPressed: widget.onDetails,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: teal,
                                      minimumSize: const Size(0, 56),
                                      side: const BorderSide(
                                        color: HandsColors.tealHeading,
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      'View session details',
                                      style: HandsText.buttonSmall.copyWith(
                                        color: teal,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
                      ? CustomPaint(painter: _ConfettiPainter(_confetti.value))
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

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final radius = i.isEven ? size.width * .45 : size.width * .20;
      final point =
          center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xffefa924));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LighthousePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 180, size.height / 180);
    final paint = Paint();
    void rect(double x, double y, double w, double h, Color c) {
      paint.color = c;
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
    }

    const dark = Color(0xff203f3e),
        red = Color(0xffc9534e),
        cream = Color(0xfffbf5e9);
    rect(55, 35, 70, 125, dark);
    rect(64, 44, 52, 116, cream);
    for (final y in [60.0, 86.0, 112.0]) {
      rect(64, y, 52, 13, red);
    }
    rect(48, 30, 84, 9, dark);
    rect(58, 9, 64, 24, dark);
    rect(66, 15, 48, 13, const Color(0xffe2c15f));
    rect(58, 5, 64, 8, red);
    rect(77, 140, 16, 20, dark);
    rect(33, 160, 114, 8, const Color(0xff6da36d));
    rect(15, 168, 150, 9, const Color(0xffedcf98));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    const colors = [
      Color(0xffefa924),
      Color(0xffc9534e),
      Color(0xff70aaa4),
      Color(0xff637b48),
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
