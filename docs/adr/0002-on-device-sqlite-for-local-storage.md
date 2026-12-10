---
status: superseded by ADR-0003
date: 2026-11-16
---

# On-device SQLite (drift) for local storage

Until the cloud backend exists, Sessions and everything recorded in them are stored in a **SQLite database inside the app** on the device, accessed through the `drift` package. The team has no physical tablet yet and develops on emulators, and an on-device database behaves the same on the Android emulator, the iOS Simulator and a real tablet, with nothing for teammates to install on Windows or macOS.

## Considered Options

- **Postgres in Docker, or Postgres installed by the setup script** — rejected. The database would run on the developer's machine, not on the device, so the app would have to reach it over the network (`10.0.2.2` from the Android emulator). Flutter apps shouldn't connect to Postgres directly, so this means building an API server: the cloud backend, before it's needed. Postgres belongs on the server when the OT portal is built.
- **`sqflite` with hand-written SQL** — rejected: it doesn't run in desktop tests without extra setup, and it has no typed queries or migrations. Drift's cost is a `build_runner` code-generation step.

## Consequences

- **Tests are stateless:** each test opens a fresh in-memory database.
- **Nothing builds up on developer machines:** on an emulator the file lives inside the virtual device and is cleared by wiping its data. Desktop runs write to the user's app-data folder.
- **When the cloud arrives, the device keeps its SQLite database** for offline use in clinics and syncs to the server. It isn't replaced.
