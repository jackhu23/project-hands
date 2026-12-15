# Design brief: Patient profile, My therapist, Pairing, and the OT web app

**For Claude Design.** Please make mockups for two things:

1. **Tablet app updates:** new and changed screens in the existing HANDS Patient app.
2. **OT web app:** a new desktop web app where Occupational Therapists (OTs) manage their Patients and set their Plans.

Both must look like the existing **Direction C "Carle Health, full colour"** design. If you have them, attach `docs/design/DESIGN_HANDOFF.md`, `docs/design/reference_mockups/*.dc.html`, `docs/design/specs/all-runs/` and `docs/design/specs/run-summary/` alongside this brief. The essentials are repeated below so this brief stands on its own.

**Also attach screenshots of the current app** (one per screen listed in "What the app looks like today" below). They're the ground truth: where a screenshot and the reference mockups disagree, follow the screenshot.

---

## 0. What the app looks like today (built, Direction C)

New designs must slot into these existing screens, not restyle them.

- **Home:** gradient hero with the Carle logo, a **"Patient P-xxxx" chip** (person icon) and a **"Therapist" button with a lock icon** top-right; **"Today's plan"** below, currently always the empty state "Your therapist hasn't set a plan yet"; Exercise cards (Balloon Touch, plus "A third exercise will appear here when it's ready.").
- **Balloon Touch hub:** two tabs.
  - **Practice:** "STEP 1 · WATCH HOW" (Exercise Demo), "STEP 2 · SET UP YOUR RUN" (Difficulty Level picker "Level 1–4", Balloons count), **Start**.
  - **My progress:** Accuracy, Reaction Time, runs completed, Accuracy-over-time chart, recent runs, a pink **"FROM YOUR THERAPIST"** card (placeholder today), and **"See all runs →"**.
- **Exercise Run:** branded stage, progress pill, a single **Pause** button that opens *Keep going* / *Watch the demo again* / *End this run*.
- **Run complete:** "Well done!" with *Go again* / *Back to today's plan*.
- **Run summary:** SUMMARY, BALLOONS POPPED, a map of balloons and Misses ("Tap a bar or a balloon"), a "FROM YOUR THERAPIST" card, *Back to my progress*.
- **All runs:** count summary, **RUNS BY LEVEL** bars, a level-filtered run table ("Every run"); rows open the Run summary.
- **Therapist:** a stub that says settings are coming soon.

**Superseded:** `DESIGN_HANDOFF.md` describes the Therapist button as a lock to OT-only settings (Plan editor, finger, limits). That's replaced by this brief: **there is no Therapist mode on the tablet any more.** The button becomes the Patient-facing "My therapist" page, and all OT work moves to the web app.

---

## 1. Product in one paragraph

HANDS is a landscape tablet app for post-stroke hand rehabilitation. A **Patient** does short fine-motor Exercises (today: **Balloon Touch**, where they pop balloons with one finger), and the app records every touch. Their **OT** works from a desktop web app: creating Patients, setting each Patient's **Plan** (the runs to do on chosen weekdays), leaving an **OT note**, and reviewing results. The Patient's tablet is set up once by the OT (**Pairing**), so the Patient never signs in.

**Users to design for:**
- **Patients:** adults, often older, after a stroke, with **limited hand control and sometimes fatigue or low vision**. Use big touch targets (≥ 56 px, ideally larger), one action per screen, no small text fields, no drag-precision gestures for anything important, and warm, encouraging copy.
- **OTs:** clinicians at a desk with a mouse and a large screen. Prioritise information density and speed: tables, filters, keyboard-friendly forms.

---

## 2. Visual language (match the existing app)

- **Type:** Nunito throughout.
- **Brand gradient banner** (hero headers): teal `#0A8199` → `#00627C` → deep teal. White text on it; secondary text `#D3E8EE`; eyebrow labels on teal `#FFC9D2`.
- **Red uppercase eyebrow labels** and **red line icons**: `#C8102E`.
- **Headings** teal `#00657F`; links and metric numbers `#00546B`; body ink `#0B2D3C`; muted text `#3F5966`.
- **Cards:** white, border `#D4DEE3`, soft teal-tinted shadow, rounded corners. Highlighted panel `#E5EBEE`.
- **Pills:** pink `#FCE4E8` with text `#A50D26`; "COMPLETED" pill teal tint `#E1F0F3`.
- **"From your therapist" note card:** pink `#F9E6E9`, body text `#7A0A1C`. It already exists on My progress and Run summary, so reuse its style for the OT note wherever it appears.
- **Tables:** zebra rows `#F7FAFB`; stopped runs shown in `#F0A3B0`.
- **Logo:** Carle Health logo in white on the gradient (placeholder is fine).
- **Motion:** short and gentle; respect reduce-motion.

