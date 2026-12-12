# 01 · Tablet app spec (T1–T7)

Flutter, landscape 1280 × 800, Direction C theme. Keep every existing screen unchanged unless it is listed here (Practice setup, Exercise Run, Pause, Run summary, My progress and All runs stay as built).

## 0. App-level changes

### 0.1 Routes (`go_router`)

| Route | Screen | Notes |
|---|---|---|
| `/pair` | T5 Pairing | Shown when no device token is stored. Redirect every other route here until paired. |
| `/` | Home (T1/T2) | |
| `/profile` | T3 Patient profile | Push |
| `/therapist` | T4 My therapist | **Replaces** the old Therapist settings stub. Delete the stub and its PIN lock. |
| `/exercise/:id/practice` | Practice tab (T7 adds Plan shortcuts) | Existing |
| `/exercise/:id/run?planItemId=…` | Exercise Run | Existing. Add the optional `planItemId` parameter. |

Redirect rule: `pairingState == unpaired` → `/pair`. After a successful pair, `context.go('/')`.

### 0.2 State (Riverpod)

| Provider | Holds | Source |
|---|---|---|
| `deviceSessionProvider` | `{deviceToken, patientId}` or null | `flutter_secure_storage` |
| `tabletStateProvider` | `TabletState` (§03 §6.3): Patient profile, Plan, today's progress, Streak, OT note, appointment, therapist card | Cached in drift; refreshed from the API on app open, resume, and pull-to-refresh |
| `todayPlanProvider` | Derived: today's Plan slots with `done / next / upcoming` | `tabletStateProvider` + local runs (§03 §5) |
| `streakProvider` | Derived Streak count + `advancedToday` flag | §03 §4 |
| `connectivityProvider` | online / offline | `connectivity_plus` + last request result |
| `uploadQueueProvider` | Count of runs not yet uploaded | drift `pending_uploads` |

### 0.3 Offline-first rules

- The tablet always renders from the drift cache first, then refreshes. It never blocks on the network, except during Pairing and Un-pair.
- Finished runs are written locally (existing), **plus** a row in `pending_uploads`. A background uploader drains it (§03 §5.3).
- Plan changes reach the tablet on app open, on resume (if more than 5 minutes since the last fetch), and on pull-to-refresh.

### 0.4 Shared widgets to add (`lib/widgets/`)

| Widget | Used by |
|---|---|
| `PatientChip` (photo 44 + first name, 60 tall, translucent) | Home header |
| `StreakBadge` (`normal` translucent / `advanced` fire variant with "+1" animation) | Home header |
| `PatientAvatar` (photo or initials fallback, circular, optional ring) | Home, T3, T5, T4 |
| `PlanChecklist` + `PlanSlotRow` (done / next / upcoming; next and upcoming are tappable) | Home |
| `NumberPad` (3 × 4, keys 88–96 × 68–76, Clear + backspace) | T5, T6 |
| `PinBoxes` (6 boxes, active / filled / error states) | T5, T6 |
| `BottomSheetChoice` (two big options + Cancel) | T3 |
| `TherapistNoteCard` (existing pink card; add `updatedAt` line and empty variant) | T4 |
| `AppointmentCard` (gradient / empty-panel variants) | T4 |
| `OfflineNote` (subtle pill) | Home |

---

## T1 · Home header

![Home, Plan in progress](images/tablet/T1-T2-home-plan-in-progress.png)

Top-right, left to right, 12 px gap, all 60 px tall:

1. **StreakBadge**, only when Streak ≥ 1. Translucent white 14 % fill, 1 px white 30 % border, flame line icon in `redOnTeal`, text "12-day streak" (18/800). Hidden at 0 (see T2 "no Plan").
2. **PatientChip:** photo (44, 2 px white ring) + **first name** (19/800). Tap → `/profile`. Semantics: "My profile, Evelyn". Replaces "Patient P-xxxx".
3. **My therapist** button: `panel` fill, `tealDeep` text, stethoscope line icon, radius 10, **no lock**. Tap → `/therapist`.

Logo stays top-left (40 px).

**Acceptance**
- [ ] The chip shows the Patient's photo and first name from `TabletState`. The photo falls back to initials on `panel` when there is no photo.
- [ ] The Streak badge is hidden when the Streak is 0 and shown otherwise.
- [ ] No lock icon anywhere; the old Therapist mode code is deleted.

