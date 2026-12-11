# HW4 Agent Worklog

Tool: Claude Code (desktop app, model Claude Opus 5.5). Course materials given
to the agent locally in `.context/` (gitignored, not committed). The agent
summarised the six lecture transcripts with a read-only sub-agent.

| Date | Tool/task | Student review | Evidence |
| --- | --- | --- | --- |
| 2026-12-11 | Claude Code. Input: read `CLAUDE.md`, `TASKS_AND_GRADES.md`, `README.md`, `SUBMISSION.md`, `.context/` and the starter; summarise what exists and what is missing per graded category. Agent found origin still pointing at the teacher's repo and Xcode 26.6 locally vs 26.3 required. | I created my own repo and changed the remote myself. Read the summary. Accepted. | `git remote -v`, `xcodebuild -version` (Xcode 26.6, 17F113). Test command not run yet. |
| 2026-12-11 | Claude Code. Input: fill `PLAN.md` (architecture choice and why, acceptance criteria with exact identifiers, file-by-file types, tests, steps, risks). Output: UIKit + MVVM + coordinator, tab bar navigation, `UserDefaults` + `Codable` favorites, no SnapKit (no network during grading). | Approved in chat after reading the agent's summary of the plan. | `PLAN.md` diff. Test command not run yet. |

## Final review

- Agent/tool disclosure:
- Accepted and rejected/revised recommendations:
- Exact local test command and result:
- CI URL/status:
- Known limitation or remaining risk:
