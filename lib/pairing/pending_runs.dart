import '../cloud/cloud_backend.dart';
import '../database.dart';
import '../models.dart';

/// The ended Exercise Runs on this tablet that the cloud doesn't have yet.
// shortcut: no outbox exists yet (#78), so "unsent" is the local ended runs
// minus what the cloud lists, and all of them when it can't be reached;
// replace with the outbox once it lands.
class PendingRuns {
  PendingRuns(this.database, this.backend);

  final HandsDatabase database;
  final CloudBackend backend;

  Future<List<RecordedRun>> list() async {
    final profile = await database
        .select(database.patientProfiles)
        .getSingleOrNull();
    if (profile == null) return [];
    var sent = <String>{};
    try {
      sent = {for (final r in await backend.runs(profile.patientId)) r.run.id};
    } on CloudException {
      // Offline or un-paired: treat all as unsent. Uploads are idempotent.
    }
    final sessions = {
      for (final s in await database.select(database.sessions).get()) s.id: s,
    };
    final samples = await database.select(database.touchSamples).get();
    final samplesOf = <String, List<TouchSampleRow>>{};
    for (final s in samples) {
      (samplesOf[s.actionId] ??= []).add(s);
    }
    return [
      for (final r in await database.runs())
        if (!sent.contains(r.run.id))
          (
            session: sessions[r.run.sessionId]!,
            run: r.run,
            trials: r.trials,
            pauses: r.pauses,
            actions: r.actions,
            touchSamples: [for (final a in r.actions) ...?samplesOf[a.id]],
          ),
    ];
  }

  /// Uploads every pending run, oldest first; throws on the first failure.
  Future<void> upload() async {
    final runs = await list();
    runs.sort((a, b) => a.run.startedAt.compareTo(b.run.startedAt));
    for (final run in runs) {
      await backend.uploadRun(run);
    }
  }
}
