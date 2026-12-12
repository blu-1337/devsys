---
description: Ship the current project's work to GitHub with the gh CLI - check, commit with ownership trailers, push, optionally open a pull request, and read CI results back.
disable-model-invocation: true
argument-hint: "[pr] [create-repo]"
---

# devsys ship

Args: $ARGUMENTS

1. **Preconditions:** `gh --version` and `gh auth status`. If gh is missing or not signed in, stop and tell the owner the two commands (`winget install --id GitHub.cli -e`, then `gh auth login`). Never handle tokens yourself.
2. **Green first:** run `commands.check` from `devsys.json`. Red -> fix through the build loop, or stop and report; never ship red.
3. **Ownership:** uncommitted work -> commit with the ownership trailers (CLAUDE.md). If dependencies changed since the last scan, run `license-scan.ps1`; anything BLOCKED stops the ship.
4. **Remote:** no `origin` and arg `create-repo` -> `gh repo create <name> --private --source . --push` (always private unless the owner says otherwise). No origin and no arg -> ask once.
5. **Push** the current branch (never force-push; the guard asks anyway).
6. **PR** (arg `pr`, or the branch isn't main): `gh pr create --fill` with a body of: what changed, how it was verified (check output), ownership note ("AI-assisted with devsys; owner decisions in docs/ownership/human-log.md").
6b. **License gate in CI (once per repo):** if `.github/workflows/license-scan.yml` is missing, offer it in one line. On yes: copy `${CLAUDE_PLUGIN_ROOT}/templates/ci/license-scan.yml` to `.github/workflows/` and `${CLAUDE_PLUGIN_ROOT}/scripts/license-scan.ps1` to `tools/devsys/`, commit with the ownership trailers, push. From then on every PR and a weekly run re-check licenses (the guide's per-merge scan).
7. **CI:** if the repo has workflows, `gh run list --limit 1`, then `gh run watch <id> --exit-status` (run in the background if long). Failed -> fetch the failing step's log tail (`gh run view <id> --log-failed`) and route it to the build loop as a bug.
8. Report in <= 6 lines: commit(s), push target, PR URL, CI result.

Graphite (later, only when `graphite` is in `devsys.json` connectors): use `gt create` / `gt submit` to ship one plan task per stacked PR instead of steps 5-6.
