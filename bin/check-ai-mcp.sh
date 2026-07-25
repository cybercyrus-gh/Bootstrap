#!/usr/bin/env bash

set -euo pipefail

readonly MCP_NAMES=(codegraph scrapling headroom chrome-devtools)
failures=0

ok() {
  printf '  OK    %s\n' "$1"
}

fail() {
  printf '  FAIL  %s\n' "$1" >&2
  failures=$((failures + 1))
}

check_executable() {
  local path="$1"
  if [[ -x "$path" ]]; then
    ok "$path"
  else
    fail "missing executable: $path"
  fi
}

check_json_client() {
  local label="$1" config_file="$2" name
  if [[ ! -f "$config_file" ]] || ! jq -e . "$config_file" >/dev/null 2>&1; then
    fail "$label MCP config is missing or invalid: $config_file"
    return
  fi
  for name in "${MCP_NAMES[@]}"; do
    if jq -e --arg name "$name" \
      '.mcpServers[$name].command | strings | startswith("/")' \
      "$config_file" >/dev/null; then
      ok "$label: $name"
    else
      fail "$label missing absolute command for $name"
    fi
  done
}

printf '%s\n' "Local MCP executables"
check_executable "$HOME/.local/bin/codegraph-mcp"
check_executable "$HOME/.local/bin/scrapling"
check_executable "$HOME/.local/bin/headroom"
check_executable "$HOME/.local/bin/chrome-devtools-mcp"
check_executable "$HOME/.local/bin/mcporter"
check_executable "$HOME/.local/bin/npx"

if [[ -x "$HOME/.local/bin/mcporter" ]]; then
  printf '%s\n' "MCP handshake"
  health_file="$(mktemp "${TMPDIR:-/tmp}/macos-bootstrap-mcp.XXXXXX")"
  trap 'rm -f "$health_file"' EXIT
  "$HOME/.local/bin/mcporter" list --json > "$health_file" 2>/dev/null || true
  if jq -e '.servers | arrays' "$health_file" >/dev/null 2>&1; then
    for name in "${MCP_NAMES[@]}"; do
      if jq -e --arg name "$name" \
        '.servers[] | select(.name == $name and .status == "ok")' \
        "$health_file" >/dev/null; then
        ok "$name"
      else
        fail "$name did not complete an MCP handshake"
      fi
    done
  else
    fail "mcporter health inventory failed"
  fi
fi

if command -v claude >/dev/null 2>&1; then
  printf '%s\n' "Claude Code registration"
  for name in "${MCP_NAMES[@]}"; do
    if claude mcp get "$name" >/dev/null 2>&1; then
      ok "$name"
    else
      fail "Claude Code: $name"
    fi
  done
fi

if command -v codex >/dev/null 2>&1; then
  printf '%s\n' "Codex registration"
  for name in "${MCP_NAMES[@]}"; do
    if codex mcp get "$name" >/dev/null 2>&1; then
      ok "$name"
    else
      fail "Codex: $name"
    fi
  done
fi

if command -v grok >/dev/null 2>&1; then
  printf '%s\n' "Grok registration and handshake"
  grok_file="$(mktemp "${TMPDIR:-/tmp}/macos-bootstrap-grok-mcp.XXXXXX")"
  grok mcp doctor --json > "$grok_file" 2>/dev/null || true
  if jq -e '.servers | arrays' "$grok_file" >/dev/null 2>&1; then
    for name in "${MCP_NAMES[@]}"; do
      if jq -e --arg name "$name" \
        '.servers[] | select(.name == $name and .healthy == true)' \
        "$grok_file" >/dev/null; then
        ok "$name"
      else
        fail "Grok: $name"
      fi
    done
  else
    fail "Grok MCP doctor failed"
  fi
  rm -f "$grok_file"
fi

printf '%s\n' "GUI client registration"
check_json_client Cursor "$HOME/.cursor/mcp.json"
claude_desktop_config="$HOME/Library/Application Support/Claude/claude_desktop_config.json"
if [[ -d "/Applications/Claude.app" ||
      -d "$HOME/Applications/Claude.app" ||
      -f "$claude_desktop_config" ]]; then
  check_json_client "Claude Desktop" "$claude_desktop_config"
fi

if [[ "$failures" -gt 0 ]]; then
  printf '[check-ai-mcp] ERROR: %s check(s) failed\n' "$failures" >&2
  exit 1
fi
printf '%s\n' "[check-ai-mcp] all reviewed local MCP checks passed"
