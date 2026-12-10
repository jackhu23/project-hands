import 'dart:collection';

import 'package:flutter/material.dart';

import '../theme.dart';
import 'path_geometry.dart';
import 'session.dart';

class TracingPainter extends CustomPainter {
  TracingPainter({
    required this.path,
    required this.area,
    this.traces,
    this.reentry,
    this.guide,
    super.repaint,
  });

  final TracePath path;
  final Size area;
  final Iterable<List<TraceSample>> Function()? traces;
  final Offset? Function()? reentry;
  final Offset? guide;
  final _ink = HashMap<List<TraceSample>, _TraceInk>.identity();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / area.width, size.height / area.height);
    final line = path.centerline;
    canvas.drawPath(line, _stroke(HandsColors.tealTint, path.width));
    canvas.drawPath(line, _stroke(HandsColors.borderStrong, 2));
    for (final samples in traces?.call() ?? const <List<TraceSample>>[]) {
      if (samples.isEmpty) continue;
      final ink = _ink.putIfAbsent(samples, _TraceInk.new)
        ..update(path, samples);
      canvas.drawPath(ink.onTrack, _stroke(HandsColors.tealDeep, 5));
      canvas.drawPath(ink.offTrack, _stroke(HandsColors.coral, 4));
      canvas.drawCircle(
        samples.first.position,
        5,
        _stroke(HandsColors.tealDeep, 2),
      );
      for (final exit in ink.exits) {
        canvas.drawCircle(exit, 6, _stroke(HandsColors.inkMuted, 2));
      }
    }

    _marker(canvas, path.start, 'Start', circle: true);
    _marker(canvas, path.end, 'Finish', circle: false);
    if (reentry?.call() case final p?) {
      canvas.drawCircle(p, 14, _stroke(HandsColors.tealDeep, 2));
    }
    if (guide case final p?) {
      canvas.drawCircle(p, 10, Paint()..color = HandsColors.white);
      canvas.drawCircle(
        p,
        10,
        _stroke(path.contains(p) ? HandsColors.tealDeep : HandsColors.coral, 4),
      );
    }
    canvas.restore();
  }

  void _marker(Canvas canvas, Offset at, String label, {required bool circle}) {
    final fill = Paint()..color = HandsColors.tealDeep;
    final radius = path.endpointRadius / 2;
    canvas.drawCircle(at, path.endpointRadius, _stroke(HandsColors.tealMid, 2));
    if (circle) {
      canvas.drawCircle(at, radius, fill);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCircle(center: at, radius: radius),
          const Radius.circular(3),
        ),
        fill,
      );
    }
    final caption = TextPainter(
      text: TextSpan(text: label, style: HandsText.buttonSmall),
      textDirection: TextDirection.ltr,
    )..layout();
    caption.paint(
      canvas,
      at + Offset(-caption.width / 2, path.endpointRadius + 4),
    );
    caption.dispose();
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..strokeWidth = width
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(TracingPainter oldDelegate) => true;
}

class _TraceInk {
  final onTrack = Path(), offTrack = Path();
  final exits = <Offset>[];
  var _count = 0;
  var _inside = false;

  void update(TracePath path, List<TraceSample> samples) {
    for (; _count < samples.length; _count++) {
      final point = samples[_count].position;
      final inside = path.contains(point);
      if (_count > 0) {
        final previous = samples[_count - 1].position;
        (inside ? onTrack : offTrack)
          ..moveTo(previous.dx, previous.dy)
          ..lineTo(point.dx, point.dy);
        if (!inside && _inside) exits.add(point);
      }
      _inside = inside;
    }
  }
}
