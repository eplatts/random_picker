# Random Picker

A cross-platform mobile app for creating customizable random pickers — restaurants, workout routines, chores, movies, classroom activities, or anything else you'd rather not decide yourself.

Built with **Flutter** and **Material 3**.

> **Status:** Version 1 complete. See the [product backlog](docs/BACKLOG.md) for what is planned next.

<p>
  <img src="docs/screenshots/home.png" alt="Home screen listing two pickers with their option counts" width="260">
  <img src="docs/screenshots/picker-detail.png" alt="Picker detail screen showing the randomly picked result 'Tacos' above the option list" width="260">
</p>

## What it does

- Create named pickers, each with a list of options
- Add, edit, and delete options
- Pick one option at random, and pick again with a single tap
- Star favorite pickers to keep them at the top, group pickers into categories, duplicate a picker, search pickers and options, and choose System, Light, or Dark theme
- Everything is saved locally on-device — no account, no network required

Planned: selection history, weighted choices, no-repeat mode, statistics, import/export, and optional cloud backup. See the [backlog](docs/BACKLOG.md).

## Documentation

| Document | Purpose |
|---|---|
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | Layers, patterns, folder structure, testing strategy |
| [DESIGN.md](docs/DESIGN.md) | Color palette, typography, navigation, accessibility |
| [BACKLOG.md](docs/BACKLOG.md) | Product backlog: PBIs for V1, epics for V2/V3, future ideas |

## Tech stack

| Concern | Choice |
|---|---|
| Framework | Flutter (Dart) |
| Design system | Material 3 |
| State management & DI | Riverpod |
| Local persistence | Drift (type-safe SQLite) |
| Navigation | go_router |
| Testing | flutter_test + drift in-memory database |

## Getting started

```sh
flutter pub get
flutter run
```

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install) and an Android emulator or device. iOS builds require macOS or a CI service.

## Development process

Work is broken into small Product Backlog Items (PBIs), each delivered as a focused, tested commit — see [docs/BACKLOG.md](docs/BACKLOG.md). Architecture and design decisions are documented upfront in [ARCHITECTURE.md](docs/ARCHITECTURE.md) and [DESIGN.md](docs/DESIGN.md) rather than worked out ad hoc.

This project is built in collaboration with [Claude Code](https://claude.com/claude-code): each PBI is implemented against its written acceptance criteria, then gated on a clean `flutter analyze`, a passing test suite, and an automated code review before being committed. The gate runs as a Claude Code `Stop` hook (see `.claude/hooks/`).
