import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Decorative full exercise backdrop. Reserve [seaFraction] at the bottom of
/// the stage for this scene when placing balloon targets and handling touches.
class CoastalExerciseBackdrop extends StatelessWidget {
  const CoastalExerciseBackdrop({
    super.key,
    required this.completedTrials,
    required this.balloonCount,
  });

  static const seaFraction = .20;
  final int completedTrials;
  final int balloonCount;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(color: Color(0xfff7e4c8)),
            ),
            for (final (index, cloud) in [
              (x: .16, y: .10),
              (x: .49, y: .18),
              (x: .79, y: .08),
            ].indexed)
              Positioned(
                key: ValueKey('coastal-cloud-$index'),
                left: (size.width * cloud.x - 16).clamp(
                  0.0,
                  math.max(0.0, size.width - 32),
                ),
                top: size.height * cloud.y,
                width: 32,
                height: 12,
                child: const CustomPaint(painter: _PixelCloud()),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: CoastalJourney(
                height: size.height * seaFraction,
                completedTrials: completedTrials,
                balloonCount: balloonCount,
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// A small still cloud, drawn with square blocks like the pixel coastal art.
class _PixelCloud extends CustomPainter {
  const _PixelCloud();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xccfff8ed);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * .5, size.width, size.height * .5),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .16,
        size.height * .25,
        size.width * .68,
        size.height * .5,
      ),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * .34, 0, size.width * .32, size.height * .5),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _PixelCloud oldDelegate) => false;
}

/// An Exercise Run's progress: each completed Trial moves the boat one step
/// toward the lighthouse. The Session remains the source of the count.
class CoastalJourney extends StatelessWidget {
  const CoastalJourney({
    super.key,
    required this.completedTrials,
    required this.balloonCount,
    this.height = HandsSizes.journeyHeight,
  });
  final int completedTrials;
  final int balloonCount;
  final double height;

