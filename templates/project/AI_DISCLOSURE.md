# AI disclosure: {{PROJECT_NAME}}

**Owner and human author:** {{OWNER_NAME}} ({{OWNER_NICK}}). **Started:** {{DATE}}. **Last updated:** {{DATE}}.

This project is developed with AI assistance. It is disclosed here on purpose, so that anyone reviewing the code, such as a buyer, an investor or the Copyright Office, can see exactly which parts are human and which are AI-assisted.

## Tools
| Tool | Role | Period |
|------|------|--------|
| Claude Code with devsys {{DEVSYS_VERSION}} | Planning (Claude Opus), implementation and review (Claude Sonnet), search and bookkeeping (Claude Haiku) | {{DATE}} - present |

## Human contribution (the owner's authorship)
- **Direction and requirements:** what the software does, for whom, and what counts as done (`docs/spec.md`).
- **Selection and arrangement:** architecture and design choices made or approved by the owner (`docs/decisions/`, `docs/ownership/human-log.md`).
- **Acceptance:** every release was tested by the owner, and the feedback drove the changes (`docs/HANDOFF.md`, `docs/ownership/human-log.md`).
- **Own code:** commits without the `AI-Assisted` trailer are written or edited by the owner.

## AI-assisted parts
Commits carry an `AI-Assisted:` trailer, plus a `Human-Direction:` trailer naming the owner decision they implement. To list them, run `git log --grep="AI-Assisted" --oneline`.

| Area | AI-assisted | Human-edited / directed |
|------|-------------|-------------------------|
| (filled at each handover) | | |

## Third-party code
All dependencies and their licenses are listed in `docs/ownership/license-report.md`. Only permissive licenses are allowed, and the list is set in `devsys.json` under `ownership.allowedLicenses`.
