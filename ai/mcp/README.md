# MCP Profile

MCP servers can execute local commands or access external accounts. This
profile enables only the reviewed local CodeGraph integration automatically.

## Automatic

- **CodeGraph** — installed through mise at an exact version. Deployment
  registers a copied absolute-path wrapper with Claude Code, Cursor and Codex,
  so GUI clients do not depend on an interactive shell `PATH`.
- **mcporter** — installed through mise and used to inspect or call configured
  MCP servers. It imports supported client configurations; no credentials are
  stored in this repository.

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