---

## T2 · Home: Today's plan (real data)

The hero layout is unchanged (400 px gradient, date pill, title, checklist panel 580 px wide on the right, Exercise cards overlapping at y = 330). The checklist rows are **56 px**.

### Plan slots

A Plan item with `runs: 2` becomes **2 slots**. Slot text: `{Exercise} · Level {n} · {trials} balloons`.

| Slot state | Look | Tap |
|---|---|---|
| done | white circle with a teal tick, text struck through in `#B9D9E2`, "Done" on the right | none |
| next (first not-done slot) | white row, 3 px red ring, ink text 800, "NEXT" (red, 14/800, letter-spacing 1) + arrow | starts that run |
| upcoming | outline ring at white 70 %, white text, chevron | starts that run |

**Tapping a slot** pushes `/exercise/balloon-touch/run?planItemId=…` with that slot's Level and Trial count. The settings are **shown, not edited**. When that run finishes as `completed`, the slot is done. A `stopped` run does not complete a slot.

The sub-line under the title reads "Set by your therapist. **{done} of {total} done**". The first Exercise card is highlighted (`panel` + `borderStrong`) with the eyebrow "NEXT UP · RUN {k} OF {total}" and the body "Level 2 · 20 balloons".

### States

| State | Image | Behaviour |
|---|---|---|
| Plan day, in progress | `T1-T2-home-plan-in-progress.png` | As above. |
| All done for today | `T2-home-all-done.png` | Title becomes **"All done for today"** (48/900, one line). Sub-line "3 of 3 done. Great work, {first}!". All slots are done; the list stays visible. The first card's eyebrow becomes "PRACTISE ANY TIME" and its body "Extra practice is always welcome. It won't change your plan." The StreakBadge switches to the **fire variant** (below). |
| Rest day | `T2-home-rest-day.png` | Panel: leaf icon, "Rest day: no plan today." (24/900), "You can still practise if you like.", "Your streak is safe on rest days. Next plan day: **{weekday}**". Exercise cards stay usable ("READY WHEN YOU ARE"). |
| No Plan set | `T2-home-no-plan.png` | Panel: "Your therapist hasn't set a plan yet" + "You can still practise any exercise below." Sub-line: "Pull down to check for a new plan." |
| Pull-to-refresh | `T2-home-no-plan.png` (spinner top-centre) | `RefreshIndicator` on Home: white 56 px circle, teal arc. Calls the `GET /tablet/state` refresh. |
| Offline | `T2-home-rest-day.png` (pill at the bottom) | `OfflineNote` centred at y ≈ 748: `panel` pill, cloud-off icon, "Offline: your runs are saved and will upload later". Shown only while offline **and** the cache is older than the last attempt. Never a red banner. |
| Loading (first launch after pairing, empty cache) | `T2-home-loading.png` | Skeleton blocks in the chip, panel rows and cards; the title stays real. No spinner. |

### StreakBadge fire variant ("advanced today")

- Background `linear-gradient(105deg, #E8590C, #B23A0A)`, white 19/900 text, flame icon filled `#FFD166` with a white stroke, glow `0 6 18 rgba(232,89,12,.45)`.
- A **"+1" chip** (white fill, `#B23A0A` text, 28 tall) pops in once when the last slot of the day is completed: scale 0.6 → 1.2 → 1 over 400 ms, holds about 2 s, then floats up 16 px and fades (total about 3.2 s). Play it **once per day**, not on every Home visit. The fire colour stays for the rest of that day.
- With `MediaQuery.disableAnimations`, show "+1" statically for 3 s, then hide it.
- Semantics: "Streak: 13 days, up one today".

**Acceptance**
- [ ] Slots expand from Plan items × runs, in Plan order. Done and next are computed from today's **completed** runs that carry a `planItemId`.
- [ ] Tapping next or upcoming starts the run with that slot's Level and Trials; the free Level picker is not shown first.
- [ ] Completing the last slot shows the all-done state and the +1 animation once; the Streak increments by 1 (see §03 §4).
- [ ] Rest day, No Plan, Offline and Loading match the images and copy.
- [ ] Pull-to-refresh fetches the state and updates the Plan without restarting the app.

---

## T3 · Patient profile (`/profile`)

![Profile](images/tablet/T3-profile.png)

