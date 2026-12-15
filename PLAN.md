# HW4 Plan — Catinder

## Scope

Base assignment first (12 points): discovery and favorites screens, launch
scenarios, persistence, my own tests, plan and worklog. The breed-filter bonus
(+4) only after the base passes the README command; it gets its own section.

Not changing: `Catinder/Fixtures.swift` (`Cat`, `CatService`,
`FixtureCatService`, values, delays), the project, the `Catinder` scheme, the
`CatinderUITests` target, the starter tests, README command, CI. No file or
class named `HW4GradingTests`.

## Approach

UIKit + MVVM + a small coordinator.

- Why UIKit: I used it in HW3, and the lectures say to keep navigation in UIKit.
- Why MVVM: the discovery screen has real state (loading / cat / error, one
  request at a time, retry on the same service). That logic belongs in a view
  model I can unit test with a fake service, not in a view controller. One view
  model per screen; the view model never holds the view.
- Why a coordinator: one place that reads the launch environment, builds the
  service and the favorites store, builds both screens through a screen
  factory and injects the dependencies. Screens do not create their own
  services.
- Binding: the view model calls an `onChange` closure; the view controller
  re-renders from the view model's state. Closures capture `[weak self]`.
- Navigation: a `UITabBarController` with two tabs, Discovery (selected at
  launch) and Favorites. Tab buttons are `nav.discovery` and `nav.favorites`.
  Switching tabs keeps both screens alive, so going back to discovery never
  starts a new request, and both tabs stay usable while a request is pending.
- Layout: `UIStackView` + layout anchors. No SnapKit: adding a package changes
  the project and needs network to resolve, and grading runs without network.
- Persistence: `FavoritesStore` saves the ordered `[Cat]` list as JSON
  (`Codable`) in `UserDefaults`. `CATINDER_RESET=1` clears it once at launch,
  before the first screen. Nothing else clears it.

## Types (file by file)

- `Catinder/App/LaunchConfiguration.swift`: reads `CATINDER_SCENARIO` and
  `CATINDER_RESET` from the environment. `success`, `loading`, no value ->
  `FixtureCatService(failFirst: false)`; `fail-first` ->
  `FixtureCatService(failFirst: true)`. A new service per launch.
- `Catinder/App/AppCoordinator.swift`: owns the service and the store, applies
  the reset, builds the tab bar with the two screens, sets the window root.
- `Catinder/App/ScreenFactory.swift`: creates each view model + view controller
  with injected dependencies.
- `Catinder/SceneDelegate.swift`: replaces the placeholder with
  `AppCoordinator(window:configuration:).start()`.
- `Catinder/Favorites/FavoritesStore.swift`: `favorites: [Cat]`, `add(_:)`
  (no-op if the id is already saved), `remove(id:)`, `removeAll()`. Takes a
  `UserDefaults` instance so tests use their own suite.
- `Catinder/Discovery/DiscoveryViewModel.swift`: state `loading`,
  `loaded(Cat)`, `failed`; `loadNextCat()` (used for the first cat, next and
  retry) starts a request only if none is in flight and always asks the same
  service; `favoriteDisplayedCat()`. Each request runs in a `Task` that the
  view model keeps, so tests can await it.
- `Catinder/Discovery/DiscoveryViewController.swift`: renders the state.
- `Catinder/Favorites/FavoritesViewModel.swift`,
  `Catinder/Favorites/FavoritesViewController.swift`: list from the store,
  remove, reload on every `viewWillAppear` (tab switch) and after remove.

## Acceptance criteria (identifiers exactly as graded)

1. Loading and recovery
   - Launch shows discovery and requests the first cat immediately.
   - Pending: `cat.loading` visible; `cat.image`, `cat.name` hidden; `cat.next`,
     `cat.favorite` not hittable.
   - Success: `cat.image` (image view with the SF Symbol `imageName`) and
     `cat.name` visible; `cat.name` accessibility value = cat id (`milo` first).
   - Failure: `cat.error` and `cat.retry` visible; retry asks the same service
     and shows `milo` in `fail-first`.
2. Next: `cat.next` shows `luna`, `leo`, then `milo`.
3. Favorites
   - `cat.favorite` saves the displayed cat; saving it again changes nothing.
   - `nav.favorites` / `nav.discovery` switch screens and stay hittable while
     loading; returning to discovery does not start a request.
   - Empty list shows `favorites.empty`.
   - Each saved cat: element `favorite.<id>` with accessibility value `<id>`,
     button `favorite.remove.<id>`; vertical, earliest on top; remove deletes;
     remove then save again appends at the bottom.
4. Persistence: favorites survive termination and relaunch without reset;
   removed cats stay removed; `CATINDER_RESET=1` starts empty.
5. Accessibility: all identifiers present and hittable when their action is
   available; discovery tab selected at launch; Dynamic Type fonts.
6. Evidence: this file and `AGENT_WORKLOG.md` complete (well over 100
   non-whitespace characters each).

## Tests I will add (new files only)

Unit (`CatinderTests`, fake `CatService` that returns or throws prepared
results immediately; no sleeps):
- `LaunchConfiguration`: each scenario -> correct `failFirst`; reset flag.
- `FavoritesStore`: add, idempotent add, insertion order, remove, remove then
  re-add appends, survives a new store on the same `UserDefaults` suite,
  `removeAll`; added after the second review: a damaged saved entry is
  skipped without losing the others, a repeated id loads once, unreadable
  data starts empty and saving works again.
- Launch reset (added after the second review): `LaunchConfiguration.applyReset`
  clears favorites and the breed filter only with the reset flag; without it
  both are kept. `AppCoordinator` calls it before any screen exists. Tested
  without UIKit: a first version built an `AppCoordinator` with a scene-less
  `UIWindow`, which crashed on the iOS 26.2 simulator in CI.
