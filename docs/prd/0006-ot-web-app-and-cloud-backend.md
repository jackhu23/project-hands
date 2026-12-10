# PRD: OT Web App and Cloud Backend

## Problem Statement

HANDS only exists on one tablet. Everything a Patient records stays in that tablet's database, so their OT can't see how practice is going without holding the device. A wiped or replaced tablet loses the Patient's whole history. There's no way for an OT to set a Plan: Home always says "Your therapist hasn't set a plan yet". The tablet knows its Patient only as a random ID it made up on first launch, with no name or face, and the Patient has nowhere to see who their OT is or when they'll next meet. The "Therapist" button on Home leads to a stub, and the earlier idea of a PIN-locked Therapist mode on the tablet would have made OTs do desk work on a device built for Patients.

For the demo, the team needs to show several Patients and several OTs, each seeing only their own data.

## Solution

A cloud backend (Supabase, per ADR 0003) becomes the system of record, and a new **OT web app** (Flutter Web, per ADR 0004) lets an OT sign in, create Patients, set each Patient's **Plan**, leave an **OT note** and next appointment, and review every Exercise Run with the same All runs and Run summary views the tablet has.

The tablet is set up once by the OT through **Pairing**, and from then on it opens as that Patient with no sign-in, ever. Home greets the Patient by name and photo, and Today's plan shows the real Plan: tapping a Plan item starts exactly that run. Two new tablet pages appear: **Patient profile** (photo the Patient can change, name, Patient ID, start date, Streak) and **My therapist** (OT, Clinic, next appointment, OT note, contact). Recording keeps working offline: ended runs are queued and uploaded in full when the tablet is online, and OT changes arrive when the app opens, returns to the foreground, or the Patient pulls to refresh.

## User Stories

### Pairing

1. As an OT, I want to pair a tablet to a Patient by entering their Patient ID and setup PIN once, so that the Patient never has to sign in.
2. As a Patient, I want the tablet to open straight to my Home every time, so that using it takes no typing.
3. As an OT, I want to see the Patient's name and photo before confirming Pairing, so that I don't pair the tablet to the wrong Patient.
4. As an OT, I want a clear error when the Patient ID or setup PIN is wrong, so that I can fix a typo.
5. As a Patient, I want the tablet to stay paired through weeks offline, so that a patchy connection never locks me out.
6. As an OT, I want to un-pair a tablet with the setup PIN, so that I can give it to another Patient.
7. As a Patient, I want un-pairing to need the setup PIN, so that I can't un-pair my tablet by accident.
8. As an OT, I want runs not yet uploaded to upload before a tablet un-pairs, so that un-pairing never loses data.
9. As an OT, I want resetting a Patient's setup PIN to un-pair their current tablet, so that a lost tablet stops having access.
10. As a demo presenter, I want to switch the tablet between demo Patients by un-pairing and pairing again, so that I can show several Patients on one device.

### Home

11. As a Patient, I want Home to show my first name and photo instead of an ID, so that I know this is my session.
12. As a Patient, I want to tap my name and photo to open my Patient profile, so that I can see my details.
13. As a Patient, I want a "My therapist" button where the Therapist button was, so that I can see who my OT is.
14. As a Patient, I want Today's plan to show my real Plan items on a Plan day, so that I know what to do today.
15. As a Patient, I want done, next and upcoming Plan items to look different, so that I know where I am.
16. As a Patient, I want tapping a Plan item to start exactly that run, so that I don't have to set it up with my weak hand.
17. As a Patient, I want a run started from a Plan item to tick that item off when it's completed, so that I see my progress.
18. As a Patient, I want "All done for today" when every Plan item is done, so that I know I've finished.
19. As a Patient, I want a Rest day message on days my Plan doesn't apply, so that I know I'm not missing anything.
20. As a Patient, I want to still be able to practise on a Rest day, so that I can do extra if I feel like it.
21. As a Patient, I want "Your therapist hasn't set a plan yet" when I have no Plan, and to still be able to pick any Exercise, so that I can practise.
22. As a Patient, I want to pull down on Home to refresh, so that I can get changes my OT just made.
23. As a Patient, I want a calm note when I'm offline saying my runs are saved, so that I don't worry.
24. As a Patient, I want my Plan to start fresh with every item undone each Plan day, so that each day is a new goal.
25. As a Patient, I want a Plan my OT changes today to replace today's list straight away, with my matching runs still counted, so that the list stays correct.

