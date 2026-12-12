---
description: Audit and document that the current project is provably the owner's - AI disclosure, human decision trail, git authorship trailers, license scan + SBOM, and the one-page IP summary for due diligence. Also records owner edits and fills gaps.
disable-model-invocation: true
argument-hint: "[audit | edit <what you changed> | setup]"
---

# devsys ownership

Args: $ARGUMENTS (default: audit). This is a practical evidence trail, **not legal advice**; say so once in the report. Never invent human contributions: record only what the owner said or did.

## setup (older projects without ownership files)
Copy the missing files from `${CLAUDE_PLUGIN_ROOT}/templates/project/` (`LICENSE`, `AI_DISCLOSURE.md`, `docs/ownership/*`), fill owner from `%USERPROFILE%\.claude\devsys\config.json` (`owner`), add the `ownership` block to `devsys.json` and the Ownership section to CLAUDE.md. Back-fill `human-log.md` only from evidence that exists (spec, ADRs, HANDOFF feedback, commit messages), each line marked `(reconstructed from <source>)`. Then run audit.

## edit <what>
The owner changed code or text personally: log `YYYY-MM-DD | edit | <what>` and, if uncommitted, commit it **without** the AI trailer (`edit: <what>`, `--trailer "Human-Authored: <owner name>"`).

## audit
1. **Git trail** (PowerShell): total commits; `git log --grep="AI-Assisted" --oneline` count; commits with `Human-Direction`; owner commits without the AI trailer; authors other than the owner (`git log --format="%an <%ae>" | Sort-Object -Unique`). Any other human author -> needs a signed IP assignment.
2. **Decision trail:** `docs/ownership/human-log.md` entries by kind; AI_DISCLOSURE `Last updated` vs latest commit date; table has a row per module in `docs/plan.md` contracts.
3. **Licenses:** run `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/license-scan.ps1"` (writes `license-report.md` + `sbom.json`). Also grep the source (not dependencies) for foreign copyright/license headers (`Copyright (c)`, `SPDX-License-Identifier`, `GNU General Public`) that aren't the owner's.
4. **Write `docs/ownership/ip-summary.md`** (<= 40 lines): what the product is; owner and human author; what is human-authored (decisions, selection/arrangement, owner edits - with counts and pointers); what is AI-assisted (with counts); third-party licenses status; other contributors and assignment status; registration status; open actions. Date it.
5. Write today's date to `docs/ownership/last-audit.txt`; fix what you can (stale disclosure table, missing log lines that have evidence); commit `docs: ownership audit <date>` with both trailers: `--trailer "AI-Assisted: Claude Code (<model id>) via devsys" --trailer "Human-Direction: owner requested /devsys:ownership audit (<date>)"`.
6. Report <= 10 lines: score as a checklist (git trail / decision log / disclosure / licenses / contributors / registration), and the owner's to-dos (things only they can do: sign assignments, register the copyright, make personal edits in key areas).
