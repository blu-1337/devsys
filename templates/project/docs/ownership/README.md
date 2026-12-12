# Ownership file (IP diligence folder)

This folder keeps the paperwork that shows **{{OWNER_NAME}} ({{OWNER_NICK}})** owns this project. Keep it current and you can answer "who wrote this code?" in a day, not a month. *This is a practical checklist, not legal advice. Before a sale, a funding round or a registration, have a lawyer review it.*

| Item | Where | Kept current by |
|------|-------|-----------------|
| AI disclosure | `../../AI_DISCLOSURE.md` | devsys, at every handover |
| Human decision log | `human-log.md` | devsys, whenever the owner decides something |
| Git trail | `git log` (AI commits carry `AI-Assisted` and `Human-Direction` trailers) | devsys, every commit |
| License scan and SBOM | `license-report.md`, `sbom.json` | `/devsys:ownership`, and the scan at handover |
| IP summary memo | `ip-summary.md` | `/devsys:ownership` |
| IP assignments | signed PDFs, outside the repo | **the owner**: from every co-founder, employee or contractor *before* their first commit |
| Copyright registration | certificates, outside the repo | **the owner**: register the flagship codebase. Claim the human authorship (selection, arrangement, edits) and disclaim the purely AI-generated parts |

## How to strengthen your authorship
- **Make real choices.** When devsys offers options, pick one; the choice is recorded. With `ownership.mode: "strict"` in `devsys.json`, devsys asks you to decide key design points itself.
- **Edit by hand where it matters.** Names, business rules, texts, the core algorithm. Commit those yourself, without the AI trailer, or tell Claude "I edited X" so it lands in the log.
- **Keep third-party code clean.** Only allowed licenses. Anything copyleft (GPL, AGPL) is removed or replaced before it ships.
