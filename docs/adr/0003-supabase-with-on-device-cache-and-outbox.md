---
status: accepted
date: 2026-12-08
supersedes: 0002
---

# Supabase in the cloud, with the tablet's SQLite as cache and outbox

Patients and OTs now share data across devices, so the cloud (a hosted **Supabase** project: Postgres, Auth, Storage) holds everything. The tablet keeps its drift SQLite database, which now serves as a local copy: recording, the Plan and My progress keep working offline, and a dropped connection mid-run never loses data. Sync stays simple because **each kind of row has exactly one writer**:

- **Recorded data** (Sessions, Exercise Runs, Trials, Pauses, Actions, Touch Samples) is written only by the tablet. It's written locally first, queued, and uploaded in full, Touch Samples included, once a run has ended. Once ended, it is append-only and never edited or deleted, so the cloud copy can't drift. IDs are generated on the tablet, so a retried upload is recognised as the same row rather than stored twice.
- **What the OT sets** (Patient profile, Plan, OT note, next appointment, the OT's own details) is written only from the OT web app and cached on the tablet.
- **The one exception is the Patient's photo.** The OT sets it when creating the Patient, and the Patient may replace it from the tablet. The most recent change wins. This is deliberate, not a sync bug.

## Considered Options

- **Cloud only, dropping SQLite** — rejected: a run recorded during a dropped connection would be lost, and every screen would wait on the network.
- **Keep SQLite as the source of truth and copy it to the cloud** — rejected: history would belong to one device, so a wiped or replaced tablet loses it, and the two copies have no clear rule for which is right.
- **Upload only run summaries** — rejected: it means designing a separate format, old runs can't be recomputed if a metric's definition changes, and the raw movement data would be lost with the tablet. A run's Touch Samples are only about 40 KB.
- **Supabase running locally in Docker** — rejected, for the same reason as in ADR 0002: teammates on Windows and macOS shouldn't need to install anything. Everyone uses one hosted project, with the schema and demo data in `supabase/` in the repo.

## Consequences

- **Pairing, not sign-in.** Patients never sign in. The OT pairs the tablet once with the Patient ID and a setup PIN that the OT holds. Under the hood this is ordinary Supabase email and password auth, and the session lasts until the OT un-pairs the tablet or resets the PIN.
- **Row Level Security is the security boundary.** An OT sees only their own Patients, and a paired tablet sees only its own Patient. The anon key is public by design. The service role key must never be committed.
- **Runs that never ended** (the app was killed or the battery died) are closed as stopped on next launch, then uploaded.
- **"Clear all data" wipes only the tablet.** The next sync brings the Patient's data back, and a newly paired tablet gets the Patient's full history the same way.
- **Tests stay offline.** Flutter tests use a fake backend. Only the Row Level Security rules are tested against the hosted project.
