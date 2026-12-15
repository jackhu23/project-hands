> **Read this first (project lead, 2026-12-09).** This spec was written before the architecture decisions. Where it disagrees with them, these win:
>
> - **Backend:** ADR 0003. Both apps use the Supabase client directly, and Row Level Security does the protecting. Pairing is normal Supabase sign-in with the setup PIN. There's no custom REST API, device tokens, pairing tickets, ETags, rate limits or audit log. Section 6 of `03-data-and-api.md` describes **behaviour and data shapes only**, not endpoints to build. The only Edge Functions are *create Patient* and *reset PIN*.
> - **Touch Samples are uploaded** with every ended run (ADR 0003), not deferred.
> - **Plan items are matched by settings:** any completed run with the same Exercise, Difficulty Level and Trials completes a Plan item, however it was started (CONTEXT.md). A free-practice run *can* complete one, so ignore "Free runs never complete slots".
> - **The Exercise Demo animation is unchanged.** T7 only shows it in a smaller card.
> - **Tablet code follows the app as it is:** `Navigator` routes, no Riverpod, no go_router, no `flutter_secure_storage`. The web app may use go_router.
> - **No golden tests.**
> - The issue plan lives in GitHub issues tagged `[A0]`…`[F2]`, not in this folder. The product requirements are `docs/prd/0006-ot-web-app-and-cloud-backend.md`.

# HANDS sprint spec: Patient tablet updates + OT web app

**Status:** design approved (tablet T1–T7, OT web "Patient-list sidebar B")
**Design canvas:** HANDS · Sprint mocks (Claude Design). The PNGs in `images/` are exported from it.
**Theme:** Direction C "Carle Health, full colour" (`lib/theme/hands_theme.dart`). Terms follow `CONTEXT.md`.

> **For the coding agent:** read this file first, then the spec for the part you're building:
>
> | File | What it covers |
> |---|---|
> | [`01-tablet.md`](01-tablet.md) | Flutter tablet app changes (T1–T7) |
> | [`02-ot-web.md`](02-ot-web.md) | New OT web app (W1–W5) |
> | [`03-data-and-api.md`](03-data-and-api.md) | Domain model, sync, pairing, streak rules, API contract |
> | [`04-issues.md`](04-issues.md) | Epics and issues in build order, with acceptance criteria |
> | [`issues.csv`](issues.csv) | The same issues as a CSV, for importing into a tracker |
> | `reference/` | Existing specs this one builds on: `ALL_RUNS_SPEC.md`, `RUN_SUMMARY_SPEC.md`, `DESIGN_HANDOFF.md`. **Therapist mode in DESIGN_HANDOFF §4.5 is superseded**: there is no Therapist mode on the tablet any more. |
>
> Every screen has an image. Where an image and the text disagree, **the text wins**: the images are mockups with demo data.

---

## 1. What we're building

![Flow overview](images/flow-overview.png)

HANDS is a landscape tablet app for post-stroke hand rehabilitation. A **Patient** does short Exercises (today: **Balloon Touch**). Their **OT** now gets a **desktop web app** to create Patients, set each Patient's **Plan**, leave an **OT note**, set the **next appointment** and review **Exercise Runs**. The tablet is set up once by the OT (**Pairing**), so the Patient never signs in.

The main flow this sprint must support end to end:

1. OT creates a Patient on the web → gets a **Patient ID** (P-004) and a 6-digit **Setup PIN**.
2. OT pairs the Patient's tablet with that ID and PIN.
3. OT sets the Plan on the web.
4. The tablet shows **Today's plan**; the Patient taps an item to start that exact run.
5. Runs upload; the OT reviews them on the Patient's **Runs** tab.

**Removed:** the tablet's "Therapist" (lock) mode. All OT work moves to the web app. The tablet button becomes the Patient-facing **My therapist** page.

## 2. Screen index

### Tablet (1280 × 800 landscape, Flutter)

