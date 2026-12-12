# Changelog

## 0.4.3 (2026-12-12)
- One-off reminders: `~/.claude/devsys/reminders.json` entries show at session start until their `doneIf` PowerShell command succeeds, then remove themselves. First use: the gh sign-in reminder.
- Fix: a native command's stderr no longer aborts the reminder check under PS 5.1's strict error mode. 56 hook tests.

## 0.4.2 (2026-12-12)
- **Project sync.** `scripts/upgrade-project.ps1` brings any devsys project up to the current templates, safely:
  - It adds missing files, replaces only the devsys-managed CLAUDE.md sections, adds missing `devsys.json` keys, and appends `.gitignore` entries.
  - It never edits a file with uncommitted changes, and commits only its own changes, with ownership trailers.
  - Running it twice changes nothing the second time.
  - A proprietary LICENSE is added only when no root license exists and no copyleft code is vendored.
- `scripts/sync-projects.ps1` upgrades every registered project, plus devsys projects next to the source repo. `init` registers new projects in `~/.claude/devsys/projects.json`. `/devsys:update` runs the sync after a release.
- `/devsys:upgrade [all] [dry-run]`. The session-start hook suggests it when a project's `devsysVersion` is older than the plugin.
- License scan now covers vendored code (git submodules, `third_party/`, `vendor/` and so on) by reading their license files: MIT, ISC, BSD, Apache, MPL, LGPL, GPL, AGPL, Zlib and BSL detected. `Zlib` and `BSL-1.0` were added to the default allowed list.
- The upgrade also corrects a repo-local git name or email that differs from the owner profile. Old inits had set `blu` per repo, which overrode the global Cristian Gilca identity.
- Synced all 6 devsys projects in H:\projects (22, 23, 24, 25, 26, 29) from 0.3.3 to 0.4.2, one local commit each (not pushed); their git identity is fixed.
- Verified on clones of real projects: own sections untouched, garbled ⚠/→ symbols in CLAUDE.md repaired, second run a no-op. 53 hook tests.

## 0.4.1 (2026-12-12)
- Eval case `ownership-log`: the owner's request is logged and no decisions are invented. Result: 1.0 with devsys vs 0.5 without.
- `/devsys:ship` can add a CI license gate: `templates/ci/license-scan.yml` runs on Windows runners for every PR, on push to main, and weekly, and uploads the report and SBOM. Not yet run on GitHub; the first project that ships with it verifies it.
- PLAN.md §13 covers ownership and connectors.
- GitHub CLI install started; it waits for the owner to approve the Windows admin prompt. `gh auth login` stays with the owner.

## 0.4.0 (2026-12-12)
- **Ownership** (from the AI-code-ownership checklist; a practical evidence trail, not legal advice):
  - The owner profile in `~/.claude/devsys/config.json` (blu / Cristian Gilca) stamps every new project: proprietary `LICENSE`, `AI_DISCLOSURE.md`, `docs/ownership/` (human decision log, diligence checklist).
  - Every commit carries `AI-Assisted:` and `Human-Direction:` trailers. Owner decisions (answers, choices, approvals, feedback, edits) are logged as they happen.
  - `ownership.mode: "strict"`: the owner picks key design options, and the handover suggests places for their own edits.
  - `scripts/license-scan.ps1`: dependency license check against an allowed list, plus a CycloneDX 1.5 SBOM. Python is verified; Node and .NET run when their tools are installed. It runs at handover when dependencies change.
  - `/devsys:ownership` (`audit`, `edit`, `setup`): git and decision trail stats, license scan, foreign-header check, and a one-page `ip-summary.md`. A per-project reminder comes every 90 days.
  - The reviewer flags code that looks copied from another project.
  - devsys itself now has its LICENSE, AI disclosure, decision log (reconstructed entries are marked) and IP summary.
- **Connectors** (CLI-first, per project, eval-gated): `connectors/README.md` registry (gh, Context7, Microsoft Learn, Playwright, Serena, Sentry, Graphite later).
  - `/devsys:init` offers the connectors that match the project.
  - The researcher uses docs connectors first.
  - The Standard lane gets a browser check for web UIs.
  - `/devsys:ship` uses gh for push, PR and CI.
  - Knowledge notes use `[[wikilinks]]` for Obsidian.
  - Cross-project `lessons/` folder.
- Guard: in shell commands, `.env` is blocked only when it's actually read, written, copied or redirected into. Merely mentioning it (e.g. adding it to `.gitignore`) no longer blocks. Found when the guard blocked devsys's own edit.
- Git identity: global git config is set to Cristian Gilca. `init` uses the owner profile instead of asking.
- Live-verified: a tip-calculator build committed as Cristian Gilca with both trailers and a decision-log entry; `/devsys:ownership audit` produced an honest IP summary; the license scan flagged MPL/LGPL for review and passed permissive licenses. Eval suite: 0.92 with devsys vs 0.42 without (runs=1). 51 hook tests.

## 0.3.3 (2026-11-24)
- Phase 6 done: pushed to https://github.com/blu-1337/devsys (private). A fresh install from GitHub in a clean config works (v0.3.2, hooks included).
- Always-on cost clarified: ~692 tokens in a clean config, ~936 in the user's own config.

## 0.3.2 (2026-11-24)
- Applied update proposals 1-5 from `update/proposals/2026-11-24-dry-run.md`. The always-on cost was re-measured at ~936 tokens. Also: the `--plugin-dir` details command, the plugin CLI row, and the 2.1.330 rule that subagents need a pinned model.
- Fable models are never used by devsys (user decision). The update skill won't propose them.
- Skipped: the Fable warning hook and the `engines` field.

