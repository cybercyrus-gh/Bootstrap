#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

WITH_GRAPHIFY=0
WITH_JCODE=0
WITH_DESKTOP_COMMANDER=0
ASSUME_YES=0
SCRAPLING_VERSION="0.4.11"
HEADROOM_VERSION="0.32.1"
CHROME_DEVTOOLS_MCP_VERSION="1.6.0"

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
  "$HOME/.claude/settings.json" \
  "$HOME/.codex/config.toml" \
  "$HOME/.cursor/mcp.json" \
  "$HOME/.grok/config.toml" \
  "$HOME/Library/Application Support/Claude/claude_desktop_config.json"
do
  if [[ -f "$config_file" ]]; then
    cp -p "$config_file" "$backup_dir/$(basename "$config_file").$(printf '%s' "$config_file" | shasum -a 256 | cut -c1-8)"
  fi
done
log "local AI client configuration backup: $backup_dir"

cleanup_legacy_claude_disable() {
  local settings_file="$HOME/.claude/settings.json" config_tmp
  [[ -f "$settings_file" ]] || return 0
  if ! jq -e . "$settings_file" >/dev/null 2>&1; then
    warn "Claude settings are invalid; legacy MCP disable cleanup skipped"
    return 0
  fi
  config_tmp="$(mktemp "$HOME/.claude/.settings.macos-bootstrap.XXXXXX")"
  jq 'if .disabledMcpjsonServers then
        .disabledMcpjsonServers -= ["chrome-devtools"] |
        if (.disabledMcpjsonServers | length) == 0
        then del(.disabledMcpjsonServers) else . end
      else . end' \
    "$settings_file" > "$config_tmp"
  chmod 0600 "$config_tmp"
  if cmp -s "$settings_file" "$config_tmp"; then
    rm -f "$config_tmp"
  else
    mv "$config_tmp" "$settings_file"
    log "removed obsolete Claude MCP disable left by an earlier Bootstrap version"
  fi
}

cleanup_legacy_claude_disable

"$mise_bin" use --global --pin --yes \
  'npm:@colbymchenry/codegraph@0.8.0' \
  'npm:@tencent-qqmail/agently-cli@1.0.10' \
  "npm:chrome-devtools-mcp@$CHROME_DEVTOOLS_MCP_VERSION"
"$mise_bin" exec node@24.14.0 -- npm install --global \
  --prefix "$HOME/.local/share/macos-bootstrap/npm" \
  'mcporter@0.12.3'

mkdir -p "$HOME/.local/bin"
codegraph_wrapper="$HOME/.local/bin/codegraph-mcp"
chrome_devtools_wrapper="$HOME/.local/bin/chrome-devtools-mcp"
mcporter_wrapper="$HOME/.local/bin/mcporter"
npx_wrapper="$HOME/.local/bin/npx"

install_wrapper() {
  local source="$1" destination="$2" wrapper_tmp
  wrapper_tmp="$(mktemp "$HOME/.local/bin/.macos-bootstrap.XXXXXX")"
  install -m 0755 "$source" "$wrapper_tmp"
  mv -f "$wrapper_tmp" "$destination"
}

install_wrapper "$ROOT/config/bin/codegraph-mcp" "$codegraph_wrapper"
install_wrapper "$ROOT/config/bin/chrome-devtools-mcp" "$chrome_devtools_wrapper"
install_wrapper "$ROOT/config/bin/mcporter" "$mcporter_wrapper"
install_wrapper "$ROOT/config/bin/npx" "$npx_wrapper"