| ID | Screen | Image |
|---|---|---|
| T1/T2 | Home: new header + Today's plan in progress | `images/tablet/T1-T2-home-plan-in-progress.png` |
| T2 | Home: all done for today (streak +1) | `images/tablet/T2-home-all-done.png` |
| T2 | Home: rest day + offline note | `images/tablet/T2-home-rest-day.png` |
| T2 | Home: no Plan + pull-to-refresh | `images/tablet/T2-home-no-plan.png` |
| T2 | Home: loading | `images/tablet/T2-home-loading.png` |
| T3 | Patient profile | `images/tablet/T3-profile.png` |
| T3 | Change photo sheet | `images/tablet/T3-profile-photo.png` |
| T4 | My therapist | `images/tablet/T4-my-therapist.png` |
| T4 | My therapist: empty | `images/tablet/T4-my-therapist-empty.png` |
| T5 | Pairing step 1 (ID + PIN) | `images/tablet/T5-pair-step1.png` |
| T5 | Pairing: wrong ID or PIN | `images/tablet/T5-pair-error.png` |
| T5 | Pairing: connecting | `images/tablet/T5-pair-connecting.png` |
| T5 | Pairing step 2 (confirm Patient) | `images/tablet/T5-pair-confirm.png` |
| T6 | Un-pair dialog (OT only) | `images/tablet/T6-unpair.png` |
| T7 | Practice tab with Plan shortcuts | `images/tablet/T7-practice-plan.png` |

### OT web app (desktop, designed at 1440 wide, must hold up at 1280 and reflow down to about 768; layout rules in 02 §0)

| ID | Screen | Image |
|---|---|---|
| W1 | Sign in | `images/web/W1-sign-in.png` |
| W2 | No Patients yet (first sign-in) | `images/web/W2-no-patients.png` |
| W3 | Add Patient (with optional starting Plan) | `images/web/W3-add-patient.png` |
| W3 | Patient added (ID + PIN, pairing help) | `images/web/W3-patient-added.png` |
| W4 | Patient · **Runs** (default tab) | `images/web/W4-runs.png` |
| W4 | Patient · Run summary side panel (layout reference) | `images/web/W-run-summary-panel-layout-ref.png` |
| W4 | Patient · Plan editor | `images/web/W4-plan.png` |
| W4 | Patient · Profile + Setup PIN | `images/web/W4-profile.png` |
| W4 | Patient · Note & appointment | `images/web/W4-note-appointment.png` |
| W5 | My details (from the account button) | `images/web/W5-my-details.png` |
| — | Loading state | `images/web/W-state-loading.png` |
| — | Couldn't load state | `images/web/W-state-couldnt-load.png` |

## 3. Design tokens (shared by both apps)

All colours already exist in `hands_theme.dart`. The web app must use the **same token names and values** (see issue `F-3`).

| Token | Hex | Use |
|---|---|---|
| tealBright | `#0A8199` | gradient start |
| tealMid | `#00627C` | gradient middle, toggles, pop dots |
| tealDeep | `#003A4E` | gradient end, selected segments, text on white buttons |
| tealHeading | `#00657F` | card and section titles |
| tealLink | `#00546B` | links, metric numbers, Patient IDs |
| red | `#C8102E` | eyebrow labels, line icons, NEXT ring, active tab underline. **Not for errors** |
| redDeep | `#A50D26` | warnings and errors as text (on pink), "Stopped early" > 0 |
| redOnTeal | `#FFC9D2` | eyebrow text on the gradient |
| ink / inkMuted | `#0B2D3C` / `#3F5966` | body / secondary text |
| panel | `#E5EBEE` | highlighted panels, table headers |
| skeleton | `#E5EBEE` | loading skeletons in both apps, the same fill as the initials avatars (`panel`); shimmer highlight `#F7FAFB` |
| border / borderStrong / borderControl | `#D4DEE3` / `#8FA9B4` / `#C5D3DA` | cards / outline buttons / inputs and chips |
| onTealMuted | `#D3E8EE` | secondary text on the gradient |
| pinkPill / pinkCard / noteText | `#FCE4E8` / `#F9E6E9` / `#7A0A1C` | pills, OT note card |
| completedTint / completedText | `#E1F0F3` / `#00546B` | COMPLETED pill, "Tablet paired" chip |
| stopped | `#F0A3B0` | stopped segment in bars |
| zebra | `#F7FAFB` | odd table rows |
| webCanvas | `#F4F7F8` | web page background (new) |
| **streakFire** (new) | `#E8590C → #B23A0A` | streak badge gradient on the "all done" day (white text, `#FFD166` flame) |

