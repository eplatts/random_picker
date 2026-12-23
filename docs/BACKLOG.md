# Product Backlog

Work is delivered in small PBIs, each a focused commit with its tests. A PBI is **Done** when: code compiles with zero analyzer warnings, tests pass, acceptance criteria are met, and docs are updated if behavior changed.

Status: ⬜ not started · 🔨 in progress · ✅ done

## Version 1 — MVP

### ✅ PBI-1: Project scaffold & app shell
**What:** Flutter project with strict lints, the folder structure from ARCHITECTURE.md, Material 3 light/dark theme from DESIGN.md, go_router with a placeholder Home screen, and Riverpod bootstrapped. (Drift is added in PBI-2, where it is first used — no unused dependencies.)
**Why:** Every later PBI builds on this foundation; getting structure and quality gates right first is cheaper than retrofitting.
**Acceptance criteria:**
- App builds and runs on Android showing a themed empty Home screen
- `flutter analyze` passes with zero issues under strict lints
- Light and dark themes follow the system setting

### ✅ PBI-2: Domain model & data layer
**What:** `Picker` and `PickerOption` entities, repository interface, Drift schema (v1) and repository implementation, unit tests against an in-memory database.
**Why:** A tested persistence layer lets every UI PBI work against real storage from day one.
**Acceptance criteria:**
- CRUD for pickers and options via the repository
- Deleting a picker cascades to its options
- Unit tests cover create/read/update/delete and cascade behavior

### ✅ PBI-3: Home screen — view saved pickers
**What:** Home screen listing all pickers (name + option count), reactive to database changes, with a friendly empty state.
**Why:** First real user-facing feature; establishes the ViewModel pattern the remaining screens copy.
**Acceptance criteria:**
- Pickers appear in the list and update live when data changes
- Empty state guides the user toward creating a picker
- ViewModel covered by unit tests, screen by a widget test

### ✅ PBI-4: Create, rename & delete pickers
**What:** FAB → bottom-sheet name input with validation (non-empty, trimmed, max length); rename and delete via list item actions; delete requires confirmation.
**Why:** Completes picker lifecycle management from the Home screen.
**Acceptance criteria:**
- Invalid names blocked with inline error text
- Delete asks for confirmation and removes the picker and its options
- Validation logic unit-tested

### ✅ PBI-5: Picker detail — manage options
**What:** Detail screen (`/picker/:id`) listing options, with add / edit / delete via bottom sheets and the same validation approach.
**Why:** A picker is useless until it has options.
**Acceptance criteria:**
- Options can be added, edited, and deleted; changes persist
- Empty state prompts adding options
- ViewModel unit-tested

### ✅ PBI-6: Random selection
**What:** Bottom-anchored Pick button on the detail screen; random selection displayed prominently; pick again without friction. Button disabled with guidance when fewer than 2 options exist.
**Why:** The core purpose of the app.
**Acceptance criteria:**
- Pick selects uniformly at random among options
- Result is clearly displayed and announced to screen readers
- Selection logic unit-tested (uniformity via seeded Random)

### ✅ PBI-7: V1 polish & release readiness
**What:** Accessibility audit against DESIGN.md checklist, error-handling review, app icon and name, README screenshots, final docs pass.
**Why:** The difference between a demo and a portfolio piece.
**Acceptance criteria:**
- All DESIGN.md accessibility items verified
- No unhandled repository errors reach the UI
- README shows current screenshots

## Version 2

### ✅ PBI-8: Dark-mode toggle
**What:** Choice of System / Light / Dark for the app theme, persisted across launches.
**Why:** Lets users override the system setting.
**Acceptance criteria:**
- Choice applies immediately and survives restart
- Defaults to System; both themes still pass the contrast guidelines
- ViewModel unit-tested, control covered by a widget test

### ✅ PBI-9: Duplicate picker
**What:** "Duplicate" action on Home copies a picker and its options atomically (one transaction). The copy is named "X copy", then "X copy 2", "X copy 3"... (first free name, case-insensitive; duplicating a copy doesn't stack "copy copy"; the original's name is shortened so the suffix always fits the 50-character limit). Picker names are deliberately *not* forced unique — the suffix is applied only when duplicating.
**Per-option counts** ("Pizza ×3") were considered and folded into the V3 *Weighted choices* epic.

### ✅ PBI-10: Search
**What:** Search icon in the app bar on Home (filters pickers by name) and on the detail screen (filters options by label). Case-insensitive substring match; live as you type; a "No matches" state distinct from the empty state; back or the close button leaves search. Search only filters the *list*: Pick always draws from every option, and the query resets when a screen is left.

### ✅ PBI-11: Favorites *(high risk)*
**What:** Star toggle on each Home row pins a picker to the top; favorites come first, then creation order within each group (search keeps that order). Schema v2: new `isFavorite` column (default false) added by an `onUpgrade` migration; a duplicate of a favorite starts as a non-favorite. The migration is tested by opening a real v1-layout database with data and checking it survives.
**Schema history:** v1 pickers + options · v2 `pickers.is_favorite` · v3 `categories` + `pickers.category_id`. Each schema-changing PBI bumps the version on its own.

### ✅ PBI-12: Categories *(high risk)*
**What:** Group pickers into categories. Each picker has at most one category (multiple groups per picker is a possible later PBI: it would add a join table, with a migration copying each picker's current category into it). Home shows filter chips ("All" plus one per category) that combine with search and keep favorites first; a picker's category appears in its row subtitle. A picker's menu has "Category…" (choose, clear, or create a new one). A Categories screen (app bar → "Manage categories") adds, renames and deletes categories. Deleting a category **keeps its pickers (they become uncategorized)**, after a confirmation that states how many pickers are affected, and a snackbar offers **Undo** that restores the category and refiles its pickers (skipping any since deleted or moved elsewhere). Duplicating a picker keeps its category. Schema v3: new `categories` table and nullable `pickers.category_id` (`ON DELETE SET NULL`), added by `onUpgrade`; migration tested from both v1 and v2 layouts.

### ⬜ PBI-13: Selection history *(high risk)*
**What:** Per-picker log of past results, with a cap or clear option. New table + migration.

### ⬜ PBI-14: Selection animation
**What:** Options cycle and decelerate into the result; respects reduced motion.

## Version 3 — epics

- **Weighted choices** — per-option weights or counts ("Pizza ×3") biasing selection; needs a schema migration
- **No-repeat mode** — exclude recent results until the pool resets
- **Statistics** — per-picker distribution of past selections
- **Import/export** — JSON share/backup of pickers
- **Cloud backup & accounts (optional)** — sync via a backend; repository pattern keeps this additive

## Future enhancement ideas (unscheduled)

- Home-screen widget: pick without opening the app
- "Pick from multiple lists at once" (e.g. exercise + rep count) — a natural extension of the data model
- Shake-to-pick gesture
- Group/spinner-wheel visual mode as an alternative selection UI
- Shareable picker links (depends on cloud backend)
- Tablet / large-screen layout (master-detail)
