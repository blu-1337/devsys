# AI disclosure: devsys

**Owner and human author:** Cristian Gilca (blu). **Started:** 2026-11-24. **Last updated:** 2026-12-12.

devsys was developed with AI assistance. It is disclosed here on purpose, so a reviewer can see what is human-directed and what is AI-assisted.

## Tools
| Tool | Role | Period |
|------|------|--------|
| Claude Code (desktop app and CLI) with Claude Opus 5.5 | Research, design drafts, implementation, testing | 2026-11-24 - present |
| Claude Sonnet 5.5 and Claude Haiku 5.5 | Test runs of the system itself (headless sessions, evals) | 2026-11-24 - present |

## Human contribution (the owner's authorship)
- **Concept and requirements:** a Claude-first, token-efficient development system for scripts, apps and plugins for other software. That covers the hands-off role, suggest-only updates, the guardian warnings, plan previews, dynamic usage budgeting, Windows-first, and an ownership trail. These are decisions D1-D11 in `PLAN.md` §0, plus the later decisions in `docs/ownership/human-log.md`.
- **Selection and arrangement:** the owner reviewed the plan, chose between alternatives (for example which update proposals to apply, excluding Fable models, and which connectors to adopt), and directed each phase.
- **Acceptance:** the owner approved each phase, installed and tested the system, and ran the GitHub publication steps.

## AI-assisted parts
| Area | AI-assisted | Human-directed |
|------|-------------|----------------|
| `PLAN.md`, `RESEARCH.md` | drafted by Claude from web research | requirements, decisions D1-D11, review |
| `hooks/win/` | implemented by Claude | budget levels, guard policy, Windows-only decision |
| `skills/`, `agents/` | implemented by Claude | lanes, guardian, plan preview, ownership, connectors |
| `evals/`, `stacks/`, `connectors/` | implemented by Claude | what to measure, which tools to allow or skip |

Commits from 2026-12-12 on carry `AI-Assisted:` and `Human-Direction:` trailers. Earlier commits are covered by this file and the human log.

## Third-party code
None. devsys uses only Windows PowerShell, git, Python's standard library and Claude Code itself. See `docs/ownership/license-report.md`.
