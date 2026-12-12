import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../cloud/cloud_backend.dart';
import '../database.dart';

/// Sends the ended Exercise Runs waiting in the local outbox to the cloud
/// (ADR 0003). A run is queued in the same transaction that ends it, and
/// leaves the queue only once its upload succeeds, so a failed or killed
/// upload is simply tried again; the cloud ignores a run it already has.
class UploadOutbox {
  UploadOutbox(this.database, this.backend);

  final HandsDatabase database;
  final CloudBackend backend;

  /// Whether runs are waiting because the last send failed, offline or
  /// refused; Home's offline note, so a run stuck at the head shows too.
  final failed = ValueNotifier(false);

  /// Whether the last send found the session ended, as by a PIN reset on
  /// the web, which sends the tablet back to Pairing; cleared as a send
  /// starts.
  final sessionEnded = ValueNotifier(false);

  Future<void>? _sending;
  StreamSubscription<void>? _queued;
  Timer? _retry;
  var _failures = 0;
  var _stopped = false;

  /// Uploads every queued run, oldest first. Throws the first failure,
  /// leaving that run and the ones after it queued.
  Future<void> send() =>
      _sending ??= _send().whenComplete(() => _sending = null);

  Future<void> _send({bool again = false}) async {
    // Before the first await, so sendNow after Pairing clears it at once.
    sessionEnded.value = false;
    try {
      // Again until empty, so a run queued mid-way isn't left behind.
      for (var ids = await database.queuedRunIds(); ids.isNotEmpty;) {
        for (final id in ids) {
          final run = await database.recordedRun(id);
          if (run != null) await backend.uploadRun(run);
          await database.dequeueRun(id);
        }
        ids = await database.queuedRunIds();
      }
      failed.value = false;
    } on CloudException catch (e) {
      final ended = e.failure == CloudFailure.sessionEnded;
      // Refused on the session before Pairing again: send once more on the
      // new one rather than end it. Once, so a refusal that persists ends.
      if (ended && !again && await backend.pairedPatient() != null) {
        return _send(again: true);
      }
      failed.value = !ended;
      sessionEnded.value = ended;
      rethrow;
    }
  }

  /// Keeps sending in the background: now, whenever a run is queued, and
  /// after a failure to reach the cloud, with back-off. A refusal (the
  /// session ended, or a run denied) can't fix itself, so it waits for
  /// [sendNow] or the next launch.
  void start() {
    _stopped = false;
    _queued ??= database
        .select(database.outbox)
        .watch()
        .listen((_) => sendNow());
  }

  /// Sends in the background now, as on return to the foreground or after
  /// Pairing, and starts the back-off over.
  void sendNow() {
    if (_stopped) return;
    _failures = 0;
    unawaited(_sendInBackground());
  }

  /// How long to wait after [failures] failures in a row: 5 s, doubling up
  /// to 2 minutes.
  @visibleForTesting
  static Duration retryWait(int failures) =>
      Duration(seconds: min(5 << min(failures, 5), 120));

  // shortcut: no connectivity listener, so a returned connection is noticed
  // by the next retry, at most 2 minutes later; add connectivity_plus if
  // that's too slow.
  Future<void> _sendInBackground() async {
    _retry?.cancel();
    try {
      // Again while runs wait: one queued just as a send finished joined that
      // send without being picked up by it.
      do {
        await send();
      } while (!_stopped && await database.unsentRuns() > 0);
      _failures = 0;
    } on CloudException catch (e) {
      if (_stopped || e.failure != CloudFailure.offline) return;
      _retry?.cancel();
      _retry = Timer(
        retryWait(_failures++),
        () => unawaited(_sendInBackground()),
      );
    }
  }

  /// Stops sending in the background, a retry of a send under way included.
  void stop() {
    _stopped = true;
    _queued?.cancel();
    _queued = null;
    _retry?.cancel();
  }
}
