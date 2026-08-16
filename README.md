# Random Picker

A cross-platform mobile app for creating customizable random pickers — restaurants, workout routines, chores, movies, classroom activities, or anything else you'd rather not decide yourself.

Built with **Flutter** and **Material 3**.

> **Status:** In development. See the [product backlog](docs/BACKLOG.md) for progress.

## What it does

- Create named pickers, each with a list of options
- Add, edit, and delete options
- Everything is saved locally on-device — no account, no network required

Planned: random selection, categories, favorites, search, selection history, weighted choices, no-repeat mode, statistics, import/export, and optional cloud backup. See the [backlog](docs/BACKLOG.md).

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

This project is built in collaboration with [Claude Code](https://claude.com/claude-code): each PBI is implemented against its written acceptance criteria, then gated on a clean `flutter analyze` and a passing test suite before being committed.