### Balloon Touch hub

26. As a Patient, I want the Practice tab to show today's undone Plan items for this Exercise as one-tap choices, so that I find my Plan even when I open the Exercise directly.
27. As a Patient, I want to still choose my own Difficulty Level and number of balloons below the Plan choices, so that I can practise freely.
28. As a Patient, I want a run I set up myself to tick off a matching Plan item, so that it doesn't matter how I started it.
29. As a Patient, I want My progress and the Run summary to show my OT note in the "From your therapist" card, so that I see my OT's advice where I review my practice.

### Patient profile

30. As a Patient, I want my Patient profile to show my photo, full name, Patient ID and when I started, so that I recognise it as mine.
31. As a Patient, I want to see my Streak, so that I'm motivated to finish my Plan every Plan day.
32. As a Patient, I want my Streak to grow only on Plan days when I did every Plan item, so that it means I followed my Plan.
33. As a Patient, I want Rest days and days without a Plan to leave my Streak alone, so that I'm not punished for days with nothing to do.
34. As a Patient, I want today to never break my Streak before it's over, so that I see yesterday's Streak while I'm still practising.
35. As a Patient, I want one big "Change photo" button with "Take a photo" and "Choose from gallery", so that I can personalise my profile without fiddly controls.
36. As a Patient, I want my new photo to show up for my OT too, so that they see the photo I chose.

### My therapist

37. As a Patient, I want to see my OT's name, photo and Clinic, so that I know who is caring for me.
38. As a Patient, I want to see my next appointment's date and time, so that I can plan for it.
39. As a Patient, I want "No upcoming appointment" once the appointment has passed and no new one is set, so that I'm never shown an old date.
40. As a Patient, I want to read my OT note with the date it was updated, so that I know how recent the advice is.
41. As a Patient, I want my OT's phone and email shown in large text, so that I can contact them.
42. As a Patient, I want My therapist to still show the last known details when I'm offline, so that it always works.

### OT web app: access

43. As an OT, I want to sign in to the web app with my email and password, so that only I see my Patients.
44. As an OT, I want to see only Patients assigned to me, so that other OTs' Patients stay private.
45. As an OT, I want to stay signed in on my computer, so that I don't sign in on every visit.
46. As an OT, I want to sign out, so that I can leave a shared computer safely.

### OT web app: My Patients

47. As an OT, I want a list of my Patients with photo, name and Patient ID, so that I can find someone quickly.
48. As an OT, I want each Patient's last active time, so that I spot who has stopped practising.
49. As an OT, I want each Patient's progress today ("2 of 3 done", "All done", "Rest day", "No plan"), so that I see at a glance who is on track.
50. As an OT, I want each Patient's Streak in the list, so that I can celebrate or follow up.
51. As an OT, I want to search my Patients by name or Patient ID, so that I can find one in a long list.
52. As an OT with no Patients yet, I want an empty state pointing me to New Patient, so that I know how to start.

### OT web app: New Patient

53. As an OT, I want to create a Patient with full name, birthday, start date and photo, so that their profile is ready before I give them a tablet.
54. As an OT, I want the new Patient's ID (such as P-004) and setup PIN shown right after saving, so that I can pair their tablet.
55. As an OT, I want Patient IDs assigned automatically in order, so that I never have to invent one.
56. As an OT, I want to go straight from a new Patient to setting their Plan, so that setup is one flow.

### OT web app: Plan

