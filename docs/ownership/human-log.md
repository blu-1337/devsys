# Human decision log: devsys

The owner's creative and directing decisions, newest last, one line each: `YYYY-MM-DD | kind | decision`. Entries before 2026-12-12 are reconstructed from PLAN.md §0, CHANGELOG.md and the build conversation, and marked as such.

2026-11-24 | requirement | Concept: a reusable, very token-efficient Claude system for scripts, software, advanced features and plugins for other software; analyze a reference video and 50+ sources first; plan before building (reconstructed from conversation)
2026-11-24 | requirement | Model policy: Opus for planning and hard work, cheaper models (Haiku low, Sonnet) where suitable; must adapt to future Claude versions and include a self-update mechanism (reconstructed from conversation)
2026-11-24 | choice | D1 local git now, GitHub later as a plugin; D2 Claude Pro plan; D3 stack-agnostic (reconstructed from PLAN.md §0)
2026-11-24 | choice | D4 hands-off role: owner describes and tests; D5 parallel agents only at single-agent quality, Haiku low for parallel work; D6 updates suggest-only; D7 domain projects (ATAS, trading) separate (reconstructed from PLAN.md §0)
2026-11-24 | requirement | D8 warn when a request goes against best practice or destabilizes the architecture, and ask to confirm; D9 short no-fluff plan preview before building, on by default; D10 watch usage and adapt dynamically; D11 Windows 11 only for now (reconstructed from PLAN.md §0)
2026-11-24 | approval | Approved Phase 0, then Phase 1, then installing the status bar (reconstructed from conversation)
2026-11-24 | approval | Directed phases 2-6 to run without further prompts (reconstructed from conversation)
2026-11-24 | choice | Update proposals: applied 1-5, skipped 6 and the Fable warning; Fable models never to be used by devsys (reconstructed from CHANGELOG 0.3.2)
2026-11-24 | acceptance | Created the private GitHub repo blu-1337/devsys and pushed; restarted and confirmed the usage workflow (reconstructed from conversation)
2026-12-12 | requirement | Asked for connector research to make devsys more efficient (Graphite and Obsidian as starting ideas)
2026-12-12 | choice | Adopted the connector plan (CLI-first, per-project, eval-gated; gh, Context7, Microsoft Learn first) and asked for it to be built as v0.4
2026-12-12 | requirement | Projects must be provably the owner's: always use nickname blu and git author Cristian Gilca; adopt the AI-code ownership checklist (disclosure, trailers, human-edit trail, license scan, IP folder)
2026-12-12 | choice | Keep the devsys GitHub repo public (checked and confirmed after it was found to be public)
