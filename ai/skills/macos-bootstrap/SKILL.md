---
name: macos-bootstrap
description: Safely plan, deploy, validate, update, or restore this macOS workstation configuration.
---

# Bootstrap

Use only the repository's deployment interface:

1. Run `./bin/deploy.sh plan`.
2. Review package, configuration and macOS-setting changes.
3. With explicit approval, run `./bin/deploy.sh init --yes`.
4. Run `./bin/deploy.sh check`.
5. Report local conflicts written as `*.macos-bootstrap.new`.

For an update, show the actual incoming diff before `git pull --ff-only`.
Never run Homebrew cleanup and never copy credentials or agent sessions.
When the user only wants already-installed terminal tools enabled, run
`./bin/deploy.sh shell --yes` followed by `./bin/deploy.sh shell-check`; this
does not require an initial deployment and must remain package-, editor-,
AI/MCP-, and macOS-free.
For configuration-only changes after initialization, use
`./bin/deploy.sh sync --yes`.
Restore configuration with `./bin/deploy.sh restore latest --yes`.
