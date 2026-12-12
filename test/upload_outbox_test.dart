import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/main.dart';
import 'package:hands/models.dart';
import 'package:hands/sync/upload_outbox.dart';
import 'package:hands/todays_plan.dart';

import 'database_test.dart' show openTestDatabase, playedSession;
import 'fake_cloud_backend_test.dart' show dana, endedRun, evelyn;
import 'pairing_test.dart' show endRun, enter, tapText;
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

  /// While set, uploads wait for it.
  Completer<void>? gate;

  /// Runs the cloud refuses, as it would one too large to store.
  final Set<String> refuse = {};

  @override
  Future<void> uploadRun(RecordedRun run) async {
    final call = ++uploadCalls;
    await gate?.future;
    if (refuse.contains(run.run.id)) {
      throw const CloudException(CloudFailure.denied);
    }
    if (failCall.contains(call)) {
      throw const CloudException(CloudFailure.offline);
    }
    await super.uploadRun(run);
    if (loseReplyTo.contains(call)) {
      throw const CloudException(CloudFailure.offline);
    }
  }
}

/// Stores [run] on the tablet as if recorded there.
Future<void> record(HandsDatabase db, RecordedRun run) async {
  await db.into(db.sessions).insert(run.session);
  await db.into(db.exerciseRuns).insert(run.run);
  for (final t in run.trials) {
    await db.into(db.trials).insert(t);
  }
  for (final a in run.actions) {
    await db.into(db.actions).insert(a);
  }
  for (final s in run.touchSamples) {
    await db.into(db.touchSamples).insert(s);
  }
  // As ending a run queues it for upload.
  if (run.run.outcome != null) {
    await db.into(db.outbox).insert(OutboxCompanion.insert(runId: run.run.id));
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
    // Stored as Pairing stores the Patient's history, not by ending it.
    await db.cacheRuns([endedRun('r1')]);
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
    expect(outbox.failed.value, isTrue);
    expect(cloud.uploads, isEmpty);

    cloud.offline = false;
    await tester.pump(const Duration(minutes: 1));

    expect(cloud.uploads.map((r) => r.run.id), ['r1']);
    expect(outbox.failed.value, isFalse);
    expect(await db.unsentRuns(), 0);
  });

  test('the wait between retries grows to 2 minutes and stays there', () {
    expect(UploadOutbox.retryWait(0), const Duration(seconds: 5));
    expect(UploadOutbox.retryWait(1), const Duration(seconds: 10));
    expect(UploadOutbox.retryWait(5), const Duration(minutes: 2));
    expect(UploadOutbox.retryWait(100), const Duration(minutes: 2));
  });

  testWidgets('a refusal is not retried in the background until sendNow', (
    tester,
  ) async {
    final db = openTestDatabase();
    await pairTablet(db);
    // The OT ended this tablet's session.
    final cloud = _Cloud()..pairedPatientId = null;
    final outbox = UploadOutbox(db, cloud)..start();
    addTearDown(outbox.stop);

    await record(db, endedRun('r1'));
    await tester.pump();
    await tester.pump(const Duration(hours: 1));
    expect(cloud.uploadCalls, 1);
    expect(outbox.sessionEnded.value, isTrue);
    expect(outbox.failed.value, isFalse);
    expect(await db.unsentRuns(), 1);

    // Paired again.
    cloud.pairedPatientId = 'P-001';
    outbox.sendNow();
    await tester.pump();

    expect(cloud.uploads.map((r) => r.run.id), ['r1']);
  });

  testWidgets('stop also stops the retry of a send under way', (tester) async {
    final db = openTestDatabase();
    await pairTablet(db);
    final cloud = _Cloud()
      ..offline = true
      ..gate = Completer();
    final outbox = UploadOutbox(db, cloud)..start();

    await record(db, endedRun('r1'));
    await tester.pump();
    expect(cloud.uploadCalls, 1);
    outbox.stop();
    cloud.gate!.complete();
    await tester.pump();
    await record(db, endedRun('r2', start: DateTime(2026, 12, 8, 10)));
    await tester.pump(const Duration(hours: 1));

    expect(cloud.uploadCalls, 1);
    expect(await db.unsentRuns(), 2);
  });

  group('Home\'s offline note', () {
    void tabletSize(WidgetTester tester) {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Future<void> expectNoteWhileOffline(
      WidgetTester tester,
      HandsDatabase db,
      _Cloud cloud,
    ) async {
      expect(find.byType(OfflineNote), findsNothing);
      cloud.offline = true;
      await endRun(db);
      await tester.pump();
      await tester.pump();
      expect(find.byType(OfflineNote), findsOneWidget);

      cloud.offline = false;
      await tester.pump(UploadOutbox.retryWait(0));
      await tester.pump();
      expect(find.byType(OfflineNote), findsNothing);
      expect(cloud.uploads, hasLength(1));
    }

    testWidgets('shows while an ended run can\'t be sent, from launch', (
      tester,
    ) async {
      tabletSize(tester);
      final db = openTestDatabase();
      await pairTablet(db);
      final cloud = _Cloud();
      final outbox = UploadOutbox(db, cloud)..start();
      addTearDown(outbox.stop);
      await tester.pumpWidget(await HandsApp.launch(db, cloud, outbox: outbox));
      await tester.pump();

      await expectNoteWhileOffline(tester, db, cloud);
    });

    testWidgets('shows while a refused run holds up the queue, until sendNow '
        'sends everything', (tester) async {
      tabletSize(tester);
      final db = openTestDatabase();
      await pairTablet(db);
      await record(db, endedRun('r1'));
      await record(db, endedRun('r2', start: DateTime(2026, 12, 8, 10)));
      final cloud = _Cloud()..refuse.add('r1');
      final outbox = UploadOutbox(db, cloud)..start();
      addTearDown(outbox.stop);
      await tester.pumpWidget(await HandsApp.launch(db, cloud, outbox: outbox));
      await tester.pump();
      await tester.pump(const Duration(hours: 1));

      expect(cloud.uploadCalls, 1);
      expect(cloud.uploads, isEmpty);
      expect(await db.unsentRuns(), 2);
      expect(find.byType(OfflineNote), findsOneWidget);

      cloud.refuse.clear();
      outbox.sendNow();
      await tester.pump();
      await tester.pump();

      expect(cloud.uploads.map((r) => r.run.id), ['r1', 'r2']);
      expect(find.byType(OfflineNote), findsNothing);
    });

    testWidgets('shows while the download fails, from launch', (tester) async {
      tabletSize(tester);
      final db = openTestDatabase();
      await pairTablet(db);
      final cloud = _Cloud()..offline = true;
      final outbox = UploadOutbox(db, cloud)..start();
      addTearDown(outbox.stop);
      await tester.pumpWidget(await HandsApp.launch(db, cloud, outbox: outbox));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(OfflineNote), findsOneWidget);
    });

    testWidgets('shows on a Home reached by Pairing', (tester) async {
      tabletSize(tester);
      final db = openTestDatabase();
      final cloud = _Cloud()..pairedPatientId = null;
      final outbox = UploadOutbox(db, cloud)..start();
      addTearDown(outbox.stop);
      await tester.pumpWidget(await HandsApp.launch(db, cloud, outbox: outbox));
      await tester.pump();

      await enter(tester, '1', '482913');
      await tapText(tester, 'Continue');
      await tapText(tester, 'Pair');
      await tester.pump(const Duration(seconds: 2));
      expect(find.text("Today's plan"), findsOneWidget);

      await expectNoteWhileOffline(tester, db, cloud);
    });
  });

  group('A session the OT ended', () {
    const message = 'This tablet was un-paired by your therapist';

    Future<(HandsDatabase, _Cloud)> launchOnHome(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = openTestDatabase();
      await pairTablet(db);
      final cloud = _Cloud();
      final outbox = UploadOutbox(db, cloud)..start();
      addTearDown(outbox.stop);
      await tester.pumpWidget(await HandsApp.launch(db, cloud, outbox: outbox));
      await tester.pump();
      await tester.pump();
      expect(find.text("Today's plan"), findsOneWidget);
      return (db, cloud);
    }

    testWidgets('sends Home to Pairing when a refresh finds it', (
      tester,
    ) async {
      final (_, cloud) = await launchOnHome(tester);

      // The OT reset the setup PIN.
      cloud.pairedPatientId = null;
      await tester.fling(find.text("Today's plan"), const Offset(0, 300), 1000);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(message), findsOneWidget);
      expect(find.byType(OfflineNote), findsNothing);
    });

    testWidgets('sends Home to Pairing when an upload finds it, and Home '
        'stays once paired again', (tester) async {
      final (db, cloud) = await launchOnHome(tester);

      cloud.pairedPatientId = null;
      await endRun(db);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(message), findsOneWidget);
      expect(find.textContaining("1 run hasn't been sent yet"), findsOneWidget);

      await enter(tester, '1', '482913');
      await tapText(tester, 'Continue');
      await tapText(tester, 'Pair');
      await tester.pump(const Duration(seconds: 2));

      expect(find.text("Today's plan"), findsOneWidget);
      expect(cloud.uploads, hasLength(1));
    });
  });
}
