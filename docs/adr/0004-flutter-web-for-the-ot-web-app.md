---
status: accepted
date: 2026-12-08
---

# Flutter Web for the OT web app

The OT web app is a second Flutter app in this repo, built for the web, not a separate React or Next.js app. It reuses the tablet's Dart code: the code that computes Accuracy and Reaction Time, so an OT and a Patient never see different numbers for the same run; the All runs and Run summary screens; and `theme.dart` and `lib/widgets/`, so it matches the tablet's Carle style without being rebuilt. The team also keeps one language, one toolchain (FVM) and one CI.

## Considered Options

- **React / Next.js** — rejected despite a more natural web feel and better ready-made table and form components: the metrics, screens and theme would have to be written a second time in TypeScript, and two implementations of the metric definitions in CONTEXT.md could disagree.

## Consequences

- Screens shared by both apps take their data from whoever opens them, without reading the tablet's database directly, and hide Patient-only actions such as "Go again" on the web.
- Flutter Web draws to a canvas, so text selection, browser find (Ctrl+F) and the first load are weaker than on a normal website. That's accepted for an internal tool OTs use at a desk.
- The app is static files, built in GitHub Actions and deployed to Vercel with a preview URL for each pull request.
