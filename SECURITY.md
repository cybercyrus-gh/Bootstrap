# Security

Please report security problems privately through GitHub's **Report a
vulnerability** feature when available.

The bootstrap follows four rules:

1. It never pipes a network response directly into a shell.
2. The Homebrew installer is pinned to a commit and verified with SHA-256.
3. Existing configuration is backed up before a marker-bounded edit.
4. Secrets, identities, credentials and agent data are outside project scope.

Review every update that changes `bin/`, `Brewfile`, `config/` or GitHub
workflows before running `apply`.

