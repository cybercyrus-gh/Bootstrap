#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LAZY_COMMIT="306a05526ada86a7b30af95c5cc81ffba93fef97"

if [[ "${MACOS_BOOTSTRAP_TEST_MODE:-0}" == "1" ]]; then
  printf '[install-editors] test mode: external installs skipped\n'
  exit 0
fi

log() {
  printf '[install-editors] %s\n' "$*"
}

find_vscode() {
  if command -v code >/dev/null 2>&1; then
    command -v code
  elif [[ -x "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" ]]; then
    printf '%s\n' "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
  fi
}

find_cursor() {
  if command -v cursor >/dev/null 2>&1; then
    command -v cursor
  elif [[ -x "/Applications/Cursor.app/Contents/Resources/app/bin/cursor" ]]; then
    printf '%s\n' "/Applications/Cursor.app/Contents/Resources/app/bin/cursor"
  fi
}

install_extensions() {
  local editor="$1" extension
  [[ -n "$editor" ]] || return 0
  while IFS= read -r extension; do
    [[ -n "$extension" && "$extension" != \#* ]] || continue
    "$editor" --install-extension "$extension"
  done < "$ROOT/config/vscode/extensions.txt"
}

install_lazy() {
  local destination="$HOME/.local/share/nvim/lazy/lazy.nvim"
  if [[ -e "$destination" && ! -d "$destination/.git" ]]; then
    log "skip lazy.nvim: $destination exists and is not a Git checkout"
    return
  fi

  if [[ ! -d "$destination/.git" ]]; then
    mkdir -p "$destination"
    git -C "$destination" init
    git -C "$destination" remote add origin https://github.com/folke/lazy.nvim.git
  fi

  if [[ -n "$(git -C "$destination" status --porcelain 2>/dev/null)" ]]; then
    log "skip lazy.nvim update: checkout has local modifications"
    return
  fi

  git -C "$destination" fetch --depth=1 origin "$LAZY_COMMIT"
  git -C "$destination" checkout --detach FETCH_HEAD
}

vscode_bin="$(find_vscode || true)"
cursor_bin="$(find_cursor || true)"

if [[ -n "$vscode_bin" ]]; then
  log "installing VS Code extensions"
  install_extensions "$vscode_bin"
else
  log "VS Code CLI not found; extension installation skipped"
fi

if [[ -n "$cursor_bin" ]]; then
  log "installing Cursor extensions"
  install_extensions "$cursor_bin"
else
  log "Cursor CLI not found; extension installation skipped"
fi

if command -v nvim >/dev/null 2>&1; then
  log "installing pinned Neovim plugin manager"
  install_lazy
  nvim --headless "+Lazy! sync" +qa
else
  log "Neovim not found; plugin installation skipped"
fi

log "editor installation complete"
