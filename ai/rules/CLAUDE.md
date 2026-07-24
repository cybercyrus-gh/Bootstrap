# Global Claude Code Rules

- Read the repository's own instructions before changing code.
- Lead with a plan for multi-file changes and verify the result.
- Preserve existing user work and unrelated changes.
- Prefer project-local version files; mise handles automatic switching.
- Never expose credentials, OAuth data, `.env` contents or private keys.
- Do not execute remote scripts directly from network responses.
- Do not install or enable MCP servers without showing their command, scope and
  permissions first.
- Before destructive commands, resolve exact targets and ask for confirmation.
- For frontend work, use accessible semantic HTML, responsive layouts,
  shadcn/ui composition and project design tokens rather than ad-hoc styling.