---

## 3. Vocabulary (use these exact words in UI copy)

| Use | Never use |
|---|---|
| Patient | user, client |
| OT, "your therapist" (Patient-facing) | doctor, clinician |
| Plan, "Today's plan", Plan item | prescription, program, schedule |
| Rest day | day off |
| OT note ("From your therapist" on the tablet) | message, chat |
| Streak | combo, chain |
| Exercise Run (UI may say "run") | game, round, level |
| Difficulty Level ("Level 2") | stage, mode |
| Trials (balloons in Balloon Touch) | reps, attempts |
| Pair / Un-pair this tablet | log in, sign in (for Patients) |

Never say "prescribe" or "prescription" anywhere; Patients read it as medication.

---

## 4. Synthetic demo data (use in mockups)

All of it is fictional.

- **Clinic:** Demo Hand Therapy Clinic, Urbana
- **OT:** Dana Whitfield, OTR/L · (217) 555-0142 · dana.whitfield@example.com
- **Patients:**
  - **P-001** Evelyn Hart, born Mar 14 1952, started Oct 2 2026, Streak 12
  - **P-002** Marcus Bell, born Jul 30 1961, started Nov 18 2026, Streak 0
  - **P-003** Rosa Delgado, born Jan 5 1948, started Sep 9 2026, Streak 4, Plan on Mon/Wed/Fri only
- **Evelyn's Plan (every day):** Balloon Touch · Level 2 · 20 Trials ×2, Balloon Touch · Level 3 · 10 Trials ×1
- **OT note for Evelyn:** "Great progress this week! Try to keep your wrist resting on the table while you reach." (Updated Dec 5)
- **Next appointment:** Thu, Dec 17 · 10:30 AM

Patient photos: generated, clearly fictional faces or illustrated avatars.

---

## 5. Tablet app (landscape, 1280 × 800)

Keep every existing screen as it is unless it's listed here. The Patient-side gamification redesign belongs to another teammate and is **out of scope**.

### T1. Home: header changes
- The top-right **"Patient P-xxx" chip becomes the Patient's photo + first name** ("Evelyn"). Tapping it opens **Patient profile** (T2).
- The old **"Therapist" button with a lock icon becomes "My therapist"**, with no lock. Tapping it opens **My therapist** (T3).
- Optional: a small **Streak** badge in the header ("🔥 12 days" or a line-icon equivalent, in the red line-icon style).

### T2. Home: Today's plan (now real data)
States to show:
1. **Plan day, in progress:** items as a checklist (done = ticked, struck through, muted; next = white row, red ring, "NEXT" label; upcoming = outline ring). **Tapping an item starts that exact run**, and the settings are shown, not edited.
2. **All done for today:** headline "All done for today", list stays visible, Streak visibly advanced.
3. **Rest day:** friendly copy ("Rest day: no plan today. You can still practise if you like."), with Exercise cards still usable.
4. **No Plan set:** "Your therapist hasn't set a plan yet" (already exists).
5. **Pull-to-refresh:** show the refresh indicator on Home.
6. **Offline:** a subtle, non-alarming note ("Offline: your runs are saved and will upload later").

### T3. Patient profile (new)
- Large photo with **one big "Change photo"** button, which opens a two-option sheet: **Take a photo** / **Choose from gallery**. No cropping UI.
- Full name, **Patient ID** (P-001), Start date ("Patient since Oct 2, 2026" on OT web, "Started Oct 2, 2026" on the tablet), current **Streak** shown prominently and celebratorily ("12-day streak: every Plan finished for 12 Plan days in a row").
- Birthday may appear in small text.
- At the bottom, a discreet text link **"Un-pair this tablet"**, for the OT only. It opens T6.

