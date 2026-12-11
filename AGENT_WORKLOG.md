# HW4 Agent Worklog

Tool: Claude Code (desktop app, model Claude Opus 5.5). Course materials given
to the agent locally in `.context/` (gitignored, not committed). The agent
summarised the six lecture transcripts with a read-only sub-agent.

| Date | Tool/task | Student review | Evidence |
| --- | --- | --- | --- |
| 2026-12-11 | Claude Code. Input: read `CLAUDE.md`, `TASKS_AND_GRADES.md`, `README.md`, `SUBMISSION.md`, `.context/` and the starter; summarise what exists and what is missing per graded category. Agent found origin still pointing at the teacher's repo and Xcode 26.6 locally vs 26.3 required. | I created my own repo and changed the remote myself, then asked for the plan. | `git remote -v`, `xcodebuild -version` (Xcode 26.6, 17F113). Test command not run yet. |
| 2026-12-11 | Claude Code. Input: fill `PLAN.md` (architecture choice and why, acceptance criteria with exact identifiers, file-by-file types, tests, steps, risks). Output: UIKit + MVVM + coordinator, tab bar navigation, `UserDefaults` + `Codable` favorites, no SnapKit (no network during grading). | Approved in chat after reading the agent's summary of the plan. | `PLAN.md` diff. Test command not run yet. |
| 2026-12-11 | Claude Code. Input: plan step 1. Output: `LaunchConfiguration` (scenario + reset from the environment, new `FixtureCatService(failFirst:)` per launch), `FavoritesStore` (ordered `[Cat]` as JSON in `UserDefaults`, idempotent add, remove, removeAll), `AppCoordinator` + `ScreenFactory` (one service and one store, reset before the first screen, tab bar with Discover selected), empty Discovery/Favorites screens, `SceneDelegate` starts the coordinator. Tests: `LaunchConfigurationTests` (5), `FavoritesStoreTests` (6, own `UserDefaults` suite), `NavigationUITests` (tabs `nav.discovery`/`nav.favorites`, discovery selected at launch). | Pending my review. | `xcodebuild -project Catinder.xcodeproj -scheme Catinder -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath /tmp/catinder-derived -parallel-testing-enabled NO test` on Xcode 26.6 -> exit code 0, `** TEST SUCCEEDED **`, 14 tests, 0 failures (12 unit incl. 1 starter, 2 UI incl. 1 starter), no Swift warnings. |
| 2026-12-11 | Claude Code. Input: plan step 2, discovery. Output: `DiscoveryViewModel` (state loading/loaded/failed, one request at a time, next and retry ask the same service, `onChange` closure, favorite saves the shown cat once), `DiscoveryViewController` (spinner `cat.loading`; `cat.image`, `cat.name` with accessibility value = id; `cat.error` + `cat.retry`; `cat.next`, `cat.favorite`; first request in `viewDidLoad` only), factory injects the view model. Tests: `DiscoveryViewModelTests` (6, fake service with prepared results, no delays), `DiscoveryUITests` (4: milo with image, next luna/leo/milo, loading hides cat and actions while tabs still work, fail-first error then retry -> milo). Experiment: with next/favorite visible but disabled during loading, XCUITest reported `cat.next` as hittable, so they stay hidden while loading (experiment reverted). | Pending my review. | Same README command. Run 1 -> exit code 65, `** TEST FAILED **`: all 6 UI tests failed at launch with `Simulator device failed to launch org.kse.Catinder ... Busy ("Application failed preflight checks")`, unit tests did not run (no test assertion failed). After booting the iPhone 17 simulator cleanly and uninstalling the stale app, run 2 with unchanged code and command -> exit code 0, `** TEST SUCCEEDED **`, 24 tests (18 unit, 6 UI), 0 failures, no Swift warnings. Experiment run (`-only-testing:CatinderUITests/DiscoveryUITests/testLoadingHidesTheCatAndItsActions`) -> exit code 65, `XCTAssertFalse failed - disabled visible button reported hittable`. |

## Final review

- Agent/tool disclosure:
- Accepted and rejected/revised recommendations:
- Exact local test command and result:
- CI URL/status:
- Known limitation or remaining risk:
