import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../database.dart';
import 'cloud_backend.dart';

/// Brings what the OT sets down into the local cache, and sends a newer
/// Patient photo up, the one thing both sides write (ADR 0003). One
/// instance serves Home and the screens it opens.
class CloudDownload {
  CloudDownload(this.database, this.backend);

  final HandsDatabase database;
  final CloudBackend backend;

  /// Whether the last refresh failed, which shows the offline note.
  final failed = ValueNotifier(false);

  /// Whether a refresh found the session ended, as by a PIN reset on the
  /// web, which sends the tablet back to Pairing.
  final sessionEnded = ValueNotifier(false);

  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;

  /// Downloads the paired Patient's state into the cache, first uploading
  /// the tablet's photo if it changed after the cloud's. On failure the
  /// cache stays as it was. A call while one runs waits for it, then for
  /// one more run, so what changed meanwhile isn't missed.
  Future<void> refresh() {
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = () async {
      try {
        do {
          _again = false;
          await _refreshOnce();
        } while (_again && !_disposed);
      } finally {
        // Cleared before the Future completes, so no later call is lost.
        _running = null;
      }
    }();
  }

  Future<void> _refreshOnce() async {
    try {
      final local = await database
          .select(database.patientProfiles)
          .getSingleOrNull();
      if (local == null) return;
      final id = local.patientId;
      var state = await backend.patientState(id);
      final cloudAt = state.profile.photoChangedAt;
      final localAt = local.photoChangedAt;
      if (local.photo case final photo?
          when localAt != null &&
              (cloudAt == null || localAt.isAfter(cloudAt))) {
        await backend.setPatientPhoto(id, photo, localAt);
        // The cloud may store an earlier date than a fast tablet clock's;
        // take its date, so both sides compare server time from now on.
        state = await backend.patientState(id);
        await (database.update(database.patientProfiles)..where(
              (p) => p.patientId.equals(id) & p.photoChangedAt.equals(localAt),
            ))
            .write(
              PatientProfilesCompanion(
                photoChangedAt: Value(state.profile.photoChangedAt),
              ),
            );
      }
      await database.cachePatientState(state, onlyIfHeld: true);
      _report(false);
    } on CloudException catch (e) {
      if (e.failure == CloudFailure.sessionEnded) {
        if (!_disposed) sessionEnded.value = true;
      } else {
        _report(true);
      }
    } catch (e, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: e,
          stack: stack,
          library: 'cloud download',
        ),
      );
    }
  }

  void _report(bool failure) {
    if (!_disposed) failed.value = failure;
  }

  void dispose() {
    _disposed = true;
    failed.dispose();
    sessionEnded.dispose();
  }
}