_The T3 and T5 confirm mockups still show "Practising since"; the text in this spec wins over the image._

- Header: the standard 112 px gradient header, back "Back to home", eyebrow "MY PROFILE", title = full name.
- Left column (400 px, `panel`): photo 236 px circle with a 6 px white ring; **Change photo** button (76 tall, gradient, camera icon, 24/900); caption "Your therapist sees this photo too."
- Right column:
  - **Streak card** (gradient): flame in a translucent circle, eyebrow "YOUR STREAK", "{n}-day streak" (46/900), "Every plan finished for {n} plan days in a row." Below it, the **last 7 days** strip: day letter + 40 px circle. A done Plan day shows a white circle with a teal tick. Today, if in progress, shows a dashed ring labelled "Today". A rest day shows a small grey dot (Rosa). A missed day shows an empty outline (it resets the Streak, so only days after the reset are ticked).
  - **Info card:** "PATIENT ID" P-001 (34/900 `tealLink`), "STARTED" Oct 2, 2026, and small text "Birthday: March 14".
  - Bottom-right: the discreet text link **"Un-pair this tablet (for your OT)"** with a lock icon, ≥ 48 px tall, `inkMuted`. Tap → T6.

### Change photo sheet

![Change photo sheet](images/tablet/T3-profile-photo.png)

A bottom sheet over a 55 % scrim: grabber, "Change your photo" (30/900), two 140 px option tiles (**Take a photo** / **Choose from gallery**, red 48 px icons), and **Cancel** (68 px outline).

- Use `image_picker`. **No cropping UI.** Centre-crop to a square and resize to 512 px JPEG in code.
- Save locally at once (optimistic), then upload with `PUT /tablet/patient/photo`. On failure, keep the local photo and retry with the run uploads. The latest change wins (server compares `updatedAt`).
- If camera permission is denied, show the system prompt again once, then a short message: "Camera is turned off for HANDS. You can choose from gallery instead."

**Acceptance**
- [ ] The Profile shows name, Patient ID, start date, Streak and birthday from `TabletState`.
- [ ] Both photo options work; the new photo appears on Profile and the Home chip immediately and uploads in the background.
- [ ] Un-pair is a small link, not a button, and opens T6.

---

## T4 · My therapist (`/therapist`)

![My therapist](images/tablet/T4-my-therapist.png)
![My therapist, empty](images/tablet/T4-my-therapist-empty.png)

Read-only. Two columns (5 : 6):

- **Left card:** OT photo (124), name (32/900), "{credentials} · Occupational therapist", the Clinic name with a building icon, a divider, "CONTACT", the phone as **plain large text** (30/800), and the email (24/800). Not buttons or links. Footer: "To change an appointment, please call the clinic."
- **Right column:**
  - **AppointmentCard:** gradient, calendar icon, "NEXT APPOINTMENT", "Thursday, Dec 17" (42/900), "10:30 AM". Empty: `panel` variant "No upcoming appointment" / "Your therapist will add your next visit here." Hide past appointments (date < now).
  - **TherapistNoteCard:** pink, "FROM YOUR THERAPIST", the note (24, line-height 1.45), "Updated Dec 5". Empty: "No note from your therapist yet" / "Notes from {OT first name} will show here."

**Acceptance**
- [ ] All data comes from `TabletState.therapist`, `.appointment` and `.note`; it works offline from the cache.
- [ ] Nothing on this page is editable or tappable except Back.
- [ ] The same OT note also shows on My progress and Run summary (existing cards now read real data).

---

## T5 · Pairing (`/pair`, first launch, done by the OT)

![Step 1](images/tablet/T5-pair-step1.png)

Layout: left gradient panel 440 px (logo, "FIRST-TIME SETUP", "Set up this tablet", "Your OT will set this up for you.", a 2-step list showing done / current / upcoming). Right: fields + NumberPad.

**Step 1**
- **Patient ID:** fixed "P-" prefix + digits (72 tall, 32/900). Tapping the field makes it the NumberPad target.
- **Setup PIN:** 6 `PinBoxes` (52 × 68). The active box has a 3 px `tealMid` border; filled boxes show a dot. When the ID is complete and the field is tapped away, focus moves to the PIN.
- **NumberPad** (96 × 76 keys): 1–9, Clear, 0, backspace. No system keyboard.
- **Continue** (76 tall, gradient): disabled at 50 % opacity until the ID has ≥ 1 digit and the PIN has 6.
- Helper: "6 digits. You'll find them on the Patient's Profile tab in the OT web app."

