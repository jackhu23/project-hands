import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_download.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/profile/photo_source.dart';
import 'package:hands/profile/profile_data.dart';
import 'package:hands/profile/profile_screen.dart';
import 'package:hands/theme.dart';

import 'cloud_download_test.dart' show evelynFake;
import 'tablet_sizes.dart';
import 'test_app.dart';

/// A camera and gallery that hand back what the test says.
class FakePhotos implements PhotoSource {
  Uint8List? taken, chosen;
  bool cameraOff = false;
  bool broken = false;

  /// When set, the camera waits for the test to finish it.
  Completer<Uint8List?>? gate;

  @override
  Future<Uint8List?> takePhoto() async {
    if (cameraOff) throw const CameraDenied();
    if (gate != null) return gate!.future;
    if (broken) throw const FormatException('Not an image');
    return taken;
  }

  @override
  Future<Uint8List?> chooseFromGallery() async {
    if (broken) throw const FormatException('Not an image');
    return chosen;
  }
}

/// A widget test that closes the screen at its end, so drift's stream
/// clean-up timer fires before the pending-timer check.
void profileTest(String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    });

Finder photoOf(List<int> bytes) => find.byWidgetPredicate(
  (w) =>
      w is Image &&
      w.image is MemoryImage &&
      (w.image as MemoryImage).bytes.toString() == bytes.toString(),
);

Future<HandsDatabase> pumpProfile(
  WidgetTester tester, [
  FakePhotos? photos,
  Size size = const Size(1280, 800),
]) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = HandsDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await pairTablet(db);
  await pumpProfileOn(tester, db, photos);
  return db;
}

