# Bootstrap — Claude Code Instructions

This repository is a reviewed source of workstation configuration. Deployed
files are copies; the shell never sources files from the Git checkout.

## Roles

- **Consumer**: inspect and run the existing deployment commands. Do not modify
  the repository.
- **Maintainer**: change templates or scripts only when the user explicitly
  asks to modify this repository.

## Consumer workflow

1. Run `git status --short` and `./bin/deploy.sh plan`.
2. Explain the plan and any `.macos-bootstrap.new` conflicts.
3. After user approval, run `./bin/deploy.sh init --yes`.
4. Run `./bin/deploy.sh check`.
5. Report skipped files, conflicts and any manual login/OAuth steps.

For updates, fetch first, show the actual diff under `bin/`, `config/`, `ai/`,
`themes/` and `Brewfile`, and obtain approval before pulling or deploying.
For a shell-only request when terminal tools are already installed, use
`./bin/deploy.sh shell --yes`, then `./bin/deploy.sh shell-check`; this does not
require an initial deployment and must not install packages or configure
editors, AI/MCP, or macOS defaults.
For configuration-only changes on an initialized machine, use
`./bin/deploy.sh sync --yes`; do not rerun package installers manually.

## Hard rules

- Never run `brew bundle cleanup`.
- Never copy credentials, OAuth state, API keys, SSH keys, `.env` files,
  histories or agent sessions into this repository.
- Never execute mutable network content with `curl | sh` or equivalent.
- Never overwrite a locally modified deployed file. The deployer must emit a
  `.macos-bootstrap.new` candidate instead.
- Never enable a privileged MCP server without explicit user approval.