- `DiscoveryViewModel`: starts in loading; success -> loaded cat; failure ->
  failed; retry uses the same service and succeeds; a second `next()` while
  one is pending does not call the service again; favorite saves once.

UI (`CatinderUITests`, launch environment, `waitForExistence`, no sleeps):
- success: first cat `milo` with image; next -> `luna`, `leo`, `milo`.
- loading: `cat.loading` shown, `cat.next`/`cat.favorite` not hittable,
  `nav.favorites` hittable.
- fail-first: `cat.error`, retry -> `milo`.
- favorites: empty state, add, idempotent add, order, remove, re-add appends,
  back to discovery keeps the same cat.
- persistence: add, terminate, relaunch without reset -> still there; remove,
  relaunch -> still removed; relaunch with reset -> empty.

## Steps

Each step: code, the README command, a worklog entry with the real result, a
commit, then stop for review.

1. Launch configuration, favorites store, coordinator + tab bar with empty
   screens and the nav identifiers.
2. Discovery: view model + screen (loading, success, failure, retry, next).
3. Favorites: add from discovery, favorites list, remove, persistence, reset.
4. Tests listed above (unit tests may land with steps 1-3 where practical).
5. Bonus, if the base is green.

## Bonus plan: breed filter

Started after the base was committed with 28/28 local tests passing.

- `BreedFilter` enum: `all`, `tabby`, `siamese`; `breedID` is `nil`,
  `"tabby"`, `"siamese"`.
- `BreedFilterStore`: saves the active filter in `UserDefaults`; missing value
  means `all`. `CATINDER_RESET=1` resets it to `all` together with favorites.
- `DiscoveryViewModel`: starts with the saved filter, passes `breedID` to every
  request (first, next, retry). `selectBreed(_:)` saves the filter and requests
  a cat for it from the same service. If a request is already running, the new
  selection shows at once, and when the running request finishes its result is
  dropped and one request for the new filter starts. Still one request at a time.
- Discovery screen: three buttons `breed.all`, `breed.tabby`, `breed.siamese`
  (the selected one is filled), and a label `breed.selection` whose accessibility
  value is `all`, `tabby` or `siamese`. Buttons stay usable while loading.
  Not a `UISegmentedControl`: its segments cannot get their own identifiers in a
  supported way.
- Favorites are not touched by any of this.
- Tests: store (default, save, reset), view model (filter used by first, next,
  retry and selection, saved filter used at start, selection while loading),
  UI (selection value, Tabby milo/leo/milo, Siamese luna, filter survives
  relaunch and reset restores all, favorites unchanged across switches).

## Verification

```sh
xcodebuild -project Catinder.xcodeproj -scheme Catinder -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath /tmp/catinder-derived -parallel-testing-enabled NO test
```

Local machine has Xcode 26.6 with the iOS 26.5 simulator runtime; the README
asks for Xcode 26.3. I run the command unchanged on 26.6; CI runs it on 26.3
(iOS 26.2 simulator) and passed on 2b3d6e9 after the test methods were made
`async` (synchronous tests crashed there; see AGENT_WORKLOG). A local pass is
not CI evidence.

## Risks

- "Not hittable while loading": XCUITest may still call a disabled but visible
  button hittable. Plan: hide `cat.next` and `cat.favorite` while loading (and
  disable them); my loading UI test checks `isHittable` is false.
- `favorite.<id>` value: if the row element is a table cell that is not itself
  an accessibility element, XCUITest might not report its value. I check this
  early with a UI test and, if needed, put the id and value on a single element
  in the row while keeping the remove button separately reachable. Exactly one
  element per id.
- Persistence across `terminate()`/relaunch in UI tests: `UserDefaults` writes
  are flushed by the system; verify with the relaunch UI test, not by assuming.
- The `loading` scenario waits 30 s, and every other request 1 s: UI tests need
  generous `waitForExistence` timeouts and the suite will be slower.
- Xcode 26.6 locally vs 26.3 in the README/CI.
- Time: HW5 is due 13 Dec. Bonus only if the base is green.
- Picking a breed while a request is pending (bonus): first built as "wait for
  that request, drop its result, then ask for the new breed". A later review
  showed that this loses data, not just time: the fixture counts the dropped
  request, so the old filter skips a cat (switch to tabby during the first
  request, back to all later: luna instead of milo) and, in `fail-first`, the
  failure is used up without ever being shown. Fixed: the pending request is
  cancelled. `FixtureCatService` stops in its `Task.sleep` before it counts
  anything, and the request for the selected breed starts once the cancelled
  one has stopped, so there is still one request at a time. A cancelled
  request is never shown as an error. Covered by three unit tests that use the
  real fixture.
- Tapping the breed that is already selected (when nothing is loading) asks
  for that breed's next cat, because the contract says selecting a filter
  requests a cat.
- My UI test helpers live in a base class `CatinderUITestCase`, not in an
  extension on `XCTestCase`: the staff `HW4GradingTests` class is compiled into
  the same target, and a same-named helper on every test case could stop it
  from compiling. (The test reviewer reproduced that compile error.)
- Timing seen by the test reviewer: in `success` the first request (1 s) can
  finish before `launch()` returns, so the pending state is only reliably
  visible in the `loading` scenario, as the contract intends. Hiding next and
  favorite while loading is still required: a visible disabled button is
  reported as hittable.
- Largest accessibility text sizes on Favorites: the Remove button first kept
  its width and squeezed the name ("Mil/o"). It now moves under the name at
  accessibility sizes, like the discovery button rows.
