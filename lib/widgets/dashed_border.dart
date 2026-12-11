import 'package:flutter/material.dart';

import '../theme.dart';

/// A dashed rounded outline, for a placeholder or a drop zone.
class DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = HandsColors.borderStrong
      ..style = PaintingStyle.stroke
      ..strokeWidth = HandsSizes.dashedBorderW;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(HandsSizes.dashedBorderW / 2),
          const Radius.circular(HandsSizes.radiusCard),
        ),
      );
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += HandsSizes.dash * 2) {
        canvas.drawPath(metric.extractPath(d, d + HandsSizes.dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorder old) => false;
}