### T4. My therapist (new, replaces the old Therapist settings screen)
- OT photo, name and credentials, **Clinic** name.
- **Next appointment** card (date and time), or "No upcoming appointment".
- **From your therapist** card: the OT note with "Updated Dec 5", or an empty state.
- **Contact:** phone and email as plain, large text (not buttons).
- Read-only. The Patient cannot reply or edit.

### T5. Pairing (first launch, done by the OT)
- Step 1: "Set up this tablet". **Patient ID** field + **Setup PIN** (6 digits, large number pad). Copy addressed to the OT ("Your OT will set this up for you").
- Step 2: confirmation: "Pair this tablet to **Evelyn Hart (P-001)**?" with her photo → **Pair**.
- Error state: wrong ID or PIN. Loading state while it connects.

### T6. Un-pair (OT only)
- Dialog asking for the Setup PIN, with a warning that unsent runs will upload first, then **Un-pair**.

### T7. Balloon Touch hub, Practice tab: Plan shortcuts
- When today's Plan has undone items for this Exercise, show a **"From today's plan"** section at the top with one-tap **Start** cards ("Level 2 · 20 balloons → Start"). Free settings (Level picker, balloon count) stay below, labelled "Or practise freely".

---

## 6. OT web app (desktop, design at 1440 × 900; should also hold up at 1280 wide)

The same Carle look, adapted for desktop: gradient top bar or left sidebar with the logo, cards, red eyebrow labels, and Nunito. Reuse the tablet's **All runs** and **Run summary** designs (see specs) inside the Patient page, adapted to the wider layout, **without** Patient-only actions ("Go again", "Back to today's plan").

### W1. Sign in
Email + password, Carle branding, and a "Forgot password? Ask your administrator" line (there's no self-service reset in the demo).

### W2. My Patients (home)
- A table or card list: photo, name, **Patient ID**, **last active** ("2 hours ago", "4 days ago" in warning colour), **today's progress** ("2 of 3 done", "All done", "Rest day", "No plan"), Streak.
- Search by name or ID. **New Patient** primary button.
- Empty state for an OT with no Patients.

### W3. New Patient
- Form: full name, birthday, start date (default today), photo upload.
- On save: a success panel showing the assigned **Patient ID (P-004)** and the **Setup PIN**, with instructions: "Enter these on the tablet to pair it." Offer **Set their Plan now**.

### W4. Patient page
Header: photo, name, ID, age, start date, Streak, last active. Tabs:

- **Plan:** the Plan editor.
  - A list of Plan items, each row: Exercise (dropdown; Balloon Touch for now, Tracing coming soon), Difficulty Level (1–4 segmented control), Trials (number), and a remove action. Drag handle to reorder. **Add Plan item**.
  - **Weekday toggles** (M T W T F S S, all on by default), with helper text "Rest days are skipped and don't break the Streak."
  - Save, plus an "unsaved changes" state. Note: "Changes reach the tablet the next time it's opened or refreshed."
  - Empty state: "No Plan yet. Add the first Plan item."
- **Runs:** the reused **All runs** view (count summary, runs-by-level bars, level-filtered run table). Clicking a row opens the reused **Run summary**, as a full page or a large side panel.
- **Profile:** edit name, birthday, start date, photo (note: "The Patient can also change their photo; the latest change wins"). **Setup PIN:** show / **Reset PIN** (warning: "Resetting un-pairs their current tablet").
- **Note & appointment:** a textarea for the **OT note** (shows "Last updated Dec 5", and a preview of how it appears on the tablet), and a date-time picker for the **Next appointment**.

### W5. My details
The OT's own name, credentials, photo, phone, email, and Clinic (read-only in the demo), with a preview: "This is what your Patients see under My therapist."

---

## 7. States to cover

For every data screen: **loading skeleton**, **"Couldn't load this" + Try again**, and **empty state**. Real empty states only; never filler data in the shipped design.

## 8. Out of scope (don't design)

Patient-side gamification (owned by another teammate), messaging or replies, calendars or recurring appointments, admin console, creating OT accounts, reassigning Patients, scheduling future Plans, per-day different Plans, level limits for free practice, Tracing gameplay.

## 9. Deliverables

1. Tablet: T1–T7, including the listed states.
2. Web: W1–W5, including the listed states.
3. One overview board that shows the flow: OT creates Patient (W3) → pairs tablet (T5) → sets Plan (W4) → Patient sees Today's plan (T2) → OT reviews Runs (W4).