register_json_mcp() {
  local config_file="$1" name="$2" command="$3" env_pair="$4"
  local args_json env_json config_tmp
  shift 4
  args_json="$(jq -cn --args '$ARGS.positional' -- "$@")"
  if [[ -n "$env_pair" ]]; then
    env_json="$(jq -cn --arg key "${env_pair%%=*}" \
      --arg value "${env_pair#*=}" '{($key):$value}')"
  else
    env_json='{}'
  fi

  mkdir -p "$(dirname "$config_file")"
  if [[ ! -e "$config_file" ]]; then
    jq -n '{}' > "$config_file"
    chmod 0600 "$config_file"
  fi
  if ! jq -e . "$config_file" >/dev/null 2>&1; then
    warn "MCP config is not valid JSON; $name registration skipped: $config_file"
    return 1
  fi

  config_tmp="$(mktemp "$(dirname "$config_file")/.mcp.macos-bootstrap.XXXXXX")"
  jq --arg name "$name" --arg command "$command" \
    --argjson args "$args_json" --argjson env "$env_json" \
    '.mcpServers = (.mcpServers // {}) |
     .mcpServers[$name] = ({type:"stdio",command:$command,args:$args} +
       (if ($env | length) > 0 then {env:$env} else {} end))' \
    "$config_file" > "$config_tmp"
  chmod 0600 "$config_tmp"
  mv "$config_tmp" "$config_file"
}

remove_json_mcp() {
  local config_file="$1" name="$2" config_tmp
  [[ -f "$config_file" ]] || return 0
  if ! jq -e . "$config_file" >/dev/null 2>&1; then
    warn "MCP config is not valid JSON; old $name entry was not removed: $config_file"
    return 1
  fi
  config_tmp="$(mktemp "$(dirname "$config_file")/.mcp.macos-bootstrap.XXXXXX")"
  jq --arg name "$name" \
    'if .mcpServers then del(.mcpServers[$name]) else . end' \
    "$config_file" > "$config_tmp"
  chmod 0600 "$config_tmp"
  mv "$config_tmp" "$config_file"
}

remove_mcp() {
  local name="$1"
  command -v claude >/dev/null 2>&1 &&
    claude mcp remove --scope user "$name" >/dev/null 2>&1 || true
  command -v codex >/dev/null 2>&1 &&
    codex mcp remove "$name" >/dev/null 2>&1 || true
  command -v grok >/dev/null 2>&1 &&
    grok mcp remove --scope user "$name" >/dev/null 2>&1 || true
  remove_json_mcp "$HOME/.cursor/mcp.json" "$name"
  remove_json_mcp \
    "$HOME/Library/Application Support/Claude/claude_desktop_config.json" "$name"
}

register_mcp() {
  local name="$1" command="$2" env_pair="$3"
  shift 3

  if command -v claude >/dev/null 2>&1; then
    claude mcp remove --scope user "$name" >/dev/null 2>&1 || true
    if [[ -n "$env_pair" ]]; then
      claude mcp add --scope user "$name" -e "$env_pair" -- "$command" "$@"
    else
      claude mcp add --scope user "$name" -- "$command" "$@"
    fi
  fi

  if command -v codex >/dev/null 2>&1; then
    codex mcp remove "$name" >/dev/null 2>&1 || true
    if [[ -n "$env_pair" ]]; then
      codex mcp add --env "$env_pair" "$name" -- "$command" "$@"
    else
      codex mcp add "$name" -- "$command" "$@"
    fi
  fi

  if command -v grok >/dev/null 2>&1; then
    grok mcp remove --scope user "$name" >/dev/null 2>&1 || true
    if [[ -n "$env_pair" ]]; then
      grok mcp add --scope user "$name" -e "$env_pair" -- "$command" "$@"
    else
      grok mcp add --scope user "$name" -- "$command" "$@"
    fi
  fi

  register_json_mcp "$HOME/.cursor/mcp.json" \
    "$name" "$command" "$env_pair" "$@"
  claude_desktop_config="$HOME/Library/Application Support/Claude/claude_desktop_config.json"
  if [[ -d "/Applications/Claude.app" ||
        -d "$HOME/Applications/Claude.app" ||
        -d "$(dirname "$claude_desktop_config")" ||
        -f "$claude_desktop_config" ]]; then
    register_json_mcp "$claude_desktop_config" \
      "$name" "$command" "$env_pair" "$@"
  fi
}

uv_bin="$(command -v uv || true)"
[[ -n "$uv_bin" ]] || die "uv is required for local Python MCP tools"
mise_python="$("$mise_bin" which python)"
[[ -x "$mise_python" ]] || die "mise Python is required for local Python MCP tools"

install_uv_tool() {
  local name="$1" version="$2" package="$3" binary="$4"
  local installed_version=""
  if [[ -x "$binary" ]]; then
    installed_version="$("$binary" --version 2>/dev/null | awk '{print $NF}')"
  fi
  if [[ "$installed_version" != "$version" ]]; then
    "$uv_bin" tool install --force --python "$mise_python" \
      "$package==$version"
  else
    log "$name $version already installed in its uv tool environment"
  fi
  [[ -x "$binary" ]] || die "$name executable not found: $binary"
}

scrapling_bin="$HOME/.local/bin/scrapling"
headroom_bin="$HOME/.local/bin/headroom"
install_uv_tool Scrapling "$SCRAPLING_VERSION" \
  'scrapling[all]' "$scrapling_bin"
install_uv_tool Headroom "$HEADROOM_VERSION" \
  'headroom-ai[all]' "$headroom_bin"

"$scrapling_bin" install

chrome_devtools_bin="$("$mise_bin" which chrome-devtools-mcp)"
[[ -x "$chrome_devtools_bin" ]] ||
  die "Chrome DevTools MCP executable not found: $chrome_devtools_bin"

remove_mcp chrome-devtools-local
register_mcp codegraph "$codegraph_wrapper" ""
register_mcp scrapling "$scrapling_bin" "" mcp
register_mcp headroom "$headroom_bin" "" mcp serve
register_mcp chrome-devtools "$chrome_devtools_wrapper" \
  "CHROME_DEVTOOLS_MCP_NO_UPDATE_CHECKS=1" \
  --headless --isolated --no-usage-statistics --no-performance-crux
log "Reviewed local MCPs registered with available Claude, Codex, Cursor and Grok clients"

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
  register_mcp desktop-commander "$desktop_commander_wrapper" ""
  log "Desktop Commander enabled in available clients by explicit opt-in"
fi

log "AI CLI installation complete"
log "Authentication and OAuth remain manual and are never copied"
