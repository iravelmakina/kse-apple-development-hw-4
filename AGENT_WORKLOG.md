# HW4 Agent Worklog

Tool: Claude Code (desktop app, model Claude Opus 5.5). Course materials given
to the agent locally in `.context/` (gitignored, not committed). The agent
summarised the six lecture transcripts with a read-only sub-agent.

| Date | Tool/task | Student review | Evidence |
| --- | --- | --- | --- |
| 2026-12-11 | Claude Code. Input: read `CLAUDE.md`, `TASKS_AND_GRADES.md`, `README.md`, `SUBMISSION.md`, `.context/` and the starter; summarise what exists and what is missing per graded category. Agent found origin still pointing at the teacher's repo and Xcode 26.6 locally vs 26.3 required. | I created my own repo and changed the remote myself. Read the summary. Accepted. | `git remote -v`, `xcodebuild -version` (Xcode 26.6, 17F113). Test command not run yet. |
| 2026-12-11 | Claude Code. Input: fill `PLAN.md` (architecture choice and why, acceptance criteria with exact identifiers, file-by-file types, tests, steps, risks). Output: UIKit + MVVM + coordinator, tab bar navigation, `UserDefaults` + `Codable` favorites, no SnapKit (no network during grading). | Approved in chat after reading the agent's summary of the plan. | `PLAN.md` diff. Test command not run yet. |
| 2026-12-11 | Claude Code. Input: plan step 1. Output: `LaunchConfiguration` (scenario + reset from the environment, new `FixtureCatService(failFirst:)` per launch), `FavoritesStore` (ordered `[Cat]` as JSON in `UserDefaults`, idempotent add, remove, removeAll), `AppCoordinator` + `ScreenFactory` (one service and one store, reset before the first screen, tab bar with Discover selected), empty Discovery/Favorites screens, `SceneDelegate` starts the coordinator. Tests: `LaunchConfigurationTests` (5), `FavoritesStoreTests` (6, own `UserDefaults` suite), `NavigationUITests` (tabs `nav.discovery`/`nav.favorites`, discovery selected at launch). | Pending my review. | `xcodebuild -project Catinder.xcodeproj -scheme Catinder -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath /tmp/catinder-derived -parallel-testing-enabled NO test` on Xcode 26.6 -> exit code 0, `** TEST SUCCEEDED **`, 14 tests, 0 failures (12 unit incl. 1 starter, 2 UI incl. 1 starter), no Swift warnings. |

## Final review

- Agent/tool disclosure:
- Accepted and rejected/revised recommendations:
- Exact local test command and result:
- CI URL/status:
- Known limitation or remaining risk:
