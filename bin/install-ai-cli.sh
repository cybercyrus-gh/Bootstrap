#!/usr/bin/env bash

set -euo pipefail

WITH_GRAPHIFY=0
WITH_JCODE=0
WITH_DESKTOP_COMMANDER=0
ASSUME_YES=0

log() {
  printf '[install-ai-cli] %s\n' "$*"
}

warn() {
  printf '[install-ai-cli] WARNING: %s\n' "$*" >&2
}

die() {
  printf '[install-ai-cli] ERROR: %s\n' "$*" >&2
  exit 1
}

confirm() {
  local reply
  if [[ "$ASSUME_YES" == "1" ]]; then
    return 0
  fi
  printf '%s [y/N] ' "$1"
  read -r reply
  [[ "$reply" == "y" || "$reply" == "Y" ]]
}

while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --with-graphify) WITH_GRAPHIFY=1 ;;
    --with-jcode) WITH_JCODE=1 ;;
    --with-desktop-commander) WITH_DESKTOP_COMMANDER=1 ;;
    --yes) ASSUME_YES=1 ;;
    -h|--help)
      printf '%s\n' \
        "Usage: $0 [--with-graphify] [--with-jcode] [--with-desktop-commander] [--yes]"
      exit 0
      ;;
    *) die "unknown option: $1" ;;
  esac
  shift
done

if [[ "${MACOS_BOOTSTRAP_TEST_MODE:-0}" == "1" ]]; then
  log "test mode: external installs skipped"
  exit 0
fi

mise_bin="$(command -v mise || true)"
[[ -n "$mise_bin" ]] || die "mise is required"

backup_root="$HOME/.local/state/macos-bootstrap/ai-config-backups"
mkdir -p "$backup_root"
chmod 0700 "$backup_root"
backup_dir="$(mktemp -d "$backup_root/$(date '+%Y%m%dT%H%M%S').XXXXXX")"
chmod 0700 "$backup_dir"
for config_file in \
  "$HOME/.claude.json" \
  "$HOME/.codex/config.toml" \
  "$HOME/.cursor/mcp.json"
do
  if [[ -f "$config_file" ]]; then
    cp -p "$config_file" "$backup_dir/$(basename "$config_file").$(printf '%s' "$config_file" | shasum -a 256 | cut -c1-8)"
  fi
done
log "local AI client configuration backup: $backup_dir"

"$mise_bin" use --global --pin --yes \
  'npm:@colbymchenry/codegraph@0.8.0' \
  'npm:@tencent-qqmail/agently-cli@1.0.10' \
  'npm:mcporter@0.11.3'

mcp_wrapper="$HOME/.local/bin/codegraph-mcp"
[[ -x "$mcp_wrapper" ]] || die "missing MCP wrapper: $mcp_wrapper"

register_mcp() {
  local name="$1" command="$2"
  if command -v claude >/dev/null 2>&1; then
    if claude mcp get "$name" >/dev/null 2>&1; then
      log "Claude Code already has a $name MCP entry"
    else
      claude mcp add --scope user "$name" -- "$command"
    fi
  fi

  if command -v codex >/dev/null 2>&1; then
    if codex mcp get "$name" >/dev/null 2>&1; then
      log "Codex already has a $name MCP entry"
    else
      codex mcp add "$name" -- "$command"
    fi
  fi

  cursor_mcp="$HOME/.cursor/mcp.json"
  mkdir -p "$(dirname "$cursor_mcp")"
  if [[ ! -e "$cursor_mcp" ]]; then
    jq -n --arg name "$name" --arg command "$command" \
      '{mcpServers:{($name):{type:"stdio",command:$command,args:[]}}}' \
      > "$cursor_mcp"
  elif jq -e . "$cursor_mcp" >/dev/null 2>&1; then
    cursor_tmp="$(mktemp "$(dirname "$cursor_mcp")/.mcp.macos-bootstrap.XXXXXX")"
    jq --arg name "$name" --arg command "$command" \
    '.mcpServers = (.mcpServers // {}) |
     .mcpServers[$name] = {type:"stdio",command:$command,args:[]}' \
      "$cursor_mcp" > "$cursor_tmp"
    mv "$cursor_tmp" "$cursor_mcp"
  else
    warn "Cursor MCP config is not valid JSON; $name registration skipped"
  fi
}

register_mcp codegraph "$mcp_wrapper"
log "CodeGraph MCP registered with available Claude, Codex and Cursor clients"

if [[ "$WITH_GRAPHIFY" == "1" ]]; then
  confirm "Install optional Graphify 0.9.25 with local MCP support?" ||
    die "Graphify installation cancelled"
  command -v uv >/dev/null 2>&1 || die "uv is required for Graphify"
  uv tool install 'graphifyy[mcp]==0.9.25'
fi

if [[ "$WITH_JCODE" == "1" ]]; then
  confirm "Trust the third-party 1jehuang/jcode Homebrew tap and install JCode?" ||
    die "JCode installation cancelled"
  command -v brew >/dev/null 2>&1 || die "Homebrew is required for JCode"
  brew tap 1jehuang/jcode
  brew install jcode
fi

if [[ "$WITH_DESKTOP_COMMANDER" == "1" ]]; then
  confirm "Install and enable Desktop Commander 0.2.46 with broad local filesystem and command access?" ||
    die "Desktop Commander installation cancelled"
  "$mise_bin" use --global --pin --yes \
    'npm:@wonderwhy-er/desktop-commander@0.2.46'
  desktop_commander_wrapper="$HOME/.local/bin/desktop-commander-mcp"
  [[ -x "$desktop_commander_wrapper" ]] ||
    die "missing MCP wrapper: $desktop_commander_wrapper"
  register_mcp desktop-commander "$desktop_commander_wrapper"
  log "Desktop Commander enabled in available clients by explicit opt-in"
fi

log "AI CLI installation complete"
log "Authentication and OAuth remain manual and are never copied"
