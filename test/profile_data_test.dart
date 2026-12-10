import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/database.dart';
import 'package:hands/models.dart';
import 'package:hands/profile/photo_source.dart';
import 'package:hands/profile/profile_data.dart';
import 'package:image/image.dart' as img;

import 'plan_rules_test.dart' show day, item, run, version;
import 'test_app.dart';

void main() {
  group('the last 7 days', () {
    // 2026-03-16 is a Monday; the Plan runs Mon-Fri from the 2nd.
    final weekdays = {1, 2, 3, 4, 5};
    final history = [
      version(day(2), [item()], weekdays: weekdays),
    ];
    final today = day(16, 10);

    test('are marked done, rest, missed and in progress, oldest first', () {
      final runs = [run(day(10, 9)), run(day(12, 9)), run(day(13, 9))];
      final strip = weekStrip(history, runs, today);

      expect(strip.map((d) => d.date.day), [10, 11, 12, 13, 14, 15, 16]);
      expect(strip.map((d) => d.mark), [
        DayMark.done, // Tue 10
        DayMark.missed, // Wed 11
        DayMark.done, // Thu 12
        DayMark.done, // Fri 13
        DayMark.rest, // Sat 14
        DayMark.rest, // Sun 15
        DayMark.today, // Mon 16, nothing done yet
      ]);
    });

    test('show today as done once its Plan is finished', () {
      final strip = weekStrip(history, [run(day(16, 9))], today);
      expect(strip.last.mark, DayMark.done);
    });

    test('are all rest days with no Plan', () {
      final strip = weekStrip(const [], const [], today);
      expect(strip.map((d) => d.mark).toSet(), {DayMark.rest});
    });
  });

  test('the profile stream gives null once the tablet is un-paired', () async {
    final db = HandsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await pairTablet(db);
    final seen = <PatientProfile?>[];
    final sub = db.watchProfile().listen(seen.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();

    await db.delete(db.patientProfiles).go();
    await pumpEventQueue();

    expect(seen.last, isNull);
  });

  group('the saved photo', () {
    test('replaces the cached one and reaches a watcher at once', () async {
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await pairTablet(db);
      final seen = <Uint8List?>[];
      final sub = db.watchProfile().listen((p) => seen.add(p?.photo));
      addTearDown(sub.cancel);
      await pumpEventQueue();

      await db.savePhoto(Uint8List.fromList([9, 9]));
      await pumpEventQueue();

      expect(seen.last, [9, 9]);
      final profile = (await db.cachedPatientState())!.profile;
      expect(profile.photo, [9, 9]);
      expect(profile.photoChangedAt, isNotNull);
      expect(profile.fullName, 'Evelyn Hart');
    });
  });

  test('a photo is centre-cropped to a 512 px square JPEG', () {
    // Only the middle square is white; the sides are black.
    final wide = img.Image(width: 2000, height: 1000);
    img.fill(wide, color: img.ColorRgb8(0, 0, 0));
    img.fillRect(
      wide,
      x1: 500,
      y1: 0,
      x2: 1499,
      y2: 999,
      color: img.ColorRgb8(255, 255, 255),
    );

    final out = img.decodeJpg(squareJpeg(img.encodePng(wide)))!;

    expect((out.width, out.height), (512, 512));
    expect(out.getPixel(5, 256).r, greaterThan(200));
  });

  test('a file that is not an image is rejected', () {
    expect(
      () => squareJpeg(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });
}
