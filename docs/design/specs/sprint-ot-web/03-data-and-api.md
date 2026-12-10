# 03 · Data, sync, pairing and API

This is the contract both apps build against. Names are suggestions; keep the **behaviour** exact. The backend per D2 (recommended: Supabase / Postgres with row-level security).

## 1. Domain model

```
Clinic 1─* OT 1─* Patient 1─1 SetupPin
                     │ 1─* Device (paired tablet; at most one active)
                     │ 1─* PlanVersion 1─* PlanItem
                     │ 1─1 OtNote
                     │ 1─1 Appointment (next only)
                     └ 1─* ExerciseRun 1─* Trial 1─* Action   (TouchSample: later, see §5.4)
```

| Entity | Key fields |
|---|---|
| `clinics` | `id, name` ("Demo Hand Therapy Clinic, Urbana") |
| `ots` | `id, clinic_id, auth_user_id, full_name, credentials, phone, email, photo_url, last_viewed_patient_id` |
| `patients` | `id (uuid), clinic_id, ot_id, code ("P-001", unique per clinic, sequential), full_name, first_name (derived, editable), birth_date, start_date, photo_url, photo_updated_at, time_zone (from the tablet), last_active_at, created_at` |
| `setup_pins` | `patient_id, pin_hash (argon2id), pin_encrypted (AES-GCM, for "Show"), created_at, rotated_at` |
| `devices` | `id, patient_id, token_hash, paired_at, revoked_at, last_seen_at, app_version, pending_runs` |
| `plan_versions` | `id, patient_id, version (int), weekdays (int[] ISO 1–7), created_by_ot_id, created_at` |
| `plan_items` | `id (uuid, **stable across versions**), plan_version_id, position, exercise ("balloon_touch"), difficulty_level (1–4), trial_count (1–30), runs (1–5)` |
| `ot_notes` | `patient_id, text (≤ 280), updated_at, updated_by` |
| `appointments` | `patient_id, starts_at (timestamptz)` (null = none) |
| `exercise_runs` | as in `reference/RUN_SUMMARY_SPEC.md` §5, plus `uuid (client-generated)`, `patient_id`, `plan_item_id?`, `plan_slot_index?` (0-based), `local_date` (the Patient's date at `started_at`), `uploaded_at` |
| `trials`, `actions` | exactly as in `reference/RUN_SUMMARY_SPEC.md` §5 (normalised coordinates) |

When the OT edits a Plan, keep the `plan_items.id` of rows they didn't delete. Today's done slots are matched by `(plan_item_id, plan_slot_index)`, so edits don't wipe progress.

## 2. Plan days and slots

- A **Plan day** is a date (Patient's local time zone) on which a Plan version exists, has ≥ 1 item, and its `weekdays` include that weekday. Any other date is a **rest day** (when a Plan exists) or a **no-Plan day**.
- **Slots** for a Plan day: for each item in `position` order, `runs` slots with `slot_index` 0…runs−1. The slot label is `{Exercise} · Level {n} · {trials} balloons`.
- A slot is **done** when there is an `exercise_run` with `status = completed`, the same `plan_item_id` and `plan_slot_index`, and `local_date` = that day.
- **Next** = the first slot that is not done. Starting a run from a slot passes `planItemId` and `slotIndex`. If that slot gets done by another run first (it can't on one tablet, but be safe), the result counts for the next not-done slot of the same item.
- **Which Plan version applies to day D:** the latest version created on or before D. Today's tablet list always shows the latest version.

## 3. Today's progress (web list and header)

`today = {planDay: bool, done: int, total: int}` for the Patient's local today. The sidebar status: no Plan → "No plan"; `!planDay` → "Rest day"; `done == total` → "All done today"; else "{done} of {total} done today". **Needs attention** = `last_active_at` older than 3 days **or** no Plan.

`last_active_at` = the latest of: run `ended_at`, or a tablet state fetch.

## 4. Streak (shared rule, implement once per platform and test with the same cases)

- A Plan day is **finished** if all of its slots are done under **either** the version in effect at 00:00 that day **or** the latest version that day. (This is lenient on purpose: a mid-day Plan edit by the OT must never break the Patient's Streak.)
- **Streak** = the number of consecutive finished Plan days, counting back from the most recent Plan day. Rest days and no-Plan days are skipped: they neither count nor break the Streak.
- **Today is special:** if today is a Plan day and not finished yet, skip it (it doesn't break the Streak until the day is over).
- `advancedToday` = today is a Plan day and finished. The tablet uses it for the fire badge; the "+1" animation plays once, the first time it becomes true that day.
- The tablet computes the Streak offline from its cache; the server computes it for the web. On refresh, the server value wins.

**Test cases (both platforms):**

| Case | Expect |
|---|---|
| Evelyn, every day, last 12 days finished, today 1 of 3 | 12, `advancedToday` false |
| …then she finishes today | 13, `advancedToday` true |
| Rosa M/W/F, Mon and Wed finished, today Tue | Tue is a rest day → Streak counts Mon and Wed and earlier days |
| A Plan day missed yesterday, today in progress | 0 |
| No Plan ever | 0, badge hidden |
| The OT adds an item at 5 pm after all slots were done | Still finished (the 00:00 version was finished) |
| The Plan is created today and finished | 1 |

## 5. Sync model (tablet)

### 5.1 Pairing

```
OT web: POST /patients → code P-004 + PIN 482913 (shown once on W3, revealable later)
Tablet:  POST /pairing/lookup  {patientCode, pin}  → {pairingTicket (5 min), patient preview}
Tablet:  POST /pairing/confirm {pairingTicket, device: {model, appVersion, timeZone}} → {deviceToken}
```

- Lookup verifies the PIN against `pin_hash`. Rate limit: **5 failed attempts per 15 minutes** per patient code and per IP → `429`.
- Confirm creates a `devices` row and **revokes any previous active device** for that Patient (one tablet per Patient).
- `deviceToken`: 256-bit random; store only its hash server-side. The tablet keeps it in secure storage and sends `Authorization: Bearer <deviceToken>`.
- **Reset PIN** (web) rotates the PIN **and revokes the active device**. The tablet's next call gets `401 device_revoked` → wipe the local Patient data after draining uploads if possible (uploads will also fail; keep them and show "This tablet was un-paired by your therapist. Ask them to set it up again." on the pairing screen with a count of unsent runs).
- **Un-pair** (tablet T6): `POST /pairing/unpair {pin}` after the upload queue is empty → revoke the device.
- PIN generation: 6 digits from a CSPRNG. Reject trivial PINs (all same digit, straight sequences, `123456`, `000000`).

### 5.2 State pull

`GET /tablet/state` on app open, on resume (> 5 min since the last fetch) and on pull-to-refresh. It returns the whole `TabletState` (§6.3), which is small. Cache it in drift. Send `If-None-Match` with the last ETag; `304` keeps the cache.

### 5.3 Run upload queue

- When a run ends (completed or stopped), write it as today (existing) plus a `pending_uploads(run_uuid, attempts, next_attempt_at)` row.
- The uploader runs on app start, on connectivity regained, after each run, and every 2 minutes while the app is open. `POST /tablet/runs` sends up to 20 runs per request with their trials and actions.
- **Idempotent** by `run.uuid`: the server upserts. A successful response lists the accepted uuids → delete those queue rows.
- Back-off: 30 s, 1 min, 2 min, 5 min, then every 10 min. Never drop a run.
- The tablet sends its pending count in the `X-Pending-Runs` header on every call; the server stores it on `devices` for the web "runs waiting" line.

### 5.4 Touch samples

They're out of scope for upload in this sprint. Keep recording them locally as today; issue `B-12` (later) adds a compressed upload.

## 6. API contract (REST, JSON, ISO 8601 dates)

### 6.1 OT endpoints (auth: OT session / JWT; row-level security limits everything to the OT's own Patients)

| Method & path | Body → Response |
|---|---|
| `GET /me` | → `Ot` |
| `PATCH /me` | `{fullName?, credentials?, phone?, email?}` → `Ot` (clinic read-only) |
| `PUT /me/photo` | multipart image → `{photoUrl}` |
| `PUT /me/last-viewed` | `{patientId}` → 204 |
| `GET /patients` | → `PatientListItem[]` |
| `POST /patients` | `{fullName, birthDate, startDate, plan?: PlanInput}` → `{patient: Patient, setupPin: "482913"}` |
| `GET /patients/:id` | → `Patient` (includes `pairing: {paired, pairedAt, lastSeenAt, pendingRuns}`) |
| `PATCH /patients/:id` | `{fullName?, birthDate?, startDate?}` → `Patient` |
| `PUT /patients/:id/photo` | multipart → `{photoUrl, photoUpdatedAt}` |
| `POST /patients/:id/setup-pin/reveal` | → `{pin}` (writes an audit row) |
| `POST /patients/:id/setup-pin/reset` | → `{pin}` (revokes the device) |
| `GET /patients/:id/plan` | → `Plan` (latest version) or 404 |
| `PUT /patients/:id/plan` | `PlanInput` → `Plan` (creates a new version) |
| `GET /patients/:id/runs?level=&cursor=&limit=50` | → `{kpis, summary, byLevel, runs: RunRow[], nextCursor}` |
| `GET /patients/:id/runs/:runId` | → `RunDetail` (trials, actions, level averages before this run, newer/older ids) |
| `PUT /patients/:id/note` | `{text}` → `{text, updatedAt}` |
| `PUT /patients/:id/appointment` | `{startsAt}` → `{startsAt}` · `DELETE` → 204 |

### 6.2 Tablet endpoints (auth: device token, except pairing)

| Method & path | Body → Response |
|---|---|
| `POST /pairing/lookup` | `{patientCode, pin}` → `{pairingTicket, patient: {fullName, firstName, code, birthDate, startDate, photoUrl}}` · 401 `pin_mismatch` · 429 |
| `POST /pairing/confirm` | `{pairingTicket, device}` → `{deviceToken}` |
| `POST /pairing/unpair` | `{pin}` → 204 · 401 `pin_mismatch` |
| `GET /tablet/state` | → `TabletState` (ETag) |
| `POST /tablet/runs` | `{runs: RunUpload[]}` → `{accepted: uuid[]}` |
| `PUT /tablet/patient/photo` | multipart + `updatedAt` → `{photoUrl, photoUpdatedAt}` (ignored if older than the server's) |

### 6.3 Shapes

```jsonc
// PlanInput / Plan
{ "weekdays": [1,2,3,4,5,6,7],
  "items": [ { "id": "uuid?", "exercise": "balloon_touch", "level": 2, "trials": 20, "runs": 2 },
             { "id": "uuid?", "exercise": "balloon_touch", "level": 3, "trials": 10, "runs": 1 } ],
  "version": 7, "updatedAt": "2026-12-05T15:02:00Z" }   // version and updatedAt only on responses

// PatientListItem
{ "id": "uuid", "code": "P-001", "fullName": "Evelyn Hart", "firstName": "Evelyn",
  "photoUrl": "…", "paired": true, "lastActiveAt": "…", "streak": 12,
  "today": { "planDay": true, "done": 1, "total": 3 }, "hasPlan": true,
  "needsAttention": false, "isNew": false }

// TabletState
{ "patient": { "id": "uuid", "code": "P-001", "fullName": "Evelyn Hart", "firstName": "Evelyn",
               "birthDate": "1952-03-14", "startDate": "2026-10-02", "photoUrl": "…", "photoUpdatedAt": "…" },
  "plan": Plan | null,
  "planHistory": [ { "version": 6, "createdAt": "…", "weekdays": [...], "items": [...] } ], // last 60 days, for the Streak
  "completedSlots": [ { "localDate": "2026-12-08", "planItemId": "uuid", "slotIndex": 0 } ], // last 60 days
  "streak": { "count": 12, "advancedToday": false, "asOf": "…" },
  "note": { "text": "Great progress this week! …", "updatedAt": "2026-12-05T…" } | null,
  "appointment": { "startsAt": "2026-12-17T16:30:00Z" } | null,
  "therapist": { "fullName": "Dana Whitfield", "credentials": "OTR/L", "phone": "(217) 555-0142",
                 "email": "dana.whitfield@example.com", "photoUrl": "…", "clinicName": "Demo Hand Therapy Clinic, Urbana" } }

// RunUpload (one run)
{ "uuid": "…", "exercise": "balloon_touch", "difficultyLevel": 2, "trialCount": 20, "finger": "index",
  "startedAt": "…", "endedAt": "…", "pausedMs": 0, "status": "completed", "localDate": "2026-12-08",
  "planItemId": "uuid|null", "planSlotIndex": 0,
  "trials": [ { "index": 1, "zone": 2, "centerX": 0.62, "centerY": 0.41, "appearedAt": "…", "outcome": "popped",
                "pausedMsDuringTrial": 0,
                "actions": [ { "downAt": "…", "upAt": "…", "downX": 0.6, "downY": 0.4, "upX": 0.6, "upY": 0.41,
                               "pointerKind": "finger", "outcome": "pop" } ] } ] }
```

`kpis` = `{accuracy, latestAccuracy, runs, completed, stopped, streak, overlappingPerRun, overlappingTotal}`. `summary` / `byLevel` = the All runs summary maths (`reference/ALL_RUNS_SPEC.md` §4.2–4.3, §5). Accuracy = pooled `pops / (pops + misses)`; overlapping touches are excluded from Accuracy but divided by **all** runs.

## 7. Security and privacy notes

- Patients never sign in; the device token is the tablet's only credential.
- Everything is over HTTPS. Images go in a private bucket with signed URLs (1 h).
- The OT can only reach Patients where `patients.ot_id = me` (row-level security or the same check in every handler).
- Audit log rows for: PIN reveal, PIN reset, pairing, un-pairing, Plan save.
- The demo uses fictional data only; don't add real-patient fields (MRN, diagnoses) in this sprint.

## 8. Seed runs for Evelyn (so W4 Runs matches the mock)

| Date (local) | Time | Level | Popped | Pops/Misses | Accuracy | Duration | Status | Overlapping |
|---|---|---|---|---|---|---|---|---|
| Dec 8 | 9:12 AM | 2 | 20 of 20 | 20/3 | 87% | 1:04 | completed | 1 |
| Dec 7 | 4:40 PM | 3 | 10 of 10 | 10/4 | 71% | 0:41 | completed | 1 |
| Dec 7 | 4:31 PM | 2 | 20 of 20 | 20/5 | 80% | 1:10 | completed | 0 |
| Dec 7 | 4:22 PM | 2 | 20 of 20 | 20/6 | 77% | 1:12 | completed | 0 |
| Dec 6 | 10:09 AM | 3 | 10 of 10 | 10/5 | 67% | 0:44 | completed | 0 |
| Dec 6 | 10:05 AM | 3 | 6 of 10 | 6/5 | 55% | 0:35 | stopped | 1 |
| Dec 6 | 9:58 AM | 2 | 20 of 20 | 20/7 | 74% | 1:15 | completed | 0 |
| Dec 6 | 9:50 AM | 2 | 20 of 20 | 20/9 | 69% | 1:20 | completed | 0 |
| Dec 5 | 3:15 PM | 3 | 10 of 10 | 10/6 | 63% | 0:48 | completed | 0 |
| Dec 5 | 3:08 PM | 2 | 20 of 20 | 20/8 | 71% | 1:14 | completed | 0 |
| Dec 5 | 3:02 PM | 2 | 20 of 20 | 20/9 | 69% | 1:18 | completed | 0 |

Accuracies above are computed from pops and misses (rounded half up). They differ from the mock by 1 point on three rows; use the computed values.

**Streak 12 needs earlier days too.** Also seed **Nov 26 – Dec 4** with the 3 Plan slots completed each day (Level and Trials per Evelyn's Plan, 60–85 % accuracy, no stops). With that:
- Evelyn's Streak is 12 (Nov 26 – Dec 7 finished; Dec 8 is 1 of 3, in progress).
- The Runs tab totals are larger than the mock (27 + 11 = 38 runs). The mock was drawn from the last 4 days only; that's expected.
- For the 11 runs above alone: Runs 11 (L2 7, L3 4), Completed 10, Stopped 1 (L3), overlapping per run All 0.3 / L2 0.1 / L3 0.5, pooled Accuracy 176 / 243 = 72 %.

Rosa: seed a M/W/F Plan with 4 finished Plan days (Streak 4). Marcus: no Plan, `last_active_at` 4 days ago, Streak 0.
