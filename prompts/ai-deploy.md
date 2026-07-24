# Prompt: let an AI deploy this Mac

Copy the block below into Claude Code, Cursor, Codex or another local coding
agent while its working directory is this repository:

```text
Configure this Mac from the current macos-bootstrap repository.

1. Read CLAUDE.md and AGENTS.md.
2. Confirm the repository is clean and show the current commit.
3. Run ./bin/deploy.sh plan and explain the package, file and macOS changes.
4. Do not run brew bundle cleanup, do not execute remote scripts, do not copy
   credentials, and do not overwrite locally modified files.
5. Ask me once for approval before making changes.
6. After approval, run ./bin/deploy.sh init --yes.
7. Run ./bin/deploy.sh check.
8. Report installed tools, copied files, *.macos-bootstrap.new conflicts, and
   any login or OAuth step that only I can complete.
```
