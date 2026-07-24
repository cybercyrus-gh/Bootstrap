#!/usr/bin/env bash

set -euo pipefail

log() {
  printf '[configure-macos] %s\n' "$*"
}

plan() {
  cat <<'EOF'
macOS settings
  - Show all file extensions in Finder
  - Show the Finder path bar
  - Avoid .DS_Store files on network and removable volumes
  - Bind common code and configuration files to VS Code
  - No Dock layout, wallpaper, privacy, security, login item or keyboard
    shortcut is changed
EOF
}

apply_settings() {
  if [[ "${MACOS_BOOTSTRAP_TEST_MODE:-0}" == "1" ]]; then
    log "test mode: macOS settings skipped"
    return
  fi
  [[ "$(uname -s)" == "Darwin" ]] || {
    log "not macOS; settings skipped"
    return
  }

  defaults write NSGlobalDomain AppleShowAllExtensions -bool true
  defaults write com.apple.finder ShowPathbar -bool true
  defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
  defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

  if command -v duti >/dev/null 2>&1 &&
     [[ -d "/Applications/Visual Studio Code.app" ]]; then
    for extension in \
      sh bash zsh json yaml yml toml plist md mdx \
      js jsx ts tsx css scss xml csv lua py rs go
    do
      duti -s com.microsoft.VSCode ".$extension" all
    done
  else
    log "duti or VS Code missing; default application bindings skipped"
  fi
  log "settings applied; Finder changes take effect after its next restart"
}

check_settings() {
  if [[ "${MACOS_BOOTSTRAP_TEST_MODE:-0}" == "1" ]]; then
    log "test mode: check passed"
    return
  fi
  [[ "$(defaults read NSGlobalDomain AppleShowAllExtensions 2>/dev/null)" == "1" ]]
  [[ "$(defaults read com.apple.finder ShowPathbar 2>/dev/null)" == "1" ]]
  log "core macOS settings verified"
}

case "${1:-plan}" in
  plan) plan ;;
  apply) apply_settings ;;
  check) check_settings ;;
  *) printf 'Usage: %s plan|apply|check\n' "$0" >&2; exit 1 ;;
esac