57. As an OT, I want to add, remove and reorder Plan items, each with an Exercise, Difficulty Level and number of Trials, so that I can build the Patient's routine.
58. As an OT, I want to choose which weekdays the Plan applies to (all seven by default), so that I can give Rest days.
59. As an OT, I want the Plan to repeat until I change it, so that I set it once per appointment, not every day.
60. As an OT, I want a warning about unsaved changes, so that I don't lose an edit.
61. As an OT, I want to know when the tablet will get my change, so that I can tell the Patient to reopen or refresh the app.
62. As an OT, I want to clear a Plan, so that the Patient has a break with no Plan days.

### OT web app: Runs

63. As an OT, I want the same All runs view the tablet has (counts, runs by level, level-filtered table), so that I review progress in a familiar layout.
64. As an OT, I want to open any run's Run summary, so that I can see where balloons were and where the Patient missed.
65. As an OT, I want the Accuracy and Reaction Time I see to match the Patient's numbers exactly, so that we never disagree about results.
66. As an OT, I want stopped runs shown as stopped, so that I see when a Patient gave up early.
67. As an OT, I want runs from a tablet that lost power mid-run to appear as stopped, so that nothing silently disappears.
68. As an OT, I want the Run summary without the Patient's "Go again" and "Back to today's plan" buttons, so that I only see what I can use.

### OT web app: profile, note and appointment

69. As an OT, I want to edit a Patient's name, birthday, start date and photo, so that their profile stays correct.
70. As an OT, I want to see that the Patient may also change their photo, and that the latest change wins, so that I'm not surprised when it changes.
71. As an OT, I want to view and reset a Patient's setup PIN, so that I can re-pair or lock out a lost tablet.
72. As an OT, I want to write one OT note per Patient that replaces the last one, so that the Patient always sees my current advice.
73. As an OT, I want a preview of how my OT note looks on the tablet, so that I can check it reads well.
74. As an OT, I want to set the next appointment date and time, so that the Patient sees it under My therapist.

### OT web app: My details

75. As an OT, I want to edit my own name, credentials, photo, phone and email, so that my Patients see correct details.
76. As an OT, I want a preview of what my Patients see under My therapist, so that I know what's shown.

### Data and sync

77. As a Patient, I want my runs recorded even when the connection drops mid-run, so that no practice is lost.
78. As an OT, I want every ended run uploaded with all its Trials, Actions and Touch Samples, so that the cloud has the full record.
79. As an OT, I want a run uploaded twice after a retry to appear only once, so that counts are right.
80. As a Patient, I want a replacement tablet paired to me to get my full history, so that My progress isn't reset.
81. As a developer, I want "Clear all data" to wipe only the tablet and never cloud data, so that a debug action can't destroy records.
82. As a demo presenter, I want to reset the demo data with one seed script, so that every demo starts the same.

## Implementation Decisions

### Architecture

- **Supabase is the system of record** (ADR 0003). One hosted free-tier project serves development and the demo; there's no local Docker setup. The schema lives in the repo as SQL migrations, with a seed script that creates the demo Clinic, OTs, Patients, profiles, Plans, notes and appointments.
- **The tablet's drift database becomes cache and outbox.** Tablet screens read only the local database, as now. A new **Sync** module moves data between the local database and a **cloud backend interface**; it's the only code that talks to the network.
- **One writer per kind of data.** The tablet alone writes recorded data (Sessions, Exercise Runs, Trials, Pauses, Actions, Touch Samples), which is append-only once a run has ended. The OT web app alone writes Patient profiles, Plans, OT notes, appointments and OT details. The single exception is the Patient photo, which both may replace; the latest change wins.
- **The OT web app is a second Flutter entry point in this repo, built for web** (ADR 0004). It reuses the metrics, theme, shared widgets, and the All runs and Run summary screens. It's deployed by a GitHub Action that builds the web app and deploys the prebuilt output to Vercel: a preview URL for each pull request, production on merge to `main`. The Vercel token is a GitHub secret.

### Cloud backend interface

