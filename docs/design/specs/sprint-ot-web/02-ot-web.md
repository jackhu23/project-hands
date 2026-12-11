# 02 · OT web app spec (W1–W5)

Desktop web app for OTs. Designed at 1440 × 900; must work at 1280 wide and reflow sensibly down to tablet width. The same Carle look as the tablet (tokens in README §3). Stack per decision D1.

## 0. App shell: "Patient-list sidebar B"

Every signed-in page uses this shell (see any W3/W4 image):

```
┌──────────── 300 ────────────┬──────────────── content (max 1200, centred, padding 28/32) ─────────┐
│ Carle logo (white, 26)      │                                                                     │
│ [🔍 Search Patients      ×] │   page content                                                      │
│ [ + Add Patient           ] │                                                                     │
│ YOUR PATIENTS          2 of 3│                                                                     │
│ (●) Evelyn Hart             │                                                                     │
│     P-001 · 1 of 3 done today│                                                                    │
│ (●) Marcus Bell          ⚠  │                                                                     │
│ …                           │                                                                     │
│                             │                                                                     │
│ ─────────────────────────── │                                                                     │
│ (●) Dana Whitfield        ^ │  ← account button, opens the menu upward                            │
└─────────────────────────────┴─────────────────────────────────────────────────────────────────────┘
```

- **Sidebar:** full-height vertical brand gradient (180°), 300 px, padding 24/16, gap 12. It always stays beside the content: below 1200 px wide (`webNarrowBelow`) it narrows to 240 px (`webSidebarNarrowW`) rather than wrapping above, so a resize never remounts the page and loses unsaved edits. A tab's side column (the Plan and Note previews, the Runs rail, the Profile PIN and tablet cards) drops below its main column when the tab is narrower than 760 px (`webSplitBelow`), and tabs, chips and Plan item controls wrap. The layout is supported down to about 768 px wide; narrower is out of scope. **No "HANDS · OT" tag** (removed in review).
- **Search** (white input, 48 tall, search icon left, clear × right when it has text):
  - **Completion filter as you type**: on every keystroke, filter the list to Patients whose **full name or Patient ID contains** the typed text (case-insensitive, trimmed). Highlight the matched substring with a `#FFC9D2` background (`mark`).
  - The counter on the "YOUR PATIENTS" row shows "3" with no query, otherwise "{matches} of {total}".
  - No matches: 'No Patients match "{query}".'
  - Keyboard: `/` focuses search; ↓/↑ move through the results; Enter opens the highlighted Patient; Esc clears.
  - Filtering is client-side on the list already loaded (an OT has tens of Patients, not thousands). Debounce is not needed.
- **Add Patient** (outline-on-gradient, 44 tall) → W3.
- **Patient rows** (min 60 tall, radius 10): avatar 40, name 15/800, sub-line 13 `onTealMuted` = "{ID} · {status}". The status is one of: "{done} of {total} done today", "All done today", "Rest day", "No plan", "No plan · inactive {n} days", "Not paired yet". A ⚠ icon (`redOnTeal`) shows when the Patient **needs attention**: not active for ≥ 3 days, or no Plan. **Selected** row: white fill, `tealDeep` name, `inkMuted` sub-line, `aria-current="page"`.
  - Order: needs attention first, then alphabetical by name. A just-created Patient goes on top with a pink **NEW** tag until they pair.
  - Click → that Patient's **Runs** tab (`/patients/:id/runs`).
- **Account button** (bottom, above a 1 px white 20 % divider): avatar 40 with a white ring, "Dana Whitfield", clinic name, chevron. It opens a **menu upward**: header (avatar, name, "OTR/L · {clinic}"), **My details** → W5 dialog, **Sign out**. Esc and outside-click close it. `aria-haspopup="menu"`, `aria-expanded`.

**Routes**

