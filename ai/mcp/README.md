# MCP Profile

MCP servers can execute local commands or access external accounts. This
profile enables only the reviewed local integrations listed below automatically.

## Automatic

- **CodeGraph** — installed through mise at an exact version. Deployment
  registers a copied absolute-path wrapper with Claude Code, Cursor and Codex,
  so GUI clients do not depend on an interactive shell `PATH`.
- **[mcporter 0.12.3](https://www.npmjs.com/package/mcporter)** — installed under a private npm prefix and launched by a
  copied wrapper through the pinned mise Node. It can inspect or call configured
  MCP servers without relying on a GUI client's interactive shell `PATH`.
- **[Scrapling 0.4.11](https://scrapling.readthedocs.io/en/latest/ai/mcp-server.html)** — installed with all crawler, browser and MCP features
  in an isolated uv tool environment backed by the mise-managed Python.
  Every deployment cheaply verifies its browser dependencies and restores them
  if an external cache cleanup removed them.
- **[Headroom 0.32.1](https://headroomlabs-ai.github.io/headroom/mcp/)** — installed as a persistent uv tool instead of being
  resolved by `uvx` at every client startup.
- **[Chrome DevTools MCP 1.6.0](https://github.com/ChromeDevTools/chrome-devtools-mcp)** — installed through mise's npm backend instead
  of `npx ...@latest`. It launches a temporary isolated headless profile with
  usage statistics, CrUX lookups and update checks disabled.
- **npx compatibility bridge** — a copied `~/.local/bin/npx` wrapper routes
  plugin-bundled MCP commands through mise Node 24.14.0. This keeps third-party
  plugin servers launchable from GUI agents without installing a second Node.

The absolute executable paths for reviewed local MCPs are registered with
detected Claude Code/Desktop, Codex, Cursor and Grok clients, so GUI launches
do not depend on an interactive shell `PATH`. Existing client files are merged,
not replaced, and backed up before registration. The local Chrome server uses
the standard `chrome-devtools` name so clients with precedence rules can replace
an older plugin-bundled definition instead of loading two copies.

## Available by explicit opt-in

- **Graphify 0.9.25** — local knowledge graph and MCP server. Install with
  `./bin/install-ai-cli.sh --with-graphify`. Its MCP needs a project-specific
  `graphify-out/graph.json`, so the bootstrap does not invent one global
  registration. Build a graph in the project, then run
  `python -m graphify.serve graphify-out/graph.json` from that project or use
  Graphify's client-specific install command.
- **JCode** — separate agent harness distributed through
  `1jehuang/jcode`. Install with `./bin/install-ai-cli.sh --with-jcode` only
  after reviewing and approving that third-party Homebrew tap.
- **Desktop Commander** — intentionally not automated because it grants broad
  filesystem and command-execution capabilities. A version-pinned explicit
  opt-in is available with
  `./bin/install-ai-cli.sh --with-desktop-commander`.

## Not silently invented

No authoritative package or repository was identified for the
`whathappened` MCP mentioned in the source description. This project provides
the useful `git whathappened` alias instead. OpenWorker is a separate service,
not a required local coding CLI. Add either only after selecting an exact,
reviewable source.

API keys, OAuth tokens and MCP login state remain local and are never copied.
