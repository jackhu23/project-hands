import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/models.dart';
import 'package:hands/sync/upload_outbox.dart';

import 'database_test.dart' show openTestDatabase, playedSession;
import 'fake_cloud_backend_test.dart' show dana, endedRun, evelyn;
import 'pairing_test.dart' show record;
import 'test_app.dart';

/// A fake paired to P-001 that can fail chosen uploads.
class _Cloud extends FakeCloudBackend {
  _Cloud() : super(ot: dana, otPassword: 'demo-password') {
    patientsById['P-001'] = FakePatient(evelyn, setupPin: '482913');
    pairedPatientId = 'P-001';
  }

  /// Upload calls (counting from 1) that store the run, then lose the reply.
  final Set<int> loseReplyTo = {};

  /// Upload calls (counting from 1) that fail before storing anything.
  final Set<int> failCall = {};
  var uploadCalls = 0;

  @override
  Future<void> uploadRun(RecordedRun run) async {
    final call = ++uploadCalls;
    if (failCall.contains(call)) {
      throw const CloudException(CloudFailure.offline);
    }
    await super.uploadRun(run);
    if (loseReplyTo.contains(call)) {
      throw const CloudException(CloudFailure.offline);
    }
  }
}

Matcher get _offline => throwsA(
  isA<CloudException>().having(
    (e) => e.failure,
    'failure',
    CloudFailure.offline,
  ),
);

void main() {
  test('an ended run is uploaded with everything recorded in it', () async {
    final db = openTestDatabase();
    await pairTablet(db);
    final run = endedRun('r1');
    await record(db, run);
    final cloud = _Cloud();

    await UploadOutbox(db, cloud).send();

    final sent = cloud.uploads.single;
    expect(sent.session, run.session);
    expect(sent.run, run.run);
    expect(sent.trials, run.trials);
    expect(sent.actions, run.actions);
    expect(sent.touchSamples, run.touchSamples);
    expect(await db.unsentRuns(), 0);
  });

  test('a run in progress is never uploaded, and is once it ends', () async {
    final db = openTestDatabase();
    final session = playedSession(await pairTablet(db));
    await db.saveSession(session);
    final cloud = _Cloud();
    final outbox = UploadOutbox(db, cloud);

    await outbox.send();
    expect(cloud.uploads, isEmpty);
    expect(await db.unsentRuns(), 0);

    session.stop();
    await db.saveSession(session);
    expect(await db.unsentRuns(), 1);
    await outbox.send();
    await outbox.send();

    final sent = cloud.uploads.single;
    expect(sent.run.id, session.exerciseRun.id);
    expect(sent.run.outcome, RunOutcome.stopped);
    expect(sent.trials, hasLength(2));
    expect(await db.unsentRuns(), 0);
  });

  test('an ended run reaches the cloud exactly once after a failed attempt '
      'and a retry', () async {
    final db = openTestDatabase();
    await pairTablet(db);
    await record(db, endedRun('r1'));
    // Stored, but the reply never came back, so the tablet retries.
    final cloud = _Cloud()..loseReplyTo.add(1);
    final outbox = UploadOutbox(db, cloud);

    await expectLater(outbox.send(), _offline);
    expect(await db.unsentRuns(), 1);
    await outbox.send();

    expect(cloud.uploadCalls, 2);
    expect(cloud.uploads.map((r) => r.run.id), ['r1']);
    expect(await db.unsentRuns(), 0);
  });

  test(
    'an abandoned run is closed as stopped and uploaded on next launch',
    () async {
      final db = openTestDatabase();
      final session = playedSession(await pairTablet(db));
      await db.saveSession(session);
      final cloud = _Cloud();

      await db.launch();
      await UploadOutbox(db, cloud).send();

      final sent = cloud.uploads.single;
      expect(sent.run.id, session.exerciseRun.id);
      expect(sent.run.outcome, RunOutcome.stopped);
      expect(sent.run.endedAt, session.exerciseRun.trials.last.presentedAt);
    },
  );

  test('killing the app mid-upload loses nothing', () async {
    final dir = Directory.systemTemp.createTempSync('hands-outbox');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/hands.sqlite');
    var db = HandsDatabase(NativeDatabase(file));
    await pairTablet(db);
    await record(db, endedRun('r1'));
    await record(db, endedRun('r2', start: DateTime(2026, 12, 8, 10)));
    final cloud = _Cloud()..failCall.add(2);

    await expectLater(UploadOutbox(db, cloud).send(), _offline);
    expect(cloud.uploads.map((r) => r.run.id), ['r1']);
    await db.close();

    db = HandsDatabase(NativeDatabase(file));
    addTearDown(db.close);
    await db.launch();
    expect(await db.unsentRuns(), 1);
    await UploadOutbox(db, cloud).send();

    expect(cloud.uploads.map((r) => r.run.id), ['r1', 'r2']);
    expect(await db.unsentRuns(), 0);
  });

  test('a run downloaded from the cloud is never queued', () async {
    final db = openTestDatabase();
    await pairTablet(db);
    // Stored as caching the Patient's history stores it, not by ending it.
    final run = endedRun('r1');
    await db.batch((b) {
      b.insertAll(db.sessions, [run.session]);
      b.insertAll(db.exerciseRuns, [run.run]);
      b.insertAll(db.trials, run.trials);
      b.insertAll(db.actions, run.actions);
      b.insertAll(db.touchSamples, run.touchSamples);
    });
    final cloud = _Cloud();

    await db.launch();
    await UploadOutbox(db, cloud).send();

    expect(await db.unsentRuns(), 0);
    expect(cloud.uploadCalls, 0);
  });

  test('"Clear all data" sends nothing to the cloud', () async {
    final db = openTestDatabase();
    await pairTablet(db);
    await record(db, endedRun('r1'));
    final cloud = _Cloud();

    await db.clearAll();
    await UploadOutbox(db, cloud).send();

    expect(cloud.uploadCalls, 0);
    expect(await db.unsentRuns(), 0);
  });

  testWidgets('in the background, a queued run is sent, and retried with '
      'back-off while offline', (tester) async {
    final db = openTestDatabase();
    await pairTablet(db);
    final cloud = _Cloud()..offline = true;
    final outbox = UploadOutbox(db, cloud)..start();
    addTearDown(outbox.stop);

    await record(db, endedRun('r1'));
    await tester.pump();
    expect(outbox.offline.value, isTrue);
    expect(cloud.uploads, isEmpty);

    cloud.offline = false;
    await tester.pump(const Duration(minutes: 1));

    expect(cloud.uploads.map((r) => r.run.id), ['r1']);
    expect(outbox.offline.value, isFalse);
    expect(await db.unsentRuns(), 0);
  });
}