**Connecting** (`T5-pair-connecting.png`): full gradient, spinner, "Connecting to the clinic…", "Checking Patient ID P-001. This takes a few seconds.", Cancel. It calls `POST /pairing/lookup`.

**Error** (`T5-pair-error.png`): the PIN boxes and ID field turn `redDeep`, plus a pink alert: "That Patient ID and Setup PIN don't match. Check both on the Patient's Profile tab in the OT web app, then try again." Keep the entered ID and clear the PIN on the next key press. After 5 failures in 15 minutes the server returns `429`: show "Too many tries. Please wait 15 minutes, or reset the PIN in the OT web app." No network: "Can't reach the clinic. Check the Wi-Fi and try again."

**Step 2, confirm** (`T5-pair-confirm.png`): photo 168, "Pair this tablet to" / "**Evelyn Hart (P-001)?**" (46/900), "Born March 14, 1952 · Started Oct 2, 2026", **Pair** (84 tall), "Not {first}? Go back".
- Pair calls `POST /pairing/confirm`, stores the device token in secure storage, pulls `TabletState`, then `go('/')`.

**Acceptance**
- [ ] Unpaired tablets always land on `/pair`; no other screen is reachable.
- [ ] Wrong ID or PIN, rate limit and offline each show their message; nothing crashes.
- [ ] After Pair, Home shows the Patient's own data (name, photo, Plan) without restarting the app.
- [ ] The device token is in secure storage, never in shared preferences or logs.

---

## T6 · Un-pair (OT only)

![Un-pair](images/tablet/T6-unpair.png)

A dialog over Profile with a 55 % scrim, 960 px wide. Left: "FOR YOUR OT", "Un-pair this tablet?", "This tablet will forget {name} ({ID}) and go back to the setup screen. Her runs stay saved at the clinic." It also shows the upload status ("{n} runs haven't been sent yet. They upload first."), the Setup PIN boxes, **Cancel**, and **Un-pair** (`redDeep` fill, disabled until 6 digits). Right: NumberPad.

Flow on Un-pair:
1. Requires a connection. Offline: "Connect to the internet to un-pair, so no runs are lost."
2. Drain the upload queue. If any run fails to upload, stop and show "Couldn't send {n} runs. Try again." **Never wipe unsent runs.**
3. `POST /pairing/unpair` with the PIN. A wrong PIN shows the same error style as T5.
4. On success: delete the device token, wipe the drift cache of Patient data (keep app settings), and `go('/pair')`.

**Acceptance**
- [ ] Un-pair is impossible without the correct current PIN.
- [ ] Unsent runs upload before the wipe; the wipe never happens while runs are pending.

---

## T7 · Practice tab: Plan shortcuts

![Practice with Plan shortcuts](images/tablet/T7-practice-plan.png)

When today's Plan has **undone slots for this Exercise**, show a **"FROM TODAY'S PLAN"** section at the top of the Practice tab ("{n} left today · set by your therapist"): one card per undone slot, max 2 shown side by side (112 tall). The first is highlighted (`panel` + `borderStrong`, gradient **Start**); the rest are white with an outline Start. Each card shows a balloon icon, "NEXT · RUN 2 OF 3" / "LATER · RUN 3 OF 3", and "Level 2 · 20 balloons" (24/800). Start = same as tapping the slot on Home.

Below, two columns:
- **Watch how** (compact demo card).
- **"OR PRACTISE FREELY"**: the existing Level picker (88 tall), Balloons stepper, and an outline **Start** (66 tall, `tealDeep` 2 px border). Free runs have no `planItemId`.

With no undone slots (rest day, no Plan, all done), hide the section and show the old layout unchanged.

**Acceptance**
- [ ] Plan shortcut cards match Home's undone slots exactly.
- [ ] Free practice never completes a Plan slot.

---

## Tablet tests

- Unit: slot expansion, next-slot selection, Streak calculation (all cases in §03 §4), upload queue retry and back-off.
- Widget/golden at 1280 × 800: each image in this file.
- Integration: pair → Home → tap the next slot → finish the run → slot done → upload succeeds (mock server).
