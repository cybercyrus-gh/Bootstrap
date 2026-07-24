# macOS Bootstrap — Agent Instructions

Treat this repository as the source for a reversible workstation deployment.
Use `./bin/deploy.sh`; do not hand-write substitute copy, `sed`, `defaults`, or
package-manager commands.

Before applying:

1. Inspect `git status --short`.
2. Run `./bin/deploy.sh plan`.
3. Explain exactly which packages and destinations are involved.
4. Obtain user approval for `./bin/deploy.sh init --yes`.

After applying, run `./bin/deploy.sh check`. Preserve local edits, identities,
credentials and agent data. Do not run `brew bundle cleanup`, do not pipe
network downloads into a shell, and do not approve privileged MCP services on
the user's behalf.

Use `./bin/deploy.sh sync --yes` only for configuration-only updates after an
initial deployment.
