# Connectors (MCP servers and CLIs)

devsys keeps connectors **few, per project and proven**. Background and evidence are in the "devsys connector stack" research page (2026-12-12).

## Rules
1. **CLI plus skill first.** Use an MCP server only when there is no good CLI, or when it handles sign-in better.
2. **Project scope only.** Add servers with `claude mcp add --scope project ...`, which writes `.mcp.json` in the project root. Never add them globally.
3. **Earn the place.** Each connector has an eval note. Drop it if a run without it does as well. `/devsys:update` proposes removing unused ones.
4. **No secrets in files.** Use the connector's own OAuth sign-in or an environment variable. The devsys guard still blocks `.env` access.
5. **Record it.** List added connectors in `devsys.json` under `connectors`, with a one-line ADR saying why.

## Registry
| id | Kind | Offer when | Add (PowerShell, in the project folder) | Used by |
|----|------|-----------|------------------------------------------|---------|
| `gh` | CLI | the project has a GitHub remote, or the owner wants one | `winget install --id GitHub.cli -e`, then `gh auth login` (the owner does this once per machine); without admin rights: the portable zip from github.com/cli/cli releases, SHA-256 checked, unpacked to `%LOCALAPPDATA%\Programs\gh` and added to the user PATH | `/devsys:ship` |
| `context7` | remote MCP | the code uses third-party libraries or frameworks | `claude mcp add --scope project --transport http context7 https://mcp.context7.com/mcp` | `researcher`, `implementer` (current library docs) |
| `mslearn` | remote MCP | stack is dotnet / C#, Windows APIs, Azure, or the host-app profile targets a .NET host such as ATAS | `claude mcp add --scope project --transport http mslearn https://learn.microsoft.com/api/mcp` | `researcher` (official .NET docs and code samples) |
| `playwright` | CLI / Python | the project has a web UI | Python: `uv tool install playwright`, then `playwright install chromium`. Node: Playwright CLI and its skill | Standard lane browser check |
| `serena` | MCP (stdio) | the codebase is above ~5k lines and navigation is slowing work | per Serena's docs; run an eval first | `implementer` |
| `sentry` | remote MCP | a deployed app has real users and uses Sentry | `claude mcp add --scope project --transport http sentry https://mcp.sentry.dev/mcp` | `/devsys:feedback` |
| `graphite` | CLI + MCP | the owner reviews pull requests, or there is a second contributor | `gt` CLI (needs Node), then `claude mcp add --scope project graphite gt mcp` | `/devsys:ship` stacks (later) |

Not used on purpose: GitHub MCP (`gh` costs a fraction of the tokens), Obsidian MCPs (open the folder in Obsidian instead), memory servers (the file KB plus git covers it), web-search MCPs (built in), team trackers (`docs/plan.md` is the tracker).

## Obsidian
The devsys project knowledge is plain Markdown with `[[wikilinks]]`. To browse it with graph view and backlinks, open a project folder, or your whole projects folder, as an Obsidian vault (`winget install Obsidian.Obsidian`). `.obsidian/` is git-ignored. Lessons that hold across projects live in `lessons/` in the devsys repo, also Markdown.
