import 'package:flutter/foundation.dart';

import '../database.dart';
import 'cloud_backend.dart';

/// Brings what the OT sets down into the local cache, and sends a newer
/// Patient photo up, the one thing both sides write (ADR 0003).
class CloudDownload {
  CloudDownload(this.database, this.backend);

  final HandsDatabase database;
  final CloudBackend backend;

  /// Whether the last refresh failed, which shows the offline note.
  final failed = ValueNotifier(false);

  /// Downloads the paired Patient's state into the cache, first uploading
  /// the tablet's photo if it changed after the cloud's. On failure the
  /// cache stays as it was.
  Future<void> refresh() async {
    final local = await database
        .select(database.patientProfiles)
        .getSingleOrNull();
    if (local == null) return;
    try {
      final state = await backend.patientState(local.patientId);
      final cloudAt = state.profile.photoChangedAt;
      if (local.photo case final photo?
          when local.photoChangedAt != null &&
              (cloudAt == null || local.photoChangedAt!.isAfter(cloudAt))) {
        await backend.setPatientPhoto(
          local.patientId,
          photo,
          local.photoChangedAt!,
        );
      }
      await database.cachePatientState(state);
      failed.value = false;
    } on CloudException {
      failed.value = true;
    }
  }
}
