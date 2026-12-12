---
description: Upgrade this devsys project (or all of them) to the installed devsys version - adds missing template files, refreshes devsys-managed CLAUDE.md sections and devsys.json keys, never touches the owner's own text or uncommitted files.
disable-model-invocation: true
argument-hint: "[all] [dry-run]"
---

# devsys upgrade

Args: $ARGUMENTS

- **This project** (default): run `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/upgrade-project.ps1" -Target . -Commit` (add `-DryRun` and drop `-Commit` for "dry-run"). Report the JSON result in <= 6 lines: from -> to, what changed, what was skipped and why.
- **all**: run `"${CLAUDE_PLUGIN_ROOT}/scripts/sync-projects.ps1"` (same flags) - every registered project plus devsys projects next to the devsys source repo.
- If the result says ownership tracking was just added: offer once to back-fill the decision log from evidence (`/devsys:ownership setup`).
- Skipped files have uncommitted changes: tell the owner which ones; rerun after they commit.
- Never edit the owner's own CLAUDE.md sections; never force anything.
