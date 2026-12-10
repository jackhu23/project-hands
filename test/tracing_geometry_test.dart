import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hands/tracing/path_geometry.dart';

void main() {
  test('distance projects onto segments, including their endpoints', () {
    expect(
      segmentDistance(const Offset(5, 3), Offset.zero, const Offset(10, 0)),
      3,
    );
    expect(
      segmentDistance(const Offset(-3, 4), Offset.zero, const Offset(10, 0)),
      5,
    );
  });

  test('templates reproduce the rendered geometry and fit tablet areas', () {
    for (final size in [
      const Size(976, 640),
      const Size(1232, 672),
      const Size(1318, 896),
    ]) {
      for (var level = 1; level <= 4; level++) {
        for (var number = 1; number <= 2; number++) {
          final path = TracePath.forTrial(level, number, size);
          final restored = TracePath.fromJson(path.toJson());
          expect(restored.points, path.points);
          expect(restored.width, path.width);
          expect(restored.centerline.getBounds(), path.centerline.getBounds());
          final bounds = path.centerline.getBounds().inflate(path.width / 2);
          expect(bounds.left, greaterThan(0));
          expect(bounds.top, greaterThan(0));
          expect(bounds.right, lessThan(size.width));
          expect(bounds.bottom, lessThan(size.height));
        }
      }
    }
  });

  test('corridor includes its boundary', () {
    final path = TracePath.forTrial(1, 1, const Size(1000, 600));
    final middle = Offset.lerp(path.start, path.end, .5)!;
    expect(path.contains(middle + Offset(0, path.width / 2)), isTrue);
    expect(path.contains(middle + Offset(0, path.width / 2 + 1)), isFalse);
  });
}