One interface, with a Supabase implementation and a fake for tests, covering:
- Pair with Patient ID and setup PIN, returning the Patient; un-pair; whether the tablet is paired.
- Upload one ended Exercise Run with its Session, Trials, Pauses, Actions and Touch Samples; uploading the same IDs again is a no-op.
- Download the paired Patient's profile, Plan, OT note, next appointment, OT details and Clinic, and their recorded history (for a newly paired tablet).
- Upload a new Patient photo.

The OT web app uses the same interface (or an OT-side counterpart) for its reads and writes, so its screens can be tested against the fake.

### Schema (cloud; mirrored in the local database where the tablet needs it)

- **Clinic:** name.
- **OT:** linked to a Supabase Auth user and a Clinic; name, credentials, photo, phone, email.
- **Patient:** Patient ID as the key (`P-001` form, assigned in sequence by the database and never reused), linked to their one OT and to a Supabase Auth user used for Pairing.
- **Patient profile:** full name, birthday, start date, photo (in Supabase Storage), kept apart from recorded data.
- **Plan:** one per Patient; the weekdays it applies to; an ordered list of Plan items (Exercise, Difficulty Level, number of Trials).
- **OT note:** text and updated time, one per Patient.
- **Next appointment:** a date and time per Patient, or none.
- **Recorded data tables** mirror the current local tables one-to-one, with the existing tablet-generated IDs as keys.
- **The local Patient row changes meaning:** the tablet no longer invents a Patient on first launch; it gets one from Pairing.

### Auth and security

- **OTs** sign in with email and password through Supabase Auth. Demo OT accounts are seeded; there's no sign-up page.
- **Pairing** uses ordinary email and password auth behind the scenes: each Patient has an internal email derived from their Patient ID and a 6-digit setup PIN as the password. The OT sees and resets the PIN in the web app. The tablet keeps its session until un-paired; resetting the PIN ends it.
- **Row Level Security** is the security boundary: an OT reads and writes only their own Patients' data; a paired tablet reads only its own Patient's data, inserts only that Patient's recorded data, and updates only that Patient's photo. The anon key ships in the apps; the service role key is never committed.

### Sync behaviour

- **Upload** right after each run ends, and whenever there's anything queued and the tablet is online: on launch, on return to the foreground, and when the connection returns. A run leaves the queue only after the upload succeeds.
- **Download** what the OT sets on launch, on return to the foreground, and on pull-to-refresh on Home. No Realtime subscriptions.
- **Abandoned runs** (no end time on launch) are closed as stopped, ending at their last recorded time, then uploaded.
- **Pairing a tablet downloads the Patient's history**, so a replacement tablet shows their full My progress.
- **"Clear all data"** stays debug-only and only wipes the local database.

### Plan and Streak rules

- **Today's Plan progress** is computed from the Plan, its weekdays, today's completed runs and the date. On a Plan day, each Plan item is done by the first completed run with the same Exercise, Difficulty Level and number of Trials (existing rule); other runs are Extra runs. A day not in the Plan's weekdays is a Rest day. Days use the tablet's local clock.
- **When the Plan changes mid-day,** the new Plan takes effect immediately, and today's done items are recomputed from today's runs.
- **Streak:** the number of consecutive Plan days, ending today or the last Plan day before it, on which every Plan item was done. Rest days and days with no Plan are skipped. Today only counts once it's complete, and never breaks the Streak while it's in progress. Both apps compute it with the same shared code.
- **Plan history:** to compute the Streak and the OT's view of past days correctly, the Plan in effect on each past day must be known. Each Plan change is stored with when it took effect, not overwritten in place.

### Tablet UI changes