- **Brand gradient:** 105°, `#0A8199 0% → #00627C 45% → #003A4E 100%`. Vertical version (180°) for the web sidebar.
- **Type:** Nunito 400/600/700/800/900. Bundle the font files in both apps (clinic networks may block Google Fonts).
- **Shape:** cards and buttons 12 px radius (web inputs 10 px); pills fully round.
- **Icons:** thin stroke line icons (2–2.5 px), red on cards. No emoji.
- **Touch targets:** tablet ≥ 56 px (primary buttons 72–84 px). Web ≥ 40 px, keyboard accessible.
- **Contrast:** all text ≥ 4.5:1 (≥ 3:1 for ≥ 18.66 px bold). Text on the gradient stays ≥ 18 px bold or uses `onTealMuted` at ≥ 16 px on the dark end.

## 4. Vocabulary (use exactly in UI copy and code)

| Use | Never |
|---|---|
| Patient | user, client |
| OT; "your therapist" on the tablet | doctor, clinician |
| Plan, Today's plan, Plan item | prescription, program, schedule |
| Rest day | day off |
| OT note ("From your therapist" on the tablet) | message, chat |
| Streak | combo, chain |
| Exercise Run (UI: "run") | game, round |
| Difficulty Level ("Level 2") | stage, mode |
| Trials (balloons in Balloon Touch) | reps, attempts |
| Pair / Un-pair this tablet | log in / sign in (for Patients) |

Never write "prescribe" or "prescription" anywhere.

## 5. Demo data (seed this; all fictional)

- **Clinic:** Demo Hand Therapy Clinic, Urbana
- **OT:** Dana Whitfield, OTR/L · (217) 555-0142 · dana.whitfield@example.com
- **P-001 Evelyn Hart:** born 1952-03-14, started 2026-10-02, Streak 12, Plan every day: Balloon Touch · L2 · 20 Trials ×2, Balloon Touch · L3 · 10 Trials ×1. OT note: "Great progress this week! Try to keep your wrist resting on the table while you reach." (updated Dec 5). Next appointment Thu Dec 17, 10:30 AM.
- **P-002 Marcus Bell:** born 1961-07-30, started 2026-11-18, Streak 0, **no Plan**, last active 4 days ago.
- **P-003 Rosa Delgado:** born 1948-01-05, started 2026-09-09, Streak 4, Plan on **Mon/Wed/Fri only**.
- The 11 sample runs for Evelyn shown in `W4-runs.png` are listed in `03-data-and-api.md` §8, together with the extra days needed to make her Streak 12. With the full seed the Runs totals are larger than the mock; §8 explains why.

## 6. Decisions you need before building (blocking)

| # | Decision | Recommendation (used as the default in the issues) |
|---|---|---|
| D1 | Web app stack | **Flutter Web**, in the same repo as a second app target, sharing `hands_theme.dart`, domain models and the API client. React or Next.js is fine too: the spec doesn't depend on it, but issue `F-3` then means porting the tokens to CSS variables. |
| D2 | Backend | **Supabase** (Postgres, Auth for OTs, Storage for photos, Edge Functions for pairing). Any REST backend that implements `03-data-and-api.md` §6 works. |
| D3 | Setup PIN storage | The web app shows the PIN again ("Show"), so it must be recoverable: store it **encrypted** (not just hashed), and also store a hash for verification. |
| D4 | Web landing page | After sign-in, open the **last-viewed Patient's Runs tab**. If there is none, open the first Patient in the list. With no Patients, show W2. |
| D5 | Time zone | Plan days, streaks and "today" are in the **Patient tablet's local time zone**, which the tablet reports to the server. |

## 7. Out of scope

Patient-side gamification beyond the Streak badge, messaging or replies, calendars or recurring appointments, admin console, creating OT accounts (seed them), reassigning Patients, scheduling future Plans, a different Plan per day, level limits for free practice, Tracing gameplay.