  static const backgroundAsset = 'assets/journey/coast/coast_background.png';
  static const boatAsset = 'assets/journey/coast/boat.png';

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label:
        'Coastal journey. $completedTrials of $balloonCount '
        'balloons completed.',
    excludeSemantics: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            // Keep the boat recognizable but modest on a large full screen.
            final boatHeight = math.min(height, 96.0);
            final boatWidth = boatHeight * 1.5;
            // Progress is a fraction, not another score or a running clock.
            final progress = balloonCount <= 0
                ? 0.0
                : (completedTrials / balloonCount).clamp(0.0, 1.0).toDouble();
            final maxBoatLeft = (width - boatWidth)
                .clamp(0.0, double.infinity)
                .toDouble();
            final boatStart = (width * 0.02).clamp(0.0, maxBoatLeft).toDouble();
            final island = _islandBounds(Size(width, height));
            final dockLeft = island.left;
            // The PNG has transparent margins: dock its visible right edge.
            final boatEnd = (dockLeft - boatWidth * (1279 / 1536))
                .clamp(boatStart, maxBoatLeft)
                .toDouble();
            final boatLeft = boatStart + (boatEnd - boatStart) * progress;
            // Align the visible bottom of the hull with the island's base.
            // The rest of the PNG below the hull is transparent padding.
            final boatTop = math.max(
              0.0,
              island.bottom - boatHeight * (801 / 1024),
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                const Positioned.fill(child: CustomPaint(painter: _SeaBands())),
                const Positioned.fill(
                  child: IgnorePointer(child: _WaterMotion()),
                ),
                // The lighthouse and island cover the waves only where their
                // opaque pixels are painted; water remains visible around them.
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      key: const ValueKey('coastal-island'),
                      painter: _IslandPainter(),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  // Includes the transparent margin in the boat PNG.
                  left: boatLeft,
                  top: boatTop,
                  width: boatWidth,
                  height: boatHeight,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : HandsMotion.journeyStep,
                  curve: Curves.easeInOutCubic,
                  child: _BoatBob(
                    child: Image.asset(
                      boatAsset,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.none,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

/// One shared destination for the boat, fish and island.
Rect _islandBounds(Size size) {
  final waterTop = size.height * (100 / 240);
  final waterHeight = size.height - waterTop;
  final w = math.min(math.min(waterHeight * 1.2, 110.0), size.width * .24);
  final h = math.min(waterHeight * .82, 75.0);
  final rightInset = math.min(8.0, size.width * .02);
  return Rect.fromCenter(
    center: Offset(size.width - rightInset - w / 2, waterTop + waterHeight / 2),
    width: w,
    height: h,
  );
}

class _SeaBands extends CustomPainter {
  const _SeaBands();
  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height * (100 / 240);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, top),
      Paint()..color = const Color(0xfff7e4c8),
    );
    const bands = [
      Color(0xffa9d2c8),
      Color(0xff8cc4ba),
      Color(0xff6fb0a6),
      Color(0xff4e9a94),
    ];
    final bandHeight = (size.height - top) / bands.length;
    for (var i = 0; i < bands.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, top + bandHeight * i, size.width, bandHeight + .5),
        Paint()..color = bands[i],
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SeaBands oldDelegate) => false;
}

/// Pixel lighthouse and island on an opaque base; never obscures the boat.
class _IslandPainter extends CustomPainter {
  const _IslandPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final r = _islandBounds(size);
    canvas.save();
    canvas.translate(r.left, r.top);
    canvas.scale(r.width / 20, r.height / 16);
    void rect(double x, double y, double w, double h, Color color) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
    const grass = Color(0xff6ba368),
        sand = Color(0xffebcf9a),
        red = Color(0xffc9574a),
        white = Color(0xfffbf6ec);
    rect(8, 0, 4, 11, white);
    for (var row = 0; row < 5; row++) {
      for (var col = 0; col < 2; col++) {
        if ((row + col).isEven) rect(8 + col * 2.0, row * 2.0, 2, 2, red);
      }
    }
    rect(8, 0, 4, 1, const Color(0xffed9b4b));
    rect(6, 10, 8, 2, grass);
    rect(4, 12, 12, 2, grass);
    rect(2, 14, 16, 1, sand);
    rect(3, 15, 14, 1, sand);
    for (var x = 3; x < 17; x += 2) {
      rect(x.toDouble(), 15.5, 1, .5, white);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IslandPainter oldDelegate) => false;
}

/// One-pixel, two-step bob; progress remains owned by AnimatedPositioned.
class _BoatBob extends StatefulWidget {
  const _BoatBob({required this.child});
  final Widget child;
  @override
  State<_BoatBob> createState() => _BoatBobState();
}

class _BoatBobState extends State<_BoatBob>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _bob.stop();
      _bob.value = 0;
    } else if (!_bob.isAnimating) {
      _bob.repeat();
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _bob,
    child: widget.child,
    builder: (_, child) => Transform.translate(
      key: const ValueKey('boat-bob'),
      offset: Offset(0, _bob.value < .5 ? 0 : -1),
      child: child,
    ),
  );
}

/// Decorative water stays separate from the fixed artwork and boat progress.
class _WaterMotion extends StatefulWidget {
  const _WaterMotion();

  @override
  State<_WaterMotion> createState() => _WaterMotionState();
}

class _WaterMotionState extends State<_WaterMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
      _motion.value = 0;
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _motion,
    builder: (_, _) => CustomPaint(
      key: const ValueKey('journey-water'),
      painter: _WaterPainter(_motion.value),
    ),
  );
}

