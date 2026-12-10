import 'dart:math' as math;
import 'dart:ui';

/// Provisional logical-pixel widths. Centers are inset to leave room for the
/// largest corridor, even on the smallest supported tablet.
const corridorWidths = [80.0, 68.0, 54.0, 42.0];
const checkpointSpacing = 24.0;
const markerRadius = 20.0;
const checkpointRadius = 15.0;
const resumeRadius = 26.0;
const pathVersion = 1;

// Cubic control points in normalized coordinates. The second variant reverses
// direction (and switches axis at Level 1).
const _curves = [
  [Offset(.12, .50), Offset(.88, .50)],
  [Offset(.12, .65), Offset(.35, .04), Offset(.65, .04), Offset(.88, .65)],
  [
    Offset(.12, .65),
    Offset(.24, .05),
    Offset(.39, .05),
    Offset(.50, .50),
    Offset(.61, .95),
    Offset(.76, .95),
    Offset(.88, .35),
  ],
  [
    Offset(.10, .25),
    Offset(.22, .10),
    Offset(.23, .85),
    Offset(.37, .80),
    Offset(.51, .75),
    Offset(.49, .12),
    Offset(.63, .18),
    Offset(.77, .24),
    Offset(.76, .88),
    Offset(.90, .72),
  ],
];

double segmentDistance(Offset point, Offset a, Offset b) {
  final ab = b - a;
  if (ab == Offset.zero) return (point - a).distance;
  final ap = point - a;
  final t = ((ap.dx * ab.dx + ap.dy * ab.dy) / ab.distanceSquared).clamp(
    0.0,
    1.0,
  );
  return (ap - ab * t).distance;
}

class TracePath {
  TracePath({
    required this.id,
    required this.version,
    required List<Offset> points,
    required this.width,
    required this.spacing,
    required this.checkRadius,
    required this.endpointRadius,
    required this.reentryRadius,
  }) : points = List.unmodifiable(points);

  factory TracePath.forTrial(int level, int number, Size area) {
    final reverse = number.isEven;
    final controls = _curves[level - 1];
    final normalized = <Offset>[controls.first];
    if (level == 1) {
      normalized.add(controls.last);
      if (reverse) {
        normalized[0] = const Offset(.5, .13);
        normalized[1] = const Offset(.5, .87);
      }
    } else {
      for (var i = 0; i + 3 < controls.length; i += 3) {
        for (var step = 1; step <= 24; step++) {
          final t = step / 24;
          final s = 1 - t;
          normalized.add(
            controls[i] * (s * s * s) +
                controls[i + 1] * (3 * s * s * t) +
                controls[i + 2] * (3 * s * t * t) +
                controls[i + 3] * (t * t * t),
          );
        }
      }
    }
    final width = corridorWidths[level - 1];
    final inset = width / 2 + 12;
    final ordered = reverse ? normalized.reversed : normalized;
    return TracePath(
      id: 'level-$level-${reverse ? 2 : 1}',
      version: pathVersion,
      points: [
        for (final p in ordered)
          Offset(
            inset + p.dx * (area.width - 2 * inset),
            inset + p.dy * (area.height - 2 * inset),
          ),
      ],
      width: width,
      spacing: checkpointSpacing,
      checkRadius: checkpointRadius,
      endpointRadius: markerRadius,
      reentryRadius: resumeRadius,
    );
  }

  final String id;
  final int version;
  final List<Offset> points;
  final double width, spacing, checkRadius, endpointRadius, reentryRadius;

  Offset get start => points.first;
  Offset get end => points.last;
  late final Path centerline = Path()..addPolygon(points, false);
  late final checkpoints = _checkpoints();

  double distance(Offset p) {
    var nearest = double.infinity;
    for (var i = 1; i < points.length; i++) {
      nearest = math.min(nearest, segmentDistance(p, points[i - 1], points[i]));
    }
    return nearest;
  }

  bool contains(Offset p) => distance(p) <= width / 2;

  /// A local cross-section across the corridor lets a Patient make progress
  /// even when their touch stays near its edge.
  bool reachesCheckpoint(int index, Offset p) {
    final delta = p - checkpoints[index];
    final direction = checkpoints[index + 1] - checkpoints[index - 1];
    final tangent = direction / direction.distance;
    final along = delta.dx * tangent.dx + delta.dy * tangent.dy;
    final across = delta.dx * tangent.dy - delta.dy * tangent.dx;
    return along.abs() <= checkRadius &&
        across.abs() <= width / 2 &&
        contains(p);
  }

  List<Offset> _checkpoints() {
    final distances = <double>[0];
    for (var i = 1; i < points.length; i++) {
      distances.add(distances.last + (points[i] - points[i - 1]).distance);
    }
    final count = math.max(1, (distances.last / spacing).round());
    var segment = 1;
    final result = <Offset>[start];
    for (var i = 1; i < count; i++) {
      final distance = distances.last * i / count;
      while (distances[segment] < distance) {
        segment++;
      }
      final fraction =
          (distance - distances[segment - 1]) /
          (distances[segment] - distances[segment - 1]);
      result.add(Offset.lerp(points[segment - 1], points[segment], fraction)!);
    }
    return [...result, end];
  }

  Map<String, Object> toJson() => {
    'id': id,
    'version': version,
    'points': [
      for (final p in points) [p.dx, p.dy],
    ],
    'width': width,
    'spacing': spacing,
    'checkRadius': checkRadius,
    'endpointRadius': endpointRadius,
    'reentryRadius': reentryRadius,
  };

  factory TracePath.fromJson(Map<String, dynamic> json) => TracePath(
    id: json['id'] as String,
    version: json['version'] as int,
    points: [
      for (final p in (json['points'] as List).cast<List<dynamic>>())
        Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()),
    ],
    width: (json['width'] as num).toDouble(),
    spacing: (json['spacing'] as num).toDouble(),
    checkRadius: (json['checkRadius'] as num).toDouble(),
    endpointRadius: (json['endpointRadius'] as num).toDouble(),
    reentryRadius: (json['reentryRadius'] as num).toDouble(),
  );
}