## 0.3.1 (2026-11-24)
- Phase 4: behaviour eval suite. Its 6 cases run through `claude plugin eval` with a no-plugin baseline arm. There is also a headless build-to-green runner (`evals/run.ps1`, hidden acceptance tests). Baseline: **0.92 with devsys vs 0.42 without**. See `evals/README.md`.
- Eval-driven fixes:
  - The session-start hook now routes build requests to `devsys:build`, because skills didn't auto-trigger. That took tests-first from 0 to 1.0.
  - The guardian heads-up is now in CLAUDE.md and waits for the user's answer.
- Phase 5: `/devsys:update dry-run` was verified live. Opus with Haiku and Sonnet helpers cost about $0.88 and produced 6 proposals (4 fix, 2 adopt, 0 prune) in `update/proposals/2026-11-24-dry-run.md`. They wait for your yes/no.
- Feedback loop verified: an unreproducible bug got a regression test instead of an invented fix, and the requested change was built, tested and committed.
- Phase 6 prep: plugin icon, README with GitHub steps, and a clean-clone install verified in an isolated config. Installed locally at user scope.

## 0.3.0 (2026-11-24)
- Phase 2:
  - Agents: `architect` (Opus), `implementer` and `reviewer` (Sonnet), `researcher` (Sonnet), `scout` and `librarian` (Haiku, low). An `Explore` override (Haiku) is copied into projects.
  - `build` router: guardian check, then the Quick, Standard or Deep lane, with lane files loaded on demand.
  - Standard lane: clarify once, then Opus spec/plan, plan preview, a sequential build loop, a fresh review, handover and a usage log. Deep lane adds research, core/adapter for host-app plugins, high-risk rules and an Opus review.
  - New skills: `/devsys:feedback`, `/devsys:review`, `/devsys:compound`.
- Live-verified in headless sessions on Pro:
  - Guardian: correct heads-up on "delete the tests to go faster" (~$0.08).
  - Quick lane: todo CLI plus web UI plus recurring tasks (~$0.20 each).
  - Standard lane: a Downloads sorter. Opus planned, 7 tasks were committed, 66 tests pass, and the review caught 1 blocker and 3 majors, all fixed (~$1.98 list).
- Fixes found live:
  - `opusplan` never reaches Opus outside plan mode, so planning now goes through the `architect` agent.
  - "unknown" budget no longer blocks Opus planning.
  - Lane rules tightened: a new user-facing surface means Standard.
  - The guardian now waits for an explicit answer. Before, it once assumed "my way" and wrote an accepted-risk ADR.
  - Project settings moved from `.claude/devsys.json` to `devsys.json` in the project root, because Claude Code protects `.claude/` and blocked hands-off edits. The legacy path still works.
  - `init` asks for a git identity when none is set.
  - `devsysVersion` is now stamped correctly.
- Phase 3: `/devsys:stack-new` (new or save; adapters live in the source repo set in `~/.claude/devsys/config.json`). Adapters `python` and `powershell` were verified on this machine, including that the PowerShell execution policy is Restricted, so commands need `-ExecutionPolicy Bypass`.
- Phase 5 (draft): `/devsys:update` skill (Opus, suggest-only, dry-run mode).
- 40 hook unit tests.

## 0.2.1 (2026-11-24)
- Live-verified in real headless Claude sessions on Windows 11 (Pro subscription):
  - guard denies secrets and asks before destructive commands
  - session-start context is injected
  - `/devsys:quick` builds end-to-end on Sonnet with tests first
  - the Stop gate forces a fix when tests fail
- Guard: asks before `git checkout --`, `git checkout .`, `git restore` (not `--staged`), `git stash drop|clear`. Seen live: Claude discarded uncommitted changes to fix a failing check.
- Guard: messages name the file type instead of the raw pattern, to save tokens.
- 37 hook unit tests.
- Statusline installed in user settings (backup kept) and live-verified in the terminal: Pro `rate_limits` arrive (5h/7d %), and usage.json feeds the budget levels.

## 0.2.0 (2026-11-24)
- Phase 1: Windows PowerShell 5.1 hooks (`hooks/hooks.json`, exec form):
  - `guard` (PreToolUse): denies secret files, asks before destructive commands
  - `stop-check` (Stop): runs the project's fast check; skips when the tree is unchanged since the last pass; gives up after 3 blocks
  - `format` (PostToolUse): optional formatter
  - `session-start`: current task, budget level, 30-day update reminder (suggest-only)
  - `budget` (UserPromptSubmit): injects the budget level only when it changes
- Statusline script (model, context %, 5h/7d usage, budget level) writing `~/.claude/devsys/usage.json`; installer with consent and backup.
- Skills: `/devsys:init` (scaffold via `scripts/init-project.ps1`), `/devsys:quick` (Quick lane, Sonnet).
- Project templates: CLAUDE.md with the architecture-guardian rule, AGENTS.md, devsys.json, settings deny rules, docs/ (spec, plan, HANDOFF, kb, decisions).
- 32 hook unit tests (`hooks/win/tests/run-tests.ps1`).
- Fix: init script no longer aborts on PS 5.1 when git writes to stderr.
- Pending: live verification inside real Claude sessions (needs the CLI logged in).

## 0.1.0 (2026-11-24)
- Phase 0: git repo, plugin and local marketplace manifests, folder skeleton.
- Capabilities manifest, update sources and meta-prompt.
- Platform decision: Windows PowerShell 5.1 (built in; PowerShell 7 not installed). Scripts stay 7-compatible.