/// Pixel-style fish jump above slowly rolling, decorative waves.
class _WaterPainter extends CustomPainter {
  const _WaterPainter(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    // A 160×40 virtual grid keeps the waves and fish pixel-like while the
    // banner adapts to different tablet widths. The crop has sky above 42%.
    final sx = size.width / 160;
    final sy = size.height / 40;
    final waterline = 17.0;
    final waveStep = ((phase * 24 / 4.8 * 20).floor() % 20).toDouble();
    void pixel(
      double x,
      double y,
      Color color, {
      double width = 1,
      double height = 1,
    }) {
      canvas.drawRect(
        Rect.fromLTWH(x * sx, y * sy, width * sx, height * sy),
        Paint()..color = color,
      );
    }

    // Crests continue behind the island, which is painted in a later layer.
    for (final row in [
      (base: 20.0, amplitude: 1.0, offset: 0.0, color: const Color(0xffc5e4dc)),
      (base: 26.0, amplitude: 2.0, offset: 4.0, color: const Color(0xffc5e4dc)),
      (base: 32.0, amplitude: 1.0, offset: 8.0, color: const Color(0xff87cfc1)),
      (
        base: 38.0,
        amplitude: 1.0,
        offset: 12.0,
        color: const Color(0xff65b3a7),
      ),
    ]) {
      for (var x = 0; x < 160; x++) {
        final y =
            row.base +
            (row.amplitude *
                    math.sin(2 * math.pi * (x + waveStep + row.offset) / 20))
                .round();
        pixel(x.toDouble(), y, row.color, height: 2);
      }
    }
    void fish(double x, double y, Color color, double opacity) {
      final alpha = opacity.clamp(0.0, 1.0);
      final body = Paint()..color = color.withValues(alpha: alpha);
      final eye = Paint()
        ..color = const Color(0xfffff7e5).withValues(alpha: alpha);
      final fishPixel = math.min(size.height / 24, 3.0);
      canvas.save();
      canvas.translate(x * sx, y * sy);
      canvas.scale(fishPixel);
      const rows = ['..rr..', '.rrrr.', 'rrrrrr', '.rrrr.', '..rr..'];
      for (var row = 0; row < rows.length; row++) {
        for (var col = 0; col < rows[row].length; col++) {
          if (rows[row][col] == 'r') {
            canvas.drawRect(
              Rect.fromLTWH(col.toDouble(), row.toDouble(), 1, 1),
              body,
            );
          }
        }
      }
      canvas.drawRect(const Rect.fromLTWH(-1, 1, 1, 3), body);
      canvas.drawRect(const Rect.fromLTWH(4, 1, 1, 1), eye);
      canvas.restore();
    }

    // Stop fish before the island; the waves still span the entire sea.
    final dockLeft = _islandBounds(size).left;
    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(
        0,
        0,
        dockLeft.clamp(0.0, size.width).toDouble(),
        size.height,
      ),
    );
    // Two swimmers cross under the surface and fade near the edges. The
    // second starts halfway through its cycle, so both are visible over time.
    for (final swimmer in [
      (offset: 0.0, color: const Color(0xffc94c45), y: 26.0),
      (offset: 0.5, color: const Color(0xffed9b4b), y: 32.0),
    ]) {
      final cycle = (phase + swimmer.offset) % 1.0;
      final opacity = math.min(1.0, math.min(cycle / .06, (1 - cycle) / .08));
      final fishX = -8 + cycle * (dockLeft / sx - 1);
      final dive = ((cycle - .84) / .16).clamp(0.0, 1.0);
      fish(fishX, swimmer.y + dive * 8, swimmer.color, opacity);
    }
    // One fish travels forward in an arc, then disappears below the water.
    final jumpCycle = (phase + .18) % 1.0;
    if (jumpCycle < .30) {
      final t = jumpCycle / .30;
      final opacity = math.min(1.0, math.min(t / .2, (1 - t) / .2));
      final x = 48 + t * 20;
      final y = waterline + 3 - 12 * math.sin(math.pi * t);
      fish(x, y, const Color(0xffb91e60), opacity);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WaterPainter oldDelegate) =>
      phase != oldDelegate.phase;
}
