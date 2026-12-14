# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repository is

A graded individual homework (KSE "Apple Development", HW4): `Catinder`, a two-screen iOS app
(discovery and favorites) built on a supplied offline cat service. It started from the teacher's
starter (commit `23a7aca`); everything after that is the student's work.

`TASKS_AND_GRADES.md` is the grading contract (12 base points + 4 optional bonus points) and wins
over everything else, including this file. Grading is done by **staff-owned XCUITests** that the
grader copies into `CatinderUITests/` as `HW4GradingTests.swift` (class `HW4GradingTests`);
each category is all-or-nothing, so exact accessibility identifiers, values and hittability matter.
Never create a file or class with that reserved name.

## Commands

```bash
# the exact verification command (README; CI runs the same intent on Xcode 26.3)
xcodebuild -project Catinder.xcodeproj -scheme Catinder -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath /tmp/catinder-derived -parallel-testing-enabled NO test

# one test class or method
xcodebuild ... test -only-testing:CatinderTests/DiscoveryViewModelTests
xcodebuild ... test -only-testing:CatinderUITests/FavoritesUITests/testFavoritesSurviveRelaunchAndRemovedStayRemoved
```

The README asks for Xcode 26.3; local runs so far used 26.6. If the simulator refuses to launch
the app ("Busy", "failed preflight checks"), boot it cleanly, uninstall the app and re-run. Never
edit the README or CI to make a run pass.

## Launch environment (how the grader drives the app)

- `CATINDER_SCENARIO` = `success` | `loading` | `fail-first` → a **new** `FixtureCatService`,
  `failFirst: true` only for `fail-first`. No scenario also works offline.
- `CATINDER_RESET=1` → clear saved favorites and the breed filter before the first screen.
  Nothing else ever clears them.

## Project layout

Filesystem-synchronized groups: a `.swift` file in `Catinder/`, `CatinderTests/` or
`CatinderUITests/` is compiled into that target automatically. No third-party packages (SnapKit
would need network to resolve, and grading runs without network). The app target uses
`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`.

## Architecture (UIKit + MVVM + coordinator)

- `Catinder/Fixtures.swift` — supplied `Cat`, `CatService`, `FixtureCatService`. Do not change.
- `App/` — `LaunchConfiguration` (reads the environment), `AppCoordinator` (creates the one
  service, `FavoritesStore` and `BreedFilterStore`, applies the reset, builds a
  `UITabBarController` with Discover selected), `ScreenFactory` (builds each view model + view
  controller with dependencies injected). `SceneDelegate` only starts the coordinator.
- `Discovery/` — `DiscoveryViewModel` owns the logic: state `loading` / `loaded(Cat)` / `failed`,
  one request at a time (a kept `Task`), next and retry ask the same service with the active breed
  filter, favorite saves the shown cat once. Selecting another breed while a request is pending
  cancels it (the fixture stops before counting a cat or the fail-first failure) and requests the
  selected breed once it has stopped. It tells the view about changes through an `onChange`
  closure. `DiscoveryViewController` only renders, inside a scroll view; next and favorite are
  **hidden** while loading (XCUITest reports a visible disabled button as hittable).
  `BreedFilter` + `BreedFilterStore` + `BreedFilterBar` are the bonus filter.
- `Favorites/` — `FavoritesStore` (ordered `[Cat]` as JSON in `UserDefaults`, idempotent add,
  read cat by cat so a damaged entry is skipped),
  `FavoritesViewModel`, `FavoritesViewController` (table, reloads on every `viewWillAppear`),
  `FavoriteCell` (name label carries `favorite.<id>` with value = id; button `favorite.remove.<id>`).

Graded identifiers: `cat.loading`, `cat.image`, `cat.name` (value = cat id), `cat.error`,
`cat.retry`, `cat.next`, `cat.favorite`, `nav.discovery`, `nav.favorites`, `favorites.empty`,
`favorite.<id>` (value = id), `favorite.remove.<id>`; bonus `breed.all`, `breed.tabby`,
`breed.siamese`, `breed.selection` (value `all` | `tabby` | `siamese`).

## Hard constraints

- Keep `Fixtures.swift`, the project, the `Catinder` scheme, the `CatinderUITests` target and the
  starter tests unchanged.
- Favorites and the filter must survive termination and relaunch; only `CATINDER_RESET=1` clears them.
- My UI test helpers live in the base class `CatinderUITestCase` (not in an `XCTestCase`
  extension), so a same-named helper in the staff test class cannot break the build.

## Current state

Base and breed-filter bonus complete. 49 tests pass (37 unit, 12 UI, including 2 starter tests).
Reviewed by three independent reviewer agents (one also ran its own 19-test grader-style suite),
then by five more (one simulated the staff grader with its own `HW4GradingTests`); their findings
are fixed or recorded in `AGENT_WORKLOG.md`.

## Tests

- Unit (`CatinderTests`): launch configuration, the launch reset (`LaunchConfiguration.applyReset`, no UIKit), both stores (own `UserDefaults` suites, including damaged saved data), the
  discovery view model with a fake service that answers immediately (no sleeps), the favorites
  view model.
- UI (`CatinderUITests`): launch with scenario/reset environment variables and wait with
  `waitForExistence` or predicate expectations, never sleeps; navigation, discovery
  (success, next, loading, fail-first), favorites, persistence across relaunch, breed filter.

## Non-code deliverables

- `PLAN.md` — architecture choice and why, acceptance criteria, steps, risks, known limitations.
- `AGENT_WORKLOG.md` — required disclosure: one row per agent task with the real command result.
- `artifacts/` — a saved test run.
- `SUBMISSION.md` — public repo URL plus the full 40-character commit SHA.

Never commit `.context/` (local course materials), DerivedData, `.xcresult` or secrets.

## Swift and UIKit terms used above

- **MVVM** — the view model holds screen state and logic; the view controller only displays it
  and forwards taps. The view model never references the view.
- **coordinator** — the object that creates screens and their dependencies at launch.
- **`Task`** — a unit of async work (like a goroutine you can await); `[weak self]` in it avoids
  keeping a closed screen alive.
- **`Codable`** — encode/decode to JSON from a type's properties.
- **accessibility identifier / value** — what XCUITest uses to find an element and read its value.
