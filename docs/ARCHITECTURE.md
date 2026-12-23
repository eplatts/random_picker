# Architecture

## Goals

- **Scalable**: V2/V3 features (history, weighting, statistics, cloud backup) slot in without restructuring.
- **Testable**: business logic lives outside widgets and can be unit-tested without a device.
- **Separation of concerns**: UI, state, and data never bleed into each other.
- **SOLID**: dependencies point inward, behavior is swappable behind interfaces.

## Pattern: MVVM with Riverpod

Flutter's equivalent of MVVM, using [Riverpod](https://riverpod.dev) for both dependency injection and reactive state:

```
┌────────────────────────────────────────────────────────┐
│  View (widgets)                                        │
│  Dumb. Renders state, forwards user intent.            │
└───────────────▲────────────────────┬───────────────────┘
                │ watches state      │ calls methods
┌───────────────┴────────────────────▼───────────────────┐
│  ViewModel (Riverpod Notifier / AsyncNotifier)         │
│  Holds screen state, validation, orchestration.        │
└───────────────▲────────────────────┬───────────────────┘
                │ streams/futures    │ calls
┌───────────────┴────────────────────▼───────────────────┐
│  Repository (abstract interface in domain layer)       │
│  The only way in or out of persistence.                │
└───────────────▲────────────────────┬───────────────────┘
                │ implements         │ queries
┌───────────────┴────────────────────▼───────────────────┐
│  Data source (Drift database — type-safe SQLite)       │
└────────────────────────────────────────────────────────┘
```

| MVVM concept | This project |
|---|---|
| View | Flutter widgets (`presentation/`) |
| ViewModel | Riverpod `Notifier`/`AsyncNotifier` classes |
| Model | Immutable domain entities (`domain/`) |
| DI container | Riverpod providers (constructor injection, overridable in tests) |

## Layer rules

1. **presentation** may import **domain**, never **data**.
2. **domain** imports nothing from the other layers — pure Dart entities and repository *interfaces*.
3. **data** implements domain interfaces; it is the only layer that knows Drift exists.
4. Widgets never touch the database or run business logic; ViewModels never build UI.

Swapping SQLite for a cloud sync backend in V3 means writing a new repository implementation — nothing above the repository changes. That is the payoff for the indirection.

## Folder structure

Feature-first, layered inside each feature:

```
random_picker/
├── lib/
│   ├── main.dart                 # entry point: bootstraps DI + runApp
│   ├── app/                      # app-level wiring
│   │   ├── app.dart              # root MaterialApp.router widget
│   │   ├── router.dart           # go_router configuration
│   │   └── theme/                # Material 3 theme (light + dark)
│   ├── core/                     # shared, feature-agnostic code
│   │   ├── database/             # Drift database definition & connection
│   │   └── utils/                # extensions, helpers
│   └── features/
│       └── pickers/
│           ├── domain/           # entities + repository interfaces (pure Dart)
│           ├── data/             # Drift tables, DAOs, repository implementations
│           └── presentation/     # screens, widgets, view models
├── test/                         # mirrors lib/ structure
├── docs/
└── README.md
```

New features (e.g. `features/history/`, `features/settings/`) follow the same three-layer shape.

## Key dependencies and why

| Package | Role | Why this one |
|---|---|---|
| `flutter_riverpod` | State + DI | Compile-safe, testable via provider overrides, no service-locator magic |
| `drift` | Persistence | Type-safe SQL over SQLite; real migrations; supports the V3 query workload (stats, history, weights) |
| `go_router` | Navigation | Declarative, deep-link ready, the Flutter-team-endorsed router |
| `shared_preferences` | User settings | Simple key-value store for small preferences (theme mode) without touching the Drift schema |
| `flutter_lints` (strict) | Code quality | Enforced analyzer rules keep the codebase honest |

## Testing strategy

- **Unit tests**: ViewModels and repositories, using Drift's in-memory SQLite (`NativeDatabase.memory()`) — real SQL behavior, no mocking the database.
- **Widget tests**: each screen's key flows, with repository providers overridden by fakes.
- **Convention**: every PBI that adds logic ships with its tests in the same commit.

## Error handling & validation

- Repository calls that can fail return typed results surfaced to the ViewModel; ViewModels translate failures into user-facing state (snackbars, inline errors) — never raw exceptions in the UI.
- Writes triggered from the UI go through `runGuarded` (`core/utils/guarded_action.dart`), which turns a failure into a snackbar; the shared input sheet instead keeps itself open and shows the error inline so the user's text isn't lost.
- Input validation lives in ViewModels (single source of truth), surfaced through form field error text.
- Database migrations are versioned in Drift from schema v1 onward, so shipped data survives upgrades. Each schema-changing PBI bumps `schemaVersion` on its own and ships a migration test that opens a database in the previous layout (see `test/core/database`). Current: v3.