- **Home header:** the Patient's photo and first name (opens Patient profile) and a "My therapist" button with no lock icon (replaces the Therapist stub).
- **Today's plan** becomes real: Plan items, done, next and upcoming states, "All done for today", Rest day, no Plan, pull-to-refresh, and an offline note. Tapping a Plan item starts that run with its settings fixed.
- **Practice tab:** a "From today's plan" section with one-tap starts above the free settings.
- **"From your therapist" cards** on My progress and Run summary show the OT note.
- **New pages:** Patient profile, My therapist, Pairing (shown when unpaired) and Un-pair.
- **Everything else on the tablet is unchanged.** The Patient-side gamification redesign is owned elsewhere.

### Shared screens

All runs and Run summary take their data from whoever opens them, instead of reading the tablet database themselves, and hide Patient-only actions when shown in the OT web app.

### Mockups

`docs/design/BRIEF_PROFILE_THERAPIST_AND_OT_WEB.md` is the design brief for Claude Design. The resulting mockups are the visual reference for these screens.

## Testing Decisions

**A good test goes through a public interface and checks what a person or the other side of the sync sees, never private state.** Pump the screen and find what the Patient or OT sees; for sync, check what ends up in the fake backend or the local database.

- **Tablet screens:** widget tests with an in-memory `HandsDatabase`, seeded with the Patient, Plan, OT note and runs. Home, Patient profile, My therapist, Pairing and the Practice tab shortcuts never see the cloud. Prior art: `home_test.dart`, `balloon_touch_hub_test.dart`, `run_summary_test.dart`, sized with `tablet_sizes.dart`.
- **Sync:** tested as local database + fake backend in, rows on each side out. Examples: an ended run reaches the fake exactly once even after a failed attempt and a retry; a run in progress never uploads; an abandoned run is closed as stopped and uploaded; a downloaded Plan, OT note and profile appear locally; "Clear all data" sends nothing to the backend; pairing downloads history. Prior art: `database_test.dart`, `recording_test.dart`.
- **Pure rules:** today's Plan progress (including Rest days, a Plan changed mid-day, and Extra runs) and the Streak (including skipped days, today in progress, and Plan changes over time), tested in the style of `metrics_test.dart`.
- **OT web app screens:** widget tests against the fake backend. For example, saving the Plan editor writes the Plan to the fake; the My Patients row shows "2 of 3 done" and last active; New Patient shows the assigned Patient ID and setup PIN; the reused Run summary hides Patient-only buttons.
- **Row Level Security:** a SQL test script run against the hosted project, outside `flutter test` and CI. It checks that an OT can't read another OT's Patient, a paired tablet can't read or write another Patient's data, and a tablet can't edit OT-set data apart from its photo.
- **Not unit-tested:** the thin Supabase implementation of the backend interface. The RLS script and manual demo runs cover it.
- `fvm flutter test` and CI stay offline.

## Out of Scope

- The Patient-side gamification redesign (owned by another teammate) and any tablet screen not listed above.
- Messaging or replies to the OT note; notes to all of an OT's Patients at once.
- Calendar integration or recurring appointments.
- More than one OT per Patient, co-treating, and reassigning Patients.
- Admin console, OT sign-up and OT account creation (OTs are seeded).
- Queued or scheduled future Plans, and different Plan items on different weekdays.
- Difficulty Level and Trial limits for free practice, and the designated-finger setting.
- Realtime push of OT changes to the tablet.
- Tracing gameplay.
- Exports and research tooling.
- A local Supabase (Docker) development setup and a separate demo project.

## Further Notes

- **Supersedes parts of PRD 0005:** its plans for Therapist mode (PIN, Plan editor, limits, therapist notes on the tablet) are replaced by the OT web app. "PRD 0006" in PRD 0005 refers to this document.
- **Open questions for the team:**
  - Confirm one OT per Patient.
  - Would OTs schedule a harder Plan ahead of time (queued Plans), or always change it at an appointment?
  - Should the Streak live in the gamification work instead?
- **Demo data** is fictional and seeded; nothing real goes in the repo.
- **Carle logos** are still the prototype PNGs; get approved assets before any external demo (see the design handoff).
- **Free-tier limits:** Supabase's 500 MB database allows thousands of runs at roughly 40 KB of Touch Samples each.
