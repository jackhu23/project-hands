# Project HANDS

[![CI](https://github.com/jackhu23/project-hands/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/jackhu23/project-hands/actions/workflows/ci.yml)

A Flutter tablet app for post-stroke hand rehabilitation, for iPad and Android tablets.

Before writing code, read [CONTEXT.md](CONTEXT.md) (the glossary: Patient, Session, Exercise Run, Trial, Action, Touch Sample), [ADR 0001](docs/adr/0001-flutter-for-the-tablet-app.md) (why Flutter) and the [foundation PRD](docs/prd/0001-project-foundation.md).

## Prerequisites

Install these once per machine.

**macOS** (needs [Homebrew](https://brew.sh)):

```sh
brew tap leoafarias/fvm
brew install fvm
brew install cocoapods
```

Also install Xcode from the App Store, for the iOS Simulator and iPad builds. Open it once to finish its first-launch setup and download the iOS platform (Xcode → Settings → Components), then run `sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`.

**Windows** (needs [Chocolatey](https://chocolatey.org/install), installed from an **admin** PowerShell):

```powershell
choco install fvm -y
```

Also turn on **Developer Mode**: search Settings for "Developer Mode" (it is under System → Advanced on Windows 11 24H2 and later, System → For developers before that). FVM and Flutter plugins use symlinks, which fail without it.

**Both:** install [Android Studio](https://developer.android.com/studio) for the Android SDK and emulator. In Device Manager, create a tablet emulator (for example Pixel Tablet).

## Setup

From the repo root, on any OS:

1. `fvm install` downloads the Flutter version pinned in `.fvmrc` (Dart included).
2. `fvm flutter pub get` fetches the packages locked in `pubspec.lock`.
3. `fvm dart run tool/setup.dart` checks the result and prints `Setup OK` or what to fix.

Then accept the Android licenses once with `fvm flutter doctor --android-licenses`, and run `fvm flutter doctor` to confirm the Android (and on Mac, Xcode) toolchain is ready.

Always run Flutter through FVM (`fvm flutter ...`, `fvm dart ...`), or point your editor at `.fvm/flutter_sdk`, so you build with the pinned version, not a global one.

## Daily testing loop

`fvm flutter devices` lists what you can run on, and `fvm flutter run -d <device> --dart-define-from-file=config/supabase.json` starts the app there, on the hosted Supabase project (pair it with a seeded Patient, below). Tests use the fake backend and stay offline. Before pushing, run the same checks CI does:

```sh
fvm dart format --output=none --set-exit-if-changed .
fvm flutter analyze
fvm flutter test
```

**Windows:** test on the Android tablet emulator (`fvm flutter emulators --launch <id>`) and on a physical Android tablet with USB debugging turned on. You can't build for iPad on Windows. CI builds iOS on every change that can break it, and Mac teammates check behaviour on an iPad.

**macOS:** everything above, plus the iOS Simulator (`open -a Simulator`) and a physical iPad. The first time you run on an iPad, open `ios/Runner.xcworkspace` in Xcode and choose your Apple ID team under Signing & Capabilities.

**Anything metric-related** (touch timing, accuracy, Touch Samples) must be tested with a real finger on a physical tablet. Emulators and mouse clicks don't produce realistic touch data.

### Testing on the other platform

The device smoke test ([`integration_test/smoke_test.dart`](integration_test/smoke_test.dart)) opens the real app, plays one Exercise Run at Level 1, opens it from My progress, and takes a screenshot at each step. Use it to check a branch on the platform you don't have.

**In GitHub:** go to Actions → **Device smoke test** → **Run workflow**. Pick the branch and the platform (`android`, `ios` or `both`). It runs on an Android tablet emulator and an iPad simulator. When it finishes, the screenshots are under the run's **Artifacts** (`screenshots-android`, `screenshots-ios`). If one platform fails, the other still runs. It only runs when started this way, never on pull requests or pushes.

**Locally,** with an emulator, simulator or tablet connected:

```sh
fvm flutter drive -d <device> --driver=test_driver/integration_test.dart --target=integration_test/smoke_test.dart
```

The screenshots land in `build/screenshots/`. The test uses the device's own database, so it adds a run to whatever history the app on that device already has. On an emulator without GPU acceleration, add `--no-enable-impeller`.

## CI

GitHub Actions ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs on every pull request and every push to `main`.

- **Every pull request:** format, analyze and tests (`checks`), plus the setup script on Linux, macOS and Windows (`setup-script`).
- **Only when a pull request touches build-sensitive files**, as decided by the `changes` job (`pubspec.yaml`, `pubspec.lock`, `.fvmrc`, `ios/`, `android/` or the CI files): the Android build (`build-android`) and the iOS build (`build-ios`). Otherwise they show as skipped, which counts as passing.
- **Every push to `main`:** all of the above, including both builds.

A new push to a pull request cancels its older run.

## Cloud backend (Supabase)

There's one hosted Supabase project, used for both development and the demo ([ADR 0003](docs/adr/0003-supabase-with-on-device-cache-and-outbox.md)).

- **Project URL and publishable key** (formerly the anon key) are public by design, since Row Level Security protects the data. They're committed in [`config/supabase.json`](config/supabase.json). `SupabaseCloudBackend.initialize()` ([`lib/cloud/supabase_cloud_backend.dart`](lib/cloud/supabase_cloud_backend.dart)) reads them from `--dart-define-from-file=config/supabase.json`. That backend is checked by hand against the hosted project with `fvm flutter test tool/supabase_check_test.dart --dart-define-from-file=config/supabase.json` (it adds one synthetic Patient each run).
- **Access token and database password** are needed to apply migrations and deploy Edge Functions. They're stored as the GitHub secrets `SUPABASE_ACCESS_TOKEN` and `SUPABASE_DB_PASSWORD`, ready for the migrate and deploy workflows that later issues add. To work locally, copy `.env.example` to `.env` (git-ignored) and fill it in: ask the project lead to add you to the Supabase project, then create your own access token under Account → Access Tokens and get the database password from the project lead.
- **The secret key** (formerly the service role key) bypasses Row Level Security. It's never committed and never put in GitHub secrets. It lives only in Supabase, which gives it to Edge Functions automatically.
- **The schema** is SQL migrations in [`supabase/migrations/`](supabase/migrations/), reviewed in pull requests like code. CI applies them to an empty Supabase Postgres in Docker and runs [`supabase/tests/schema_test.sql`](supabase/tests/schema_test.sql); `test/cloud_schema_test.dart` checks that the recorded-data tables still mirror the drift tables in `lib/database.dart`, so a change to one needs a migration for the other.

## OT web app hosting (Vercel)

The OT web app is hosted on Vercel, with a preview for every pull request ([ADR 0004](docs/adr/0004-flutter-web-for-the-ot-web-app.md)). Vercel can't build Flutter, so a GitHub Action builds the web output and deploys it prebuilt; Vercel's own Git builds are switched off (Ignored Build Step: "Don't build anything").

- **Run it locally:** `fvm flutter run -d web-server --web-port 8080 -t lib/ot_web/main.dart --dart-define-from-file=config/supabase.json`, then open `http://localhost:8080` in any browser. (`-d chrome` works too, but only where Chrome is installed.) Its code is in `lib/ot_web/` and shares the tablet's theme and widgets.
- **Deploys:** [`.github/workflows/ot-web.yml`](.github/workflows/ot-web.yml) posts each pull request's preview link as its "View deployment" button and in the run summary, and deploys `main` to production.
- **Demo sign-in:** the app runs on the hosted Supabase project, built with `config/supabase.json` (public URL and publishable key, so no Vercel or GitHub secret is needed for it). After `supabase/seed.sql`, sign in as `dana.whitfield@example.com` with `demo-password-2026`. The seed prints the setup PINs that pair a tablet: P-001 482913, P-002 507316, P-003 639240.
- **Secrets:** `VERCEL_TOKEN`, `VERCEL_ORG_ID` (the Project HANDS team ID) and `VERCEL_PROJECT_ID` are meant to be secrets on the GitHub `production` and `preview` environments, with `production` restricted to `main`. That setup is a pending task for the repo owner: for now they are repository secrets and `production` has no branch rule. The token belongs to the project lead's Vercel account; ask them if it needs rotating.
- **Preview links are public.** Vercel Authentication is off, because on the Hobby plan only the lead could open protected previews, so teammates and OTs couldn't review them. Anyone with a link reaches the sign-in page; the data stays behind Supabase sign-in and Row Level Security, and it's synthetic.

## Contributing

- One branch per issue, named `issue-<N>-<short-slug>`, branched from `main`. Never commit to `main` directly.
- Every change lands through a pull request into `main`. GitHub only lets it merge once CI passes, and only as a merge commit.
- A human reviews every pull request and merges it by hand. Auto-merge is off.
- **Broken `main`:** whoever broke it reverts first and fixes second, so nobody else is blocked.

## Public repository: synthetic data only

This repository is public. Only commit synthetic data. Never commit real Patient data, Session exports, or screenshots that show real IDs.