| Route | Screen |
|---|---|
| `/sign-in` | W1 |
| `/` | Redirect per D4 (last-viewed Patient's Runs, else first Patient, else W2) |
| `/patients/new` | W3 Add Patient |
| `/patients/:id/added` | W3 Patient added |
| `/patients/:id/runs` (default tab) | W4 Runs |
| `/patients/:id/runs/:runId` | W4 Runs + Run summary side panel |
| `/patients/:id/plan` | W4 Plan |
| `/patients/:id/profile` | W4 Profile |
| `/patients/:id/note` | W4 Note & appointment |
| `?details=1` on any route | W5 My details dialog |

**Data:** `GET /patients` loads once per session and on window focus; patient rows refresh every 60 s while the tab is visible, so "today" progress stays current.

---

## W1 · Sign in

![Sign in](images/web/W1-sign-in.png)

Full-page brand gradient, white logo centred at the top, and a white card (max 440) centred: eyebrow "HANDS · FOR OTs", "Sign in" (32/900), Email, Password (with a show/hide eye button), **Sign in** (gradient, 52 tall), "Forgot password? Ask your administrator." The footer shows the clinic name. No self-service reset.

- Errors (inline under the form, `redDeep` on pink): "Email or password is wrong." / "Can't reach the server. Try again."
- On success → `/` (D4).

---

## W2 · No Patients yet

![No Patients](images/web/W2-no-patients.png)

The sidebar list is empty ("No Patients yet. Add your first Patient to see them here.", count 0). Content: a centred card with a users icon, "Welcome, {first name}", "You don't have any Patients yet. Add your first Patient to set their Plan and pair their tablet.", and **Add Patient** (gradient).

---

## W3 · Add Patient

![Add Patient](images/web/W3-add-patient.png)

The "What happens next" panel was **removed** in review. The page is:

1. Title "Add Patient" (eyebrow "NEW PATIENT"), right: "Fields marked * are required".
2. **Patient details** card: Full name * (52 tall); Birthday * (date) and Start date (date, default today, hint "Defaults to today") side by side. Right: a large dashed **photo drop zone** (140 px placeholder avatar, "Add a photo", hint, **Choose file**). JPG or PNG ≤ 5 MB, centre-cropped to a square on upload.
3. **Starting Plan (optional)** card with a **"Set a starting Plan"** switch (on by default). When on: one Plan item row (Exercise select [Balloon Touch; "Tracing (coming soon)" disabled], Difficulty Level 1–4 segmented, Trials number 1–30, Runs ×1, remove), **Add Plan item**, and **Plan days** toggles (M–S, all on). The defaults are Level 1, 10 Trials, ×1, every day. The same component as the W4 Plan editor.
4. Footer bar (`panel`): lock icon + "Next, you'll get a **Patient ID** and **Setup PIN** to pair their tablet." · **Cancel** · **Add Patient →**.

Validation: name required (2–80 chars), birthday required and in the past, start date not more than 1 year in the future. Inline errors under fields; focus moves to the first error.

Submit: `POST /patients` (with the optional `plan`). The photo uploads after creation. → `/patients/:id/added`.

### W3 · Patient added

![Patient added](images/web/W3-patient-added.png)

- **Banner** (gradient, full width): check icon, "PATIENT ADDED", the **name**, "Starts {date} · Starting Plan set" (or "No Plan yet"). Two white tiles: **PATIENT ID** `P-004` and **SETUP PIN** `482 913` (46/900, tabular numbers).
- **Pair their tablet** card: 3 numbered steps (Open HANDS on their tablet / Type the Patient ID and Setup PIN / Check the name, then tap Pair), **Print setup card**, and an illustration of the tablet setup screen with the ID filled in.
- Right column:
  - **TABLET STATUS:** spinner + "Waiting for pairing…" / "This updates on its own once the tablet is paired." Poll `GET /patients/:id` every 5 s while visible. On pair it turns into a teal tick + "Tablet paired".
  - **STARTING PLAN** summary + **Edit their Plan** → W4 Plan.
  - **+ Add another Patient**.
- The new Patient appears at the top of the sidebar with a **NEW** tag.
- **Print setup card:** a print stylesheet (A5 or Letter half page) with the clinic logo, the Patient's name, the ID and PIN in large type, and the 3 steps. Nothing else.

---

## W4 · Patient page

### Header (all tabs)

White card: avatar 72; name (28/900 `tealHeading`); "**P-001** · Age 74 · Practising since Oct 2, 2026"; chips: Streak (pink, flame), "Active 2 hours ago" (`panel`; it turns pink `redDeep` with ⚠ at ≥ 3 days), "Tablet paired" (teal tint) or "Not paired" (`panel`). Right: **Edit Plan** (outline, goes to the Plan tab).

Tabs row (inside the card, top border): **Runs (11) · Plan (3) · Profile · Note & appointment**. Active: `tealDeep` text + 3 px **red** underline. The counts are pills on `panel`. **Runs is the default tab** (changed in review).

### W4 · Runs (default)

![Runs](images/web/W4-runs.png)

Two columns: main (flex) + right rail (~340).

**Main**
1. **4 KPI cards:**
   - ACCURACY (gradient card): pooled `pops / (pops + misses)` over all runs. Sub-line: "All {n} runs · latest {x}%".
   - RUNS: total, sub-line "{c} completed · {s} stopped".
   - PLAN DAYS FINISHED: the current Streak, sub-line "In a row, no missed days".
   - OVERLAPPING / RUN: total ÷ runs, 1 decimal. Sub-line "{k} in {n} runs".
2. **Accuracy over time:** one column per run, oldest → newest (left → right), height ∝ accuracy, value label above, x labels "{day}\nL{level}". Level 2 `tealBright`, Level 3 `tealDeep`, stopped runs at 55 % opacity; legend top-right. Show at most the last 30 runs; scroll horizontally for more.
3. **Every run:** the existing All runs table (same spec as the tablet's `reference/ALL_RUNS_SPEC.md` §4.4–4.5): level filter segmented (All levels / Level n…), columns DATE & TIME · LEVEL · POPPED · ACCURACY · TIME · STATUS · ›, zebra rows, newest first, the whole row clickable → Run summary panel. Paginate at 50 rows ("Show more").

**Rail**
1. **TODAY'S PLAN:** compact checklist (done ✓ struck, NEXT red ring, upcoming grey ring), "{done} of {total}", link "Edit Plan · every day" (or the weekday list).
2. **NEXT APPOINTMENT** (`panel`): calendar icon, "Thu, Dec 17 · 10:30 AM", chevron → Note tab. Empty: "No appointment set".
3. **YOUR NOTE TO {FIRST}** (pink): note text, "Updated Dec 5", **Edit** → Note tab.
4. **SUMMARY** table (All + each level with runs: Runs / Completed / Stopped early / Overlapping touches per run; values 18/900; "Stopped early" > 0 in `redDeep`) and **RUNS BY LEVEL** bars, both exactly as in `reference/ALL_RUNS_SPEC.md` §4.2–4.3. The summary ignores the level filter.

Empty (no runs yet): the KPIs show "—", the chart and table are replaced by "No runs yet. Runs appear here after {first} practises on the tablet.", and the rail still shows the Plan, appointment and note.

### W4 · Run summary side panel

![Run summary panel, layout reference](images/web/W-run-summary-panel-layout-ref.png)

> This image is from an earlier shell (left nav). **Use only the panel on the right** as the reference; the page behind it is now the B shell + Runs tab.

Opens over the Runs tab (scrim 45 %), right-aligned, `min(780px, 100%)` wide, full height, scrolls on its own. The content mirrors the tablet Run summary (`reference/RUN_SUMMARY_SPEC.md`) **without** Patient-only actions (no "Go again", no "Back to today's plan"):
- Gradient header: "BALLOON TOUCH · RUN SUMMARY", "Dec 8, 2026 · 9:12 AM · Level 2", **Newer / Older run** buttons (also ← / → keys), close × (Esc).
- Result banner, the Accuracy and Reaction Time stat cards (with "Level n average"), Reaction time per balloon bars, "Where the balloons were" map with Miss rings, THIS RUN detail card, and a DETAILS card (misses per balloon, overlapping touches, pauses).
- URL `/patients/:id/runs/:runId` so it can be linked to and reloaded.

### W4 · Plan

![Plan editor](images/web/W4-plan.png)

- **Plan items** card: header labels (EXERCISE · DIFFICULTY LEVEL · TRIALS · RUNS). Each row has a drag handle (reorder; also **Alt+↑/↓** for keyboard), Exercise select, Level 1–4 segmented, Trials number input (1–30), Runs stepper ×1–×5, and a remove button. **Add Plan item** (dashed, full width) adds Level 2 · 10 Trials · ×1.
- **Plan days** card: 7 round toggles (M T W T F S S, `aria-pressed`) + "Rest days are skipped and don't break the Streak."
- **Save bar:** pink "● Unsaved changes" + **Discard** + **Save Plan** while dirty; teal "✓ Plan saved" after saving. Warn on navigation away while dirty (browser `beforeunload` + in-app confirm).
- Right: **PREVIEW · {FIRST}'S TABLET**: a mini gradient "Today's plan" with the plan-days text and one row per slot (×N expanded), the first marked NEXT. Caption "Each run is its own row on the tablet. The first undone row is marked NEXT."
- The "Changes reach the tablet the next time it's opened or refreshed." line was **removed** in review. Don't show it.
- Empty (no items): icon, "No Plan yet", "Add the first Plan item.", **Add Plan item**. The preview shows "Your therapist hasn't set a plan yet".
- Save = `PUT /patients/:id/plan` (the whole Plan replaced, versioned). Editing today's Plan affects **today**: slots already done stay done if their item still exists (matched by `planItemId`); removed items drop off.

### W4 · Profile

![Profile](images/web/W4-profile.png)

- **Profile** form: photo (104) + **Upload new photo** + "{First} can also change her photo on the tablet. The latest change wins."; Full name; Birthday; Start date; **Save changes**.
- Rail:
  - **SETUP PIN:** masked "••• •••" + **Show** (reveals for 30 s, logged), "Use with Patient ID P-001 to pair a tablet.", **Reset PIN** (outline `redDeep`) with the warning "Resetting un-pairs their current tablet. You'll need to pair it again." Reset opens a confirm dialog, then shows the new PIN once in a large tile.
  - **TABLET:** "Paired Oct 2, 2026", "Last synced 2 hours ago · {n} runs waiting" (from the device heartbeat). Not paired: "Not paired yet" + link to the pairing help.

### W4 · Note & appointment

![Note and appointment](images/web/W4-note-appointment.png)

Two rows, each a form + a **PREVIEW · ON THE TABLET** (a mini tablet frame showing exactly how it renders):
- **Note to {First}:** textarea, max 280 chars with a counter, "Last updated Dec 5", **Save note**. Helper: 'Shown as "From your therapist" on her tablet: My progress, each Run summary and My therapist.' Empty saves are allowed and clear the note.
- **Next appointment:** Date + Time inputs (the OT's local time), **Save appointment**, **Clear appointment**. Only one upcoming appointment (no calendar or recurrence).

---

## W5 · My details (from the account button)

![My details](images/web/W5-my-details.png)

A dialog over the current page (820 wide): photo + **Change photo**, Full name, Credentials, Phone, Email, and Clinic (read-only, "Set by your administrator."). Right: **WHAT PATIENTS SEE**, a mini "My therapist" card preview. Footer: **Cancel** / **Save details**. Esc closes; focus is trapped; on save, focus returns to the account button.

---

## States (every data view)

| State | Image | Rule |
|---|---|---|
| Loading | `images/web/W-state-loading.png` | Skeletons in the card shapes (sidebar rows, header, KPI cards, chart, table). No full-page spinner. Show skeletons only if loading takes > 300 ms. |
| Couldn't load | `images/web/W-state-couldnt-load.png` | A card in the content area: cloud-off icon, "Couldn't load this", "We couldn't reach the server. Check your connection and try again. Nothing has been lost.", **Try again**. The sidebar keeps its last list. |
| Empty | per screen above | Real empty states only. Never filler data. |
| Saving | buttons | The button shows a spinner and is disabled; on success a toast ("Plan saved") for 3 s; on failure an inline error and the form keeps its values. |

## Accessibility (web)

- Every control is reachable by keyboard in visual order; visible focus ring `3px rgba(10,129,153,.45)`.
- Sidebar: `aside aria-label="Your Patients"`, search `role="search"`, list `nav aria-label="Patient list"`, live count `role="status"`.
- Tabs are links with `aria-current="page"` (each tab is a route).
- Tables use real `<table>` with `th scope`.
- Dialogs and panels: focus trap, Esc to close, return focus to the opener.
- Contrast per README §3. Don't rely on colour alone (the ⚠ icon accompanies the warning colour; STOPPED has text).