void main() {
  profileTest('shows the Patient their details', (tester) async {
    await pumpProfile(tester);

    expect(find.text('MY PROFILE'), findsOneWidget);
    expect(find.text('Evelyn Hart'), findsOneWidget);
    expect(find.text('P-001'), findsOneWidget);
    // The date sits in the same field as its STARTED label.
    final started = find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_Field',
    );
    expect(
      find.descendant(
        of: find.ancestor(of: find.text('STARTED'), matching: started),
        matching: find.text('Oct 2, 2026'),
      ),
      findsOneWidget,
    );
    expect(find.text('STARTED'), findsOneWidget);
    expect(find.text('Birthday: March 14'), findsOneWidget);
    expect(find.text('Your therapist sees this photo too.'), findsOneWidget);
    expect(photoOf([1, 2, 3]), findsOneWidget);
  });

  profileTest('shows initials when there is no photo', (tester) async {
    final db = await pumpProfile(tester);
    await db
        .update(db.patientProfiles)
        .write(const PatientProfilesCompanion(photo: Value(null)));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('EH'), findsOneWidget);
  });

  profileTest('shows the Streak and a strip of the last 7 days', (
    tester,
  ) async {
    await pumpProfile(tester);

    // The synthetic Plan runs every day and nothing is done yet.
    expect(find.text('0-day streak'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^(Done|Missed|Rest day|Today)')),
      findsNWidgets(7),
    );
  });

  profileTest('counts a finished Plan day in the Streak', (tester) async {
    final db = await pumpProfile(tester);
    final start = DateTime.now().copyWith(hour: 0, minute: 0, second: 1);
    await db
        .into(db.sessions)
        .insert(SessionRow(id: 's', patientId: 'P-001', startedAt: start));
    var n = 0;
    // Every item of the synthetic Plan: Level 2 x20 twice, Level 3 x10.
    for (final (level, trials) in [(2, 20), (2, 20), (3, 10)]) {
      await db
          .into(db.exerciseRuns)
          .insert(
            ExerciseRunRow(
              id: 'r${n++}',
              sessionId: 's',
              exercise: 'Balloon Touch',
              difficultyLevel: level,
              balloonCount: trials,
              areaWidth: 1000,
              areaHeight: 600,
              startedAt: start.add(Duration(minutes: n)),
              outcome: RunOutcome.completed,
            ),
          );
    }
    await tester.pumpWidget(const SizedBox());
    await pumpProfileOn(tester, db);

    expect(find.text('1-day streak'), findsOneWidget);
    expect(
      find.text('Every plan finished for 1 plan day in a row.'),
      findsOneWidget,
    );
  });

  group('Change photo', () {
    profileTest('offers camera, gallery and Cancel', (tester) async {
      await pumpProfile(tester);
      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();

      expect(find.text('Change your photo'), findsOneWidget);
      expect(find.text('Take a photo'), findsOneWidget);
      expect(find.text('Choose from gallery'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    profileTest(
      'a taken photo shows at once and reaches every screen watching the profile',
      (tester) async {
        final photos = FakePhotos()..taken = Uint8List.fromList([7, 7, 7]);
        final db = await pumpProfile(tester, photos);
        // What any other screen, such as the Home chip, listens to.
        final chip = <Uint8List?>[];
        final sub = db.watchProfile().listen((p) => chip.add(p?.photo));
        addTearDown(sub.cancel);

        await tester.tap(find.text('Change photo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Take a photo'));
        await tester.pumpAndSettle();

        expect(find.text('Change your photo'), findsNothing);
        expect(photoOf([7, 7, 7]), findsOneWidget);
        expect(chip.last, [7, 7, 7]);
      },
    );

    profileTest('a new photo reaches the cloud', (tester) async {
      final photos = FakePhotos()..taken = Uint8List.fromList([7, 7, 7]);
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = HandsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await pairTablet(db);
      final fake = evelynFake();
      final download = CloudDownload(db, fake);
      await pumpProfileOn(tester, db, photos, download.refresh);

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take a photo'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }

      expect(fake.patientsById['P-001']!.profile.photo, [7, 7, 7]);
    });

    profileTest('a gallery photo replaces the old one', (tester) async {
      final photos = FakePhotos()..chosen = Uint8List.fromList([5, 5]);
      await pumpProfile(tester, photos);

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      expect(photoOf([5, 5]), findsOneWidget);
      expect(photoOf([1, 2, 3]), findsNothing);
    });

    profileTest('backing out of the picker keeps the photo', (tester) async {
      await pumpProfile(tester);

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      expect(photoOf([1, 2, 3]), findsOneWidget);
    });

    profileTest('Cancel closes the sheet and keeps the photo', (tester) async {
      await pumpProfile(tester);

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Change your photo'), findsNothing);
      expect(photoOf([1, 2, 3]), findsOneWidget);
    });

    profileTest('says so when the camera is turned off', (tester) async {
      final photos = FakePhotos()..cameraOff = true;
      await pumpProfile(tester, photos);

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take a photo'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Camera is turned off for HANDS. You can choose from gallery instead.',
        ),
        findsOneWidget,
      );
      expect(photoOf([1, 2, 3]), findsOneWidget);
    });

    profileTest('ignores a second tap while a photo is being taken', (
      tester,
    ) async {
      final photos = FakePhotos()..gate = Completer();
      await pumpProfile(tester, photos);
      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take a photo'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      expect(find.text('Change your photo'), findsNothing);

      photos.gate!.complete(Uint8List.fromList([9, 9]));
      await tester.pumpAndSettle();
      expect(photoOf([9, 9]), findsOneWidget);
    });

    profileTest('says so when the photo cannot be read', (tester) async {
      final photos = FakePhotos()..broken = true;
      await pumpProfile(tester, photos);

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      expect(find.textContaining("couldn't use that photo"), findsOneWidget);
      expect(photoOf([1, 2, 3]), findsOneWidget);
    });
  });

  profileTest('Un-pair this tablet opens the Un-pair dialog', (tester) async {
    await pumpProfile(tester);

    await tester.tap(find.bySemanticsLabel('Un-pair this tablet, for your OT'));
    await tester.pumpAndSettle();

    expect(find.text('Un-pair this tablet?'), findsOneWidget);
  });

  profileTest('keeps targets large and labelled', (tester) async {
    await pumpProfile(tester);

    expect(
      tester.getSize(find.bySemanticsLabel('Change photo')).height,
      greaterThanOrEqualTo(72),
    );
    expect(
      tester
          .getSize(find.bySemanticsLabel('Un-pair this tablet, for your OT'))
          .height,
      greaterThanOrEqualTo(56),
    );
    expect(find.bySemanticsLabel('Profile photo'), findsOneWidget);

    await tester.tap(find.text('Change photo'));
    await tester.pumpAndSettle();
    for (final label in ['Take a photo', 'Choose from gallery', 'Cancel']) {
      expect(
        tester.getSize(find.bySemanticsLabel(label)).height,
        greaterThanOrEqualTo(56),
        reason: label,
      );
    }
  });

  profileTest('fits every tablet size', (tester) async {
    await expectFitsTablets(tester, () => pumpProfile(tester));
  });

  profileTest('the sheet fits every tablet size', (tester) async {
    await expectFitsTablets(tester, () async {
      await pumpProfile(tester);
      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
    });
  });
}

/// Opens the profile on [db].
Future<void> pumpProfileOn(
  WidgetTester tester,
  HandsDatabase db, [
  FakePhotos? photos,
  Future<void> Function()? onPhotoChanged,
]) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: handsTheme,
      home: ProfileScreen(
        database: db,
        backend: FakeCloudBackend(ot: evelynState().ot, otPassword: 'pw'),
        photos: photos ?? FakePhotos(),
        onPhotoChanged: onPhotoChanged,
      ),
    ),
  );
  // The profile stream, then the Streak, read the database for real, which
  // fake time cannot wait for.
  for (var i = 0; i < 2; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(seconds: 1));
  }
}
