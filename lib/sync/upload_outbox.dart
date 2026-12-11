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

  /// Whether the last upload failed for want of a connection; Home's
  /// offline note.
  final offline = ValueNotifier(false);

  Future<void>? _sending;
  StreamSubscription<void>? _queued;
  Timer? _retry;
  var _failures = 0;

  /// Uploads every queued run, oldest first. Throws the first failure,
  /// leaving that run and the ones after it queued.
  Future<void> send() =>
      _sending ??= _send().whenComplete(() => _sending = null);

  Future<void> _send() async {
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
      offline.value = false;
    } on CloudException catch (e) {
      offline.value = e.failure == CloudFailure.offline;
      rethrow;
    }
  }

  /// Keeps sending in the background: now, whenever a run is queued, and
  /// after a failure, with back-off.
  void start() {
    _queued ??= database
        .select(database.outbox)
        .watch()
        .listen((_) => sendNow());
  }

  /// Sends in the background now, as on return to the foreground, and starts
  /// the back-off over.
  void sendNow() {
    _failures = 0;
    unawaited(_sendInBackground());
  }

  // shortcut: no connectivity listener, so a returned connection is noticed
  // by the next retry, at most 2 minutes later; add connectivity_plus if
  // that's too slow.
  Future<void> _sendInBackground() async {
    _retry?.cancel();
    try {
      await send();
      _failures = 0;
    } on CloudException {
      final wait = Duration(seconds: min(5 << _failures++, 120));
      _retry?.cancel();
      _retry = Timer(wait, () => unawaited(_sendInBackground()));
    }
  }

  void stop() {
    _queued?.cancel();
    _queued = null;
    _retry?.cancel();
  }
}
