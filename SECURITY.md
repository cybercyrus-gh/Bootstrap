# Security

Please report security problems privately through GitHub's **Report a
vulnerability** feature when available.

The deployment follows these rules:

1. It never pipes a network response directly into a shell.
2. The Homebrew installer is pinned to a commit and verified with SHA-256.
3. Existing configuration is backed up before an edit.
4. No deployed file is a symlink to this checkout.
5. Locally modified copies are preserved; updates are written as
   `*.macos-bootstrap.new`.
6. Secrets, identities, credentials, OAuth state, histories and sessions are
   outside project scope.
7. Privileged optional MCP servers are not enabled automatically.
8. Shell-only deployment installs no packages and touches only its documented
   shell, terminal Git and copied CLI configuration targets. It rejects
   symlinked targets or parent directories and malformed shell marker blocks
   before writing configuration.

Review every update that changes `bin/`, `Brewfile`, `config/`, `ai/`,
`themes/` or GitHub workflows before running `deploy.sh init` or `update`.
