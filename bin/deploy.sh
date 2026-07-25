#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ASSUME_YES=0
CONFLICTS=0
CHANGES=0
BEGIN_MARKER="# >>> macos-bootstrap >>>"
END_MARKER="# <<< macos-bootstrap <<<"
# shellcheck disable=SC2016 # This is written literally for future Zsh sessions.
MANAGED_SOURCE='[[ -r "$HOME/.config/macos-bootstrap/shell.zsh" ]] && source "$HOME/.config/macos-bootstrap/shell.zsh"'

if [[ "${MACOS_BOOTSTRAP_TEST_MODE:-0}" == "1" ]]; then
  : "${MACOS_BOOTSTRAP_TEST_HOME:?MACOS_BOOTSTRAP_TEST_HOME is required in test mode}"
  TARGET_HOME="$MACOS_BOOTSTRAP_TEST_HOME"
else
  TARGET_HOME="$HOME"
fi

STATE_DIR="$TARGET_HOME/.local/state/macos-bootstrap/deploy"
HASH_DIR="$STATE_DIR/hashes"
BACKUP_ROOT="$STATE_DIR/backups"
BACKUP_DIR=""
MANIFEST=""
ZSHRC="$TARGET_HOME/.zshrc"

log() {
  printf '[deploy] %s\n' "$*"
}

warn() {
  printf '[deploy] WARNING: %s\n' "$*" >&2
}

die() {
  printf '[deploy] ERROR: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage:
  ./bin/deploy.sh plan
  ./bin/deploy.sh init [--yes]
  ./bin/deploy.sh update [--yes]
  ./bin/deploy.sh shell [--yes]
  ./bin/deploy.sh shell-check
  ./bin/deploy.sh sync [--yes]
  ./bin/deploy.sh themes [--yes]
  ./bin/deploy.sh check
  ./bin/deploy.sh backups
  ./bin/deploy.sh restore <latest|timestamp> [--yes]

init      Install packages and deploy the complete workstation profile.
update    Reapply the already-reviewed checkout; it never pulls Git itself.
shell     Configure installed terminal tools and Git Delta only. It installs
          no packages and does not touch editors, AI/MCP or macOS defaults.
shell-check
          Validate only the shell and terminal Git configuration.
sync      Copy configuration only; skip packages, MCP registration and macOS.
themes    Deploy terminal and CLI themes only.
check     Validate package, copy, Git include and macOS state.
restore   Restore files from the selected deployment backup and its matching
          shell bootstrap backup when relevant. Installed packages and macOS
          defaults remain.
EOF
}

parse_yes() {
  while [[ "$#" -gt 0 ]]; do
    case "$1" in
      --yes) ASSUME_YES=1 ;;
      *) die "unknown option: $1" ;;
    esac
    shift
  done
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

sha256_file() {
  shasum -a 256 "$1" | awk '{print $1}'
}

sha256_text() {
  printf '%s' "$1" | shasum -a 256 | awk '{print $1}'
}

git_global() {
  if [[ "${MACOS_BOOTSTRAP_TEST_MODE:-0}" == "1" ]]; then
    git config --file "$TARGET_HOME/.gitconfig" "$@"
  else
    git config --global "$@"
  fi
}

emit_mappings() {
  printf '%s\t%s\n' config/shell.zsh "$TARGET_HOME/.config/macos-bootstrap/shell.zsh"
  printf '%s\t%s\n' config/shell/interactive.zsh "$TARGET_HOME/.config/macos-bootstrap/interactive.zsh"
  printf '%s\t%s\n' config/starship.toml "$TARGET_HOME/.config/starship.toml"
  printf '%s\t%s\n' config/bin/codegraph-mcp "$TARGET_HOME/.local/bin/codegraph-mcp"
  printf '%s\t%s\n' config/bin/chrome-devtools-mcp "$TARGET_HOME/.local/bin/chrome-devtools-mcp"
  printf '%s\t%s\n' config/bin/mcporter "$TARGET_HOME/.local/bin/mcporter"
  printf '%s\t%s\n' config/bin/npx "$TARGET_HOME/.local/bin/npx"
  printf '%s\t%s\n' config/bin/desktop-commander-mcp "$TARGET_HOME/.local/bin/desktop-commander-mcp"

  printf '%s\t%s\n' config/atuin/config.toml "$TARGET_HOME/.config/atuin/config.toml"
  printf '%s\t%s\n' config/bat/config "$TARGET_HOME/.config/bat/config"
  printf '%s\t%s\n' config/btop/btop.conf "$TARGET_HOME/.config/btop/btop.conf"
  printf '%s\t%s\n' config/ripgrep/config "$TARGET_HOME/.config/ripgrep/config"
  printf '%s\t%s\n' config/yazi/keymap.toml "$TARGET_HOME/.config/yazi/keymap.toml"
  printf '%s\t%s\n' config/yazi/theme.toml "$TARGET_HOME/.config/yazi/theme.toml"
  printf '%s\t%s\n' config/ghostty/config.ghostty "$TARGET_HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty"

  printf '%s\t%s\n' config/git/config "$TARGET_HOME/.config/macos-bootstrap/git/config"
  printf '%s\t%s\n' config/git/ignore "$TARGET_HOME/.config/macos-bootstrap/git/ignore"
  printf '%s\t%s\n' config/git/commit-template.txt "$TARGET_HOME/.config/macos-bootstrap/git/commit-template.txt"

  printf '%s\t%s\n' config/vscode/settings.json "$TARGET_HOME/Library/Application Support/Code/User/settings.json"
  printf '%s\t%s\n' config/vscode/keybindings.json "$TARGET_HOME/Library/Application Support/Code/User/keybindings.json"
  printf '%s\t%s\n' config/vscode/settings.json "$TARGET_HOME/Library/Application Support/Cursor/User/settings.json"
  printf '%s\t%s\n' config/vscode/keybindings.json "$TARGET_HOME/Library/Application Support/Cursor/User/keybindings.json"
  printf '%s\t%s\n' config/nvim/init.lua "$TARGET_HOME/.config/nvim/init.lua"

  printf '%s\t%s\n' themes/iterm2/macos-bootstrap.json "$TARGET_HOME/Library/Application Support/iTerm2/DynamicProfiles/macos-bootstrap.json"
  printf '%s\t%s\n' themes/btop/macos-bootstrap.theme "$TARGET_HOME/.config/btop/themes/macos-bootstrap.theme"

  printf '%s\t%s\n' ai/rules/CLAUDE.md "$TARGET_HOME/.claude/CLAUDE.md"
  printf '%s\t%s\n' ai/rules/AGENTS.md "$TARGET_HOME/.codex/AGENTS.md"
  printf '%s\t%s\n' ai/cursor/rules/macos-bootstrap.mdc "$TARGET_HOME/.cursor/rules/macos-bootstrap.mdc"
  printf '%s\t%s\n' ai/mcp/README.md "$TARGET_HOME/.config/macos-bootstrap/ai/mcp/README.md"

  printf '%s\t%s\n' ai/skills/macos-bootstrap/SKILL.md "$TARGET_HOME/.claude/skills/macos-bootstrap/SKILL.md"
  printf '%s\t%s\n' ai/skills/frontend-ui/SKILL.md "$TARGET_HOME/.claude/skills/frontend-ui/SKILL.md"
  printf '%s\t%s\n' ai/skills/macos-bootstrap/SKILL.md "$TARGET_HOME/.codex/skills/macos-bootstrap/SKILL.md"
  printf '%s\t%s\n' ai/skills/frontend-ui/SKILL.md "$TARGET_HOME/.codex/skills/frontend-ui/SKILL.md"
  printf '%s\t%s\n' ai/skills/macos-bootstrap/SKILL.md "$TARGET_HOME/.agents/skills/macos-bootstrap/SKILL.md"
  printf '%s\t%s\n' ai/skills/frontend-ui/SKILL.md "$TARGET_HOME/.agents/skills/frontend-ui/SKILL.md"

  printf '%s\t%s\n' templates/frontend/AGENTS.md "$TARGET_HOME/.config/macos-bootstrap/templates/frontend/AGENTS.md"
}

emit_theme_mappings() {
  printf '%s\t%s\n' themes/iterm2/macos-bootstrap.json "$TARGET_HOME/Library/Application Support/iTerm2/DynamicProfiles/macos-bootstrap.json"
  printf '%s\t%s\n' config/ghostty/config.ghostty "$TARGET_HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
  printf '%s\t%s\n' themes/btop/macos-bootstrap.theme "$TARGET_HOME/.config/btop/themes/macos-bootstrap.theme"
  printf '%s\t%s\n' config/btop/btop.conf "$TARGET_HOME/.config/btop/btop.conf"
  printf '%s\t%s\n' config/starship.toml "$TARGET_HOME/.config/starship.toml"
  printf '%s\t%s\n' config/yazi/theme.toml "$TARGET_HOME/.config/yazi/theme.toml"
  printf '%s\t%s\n' config/bat/config "$TARGET_HOME/.config/bat/config"
}

emit_shell_mappings() {
  printf '%s\t%s\n' config/shell.zsh "$TARGET_HOME/.config/macos-bootstrap/shell.zsh"
  printf '%s\t%s\n' config/shell/interactive.zsh "$TARGET_HOME/.config/macos-bootstrap/interactive.zsh"
  printf '%s\t%s\n' config/starship.toml "$TARGET_HOME/.config/starship.toml"
  printf '%s\t%s\n' config/bat/config "$TARGET_HOME/.config/bat/config"
  printf '%s\t%s\n' config/ripgrep/config "$TARGET_HOME/.config/ripgrep/config"
  printf '%s\t%s\n' config/git/config "$TARGET_HOME/.config/macos-bootstrap/git/config"
  printf '%s\t%s\n' config/git/ignore "$TARGET_HOME/.config/macos-bootstrap/git/ignore"
  printf '%s\t%s\n' config/git/commit-template.txt "$TARGET_HOME/.config/macos-bootstrap/git/commit-template.txt"
}

create_backup_run() {
  local stamp
  stamp="$(date '+%Y%m%dT%H%M%S')"
  BACKUP_DIR="$BACKUP_ROOT/$stamp"
  while [[ -e "$BACKUP_DIR" ]]; do
    sleep 1
    stamp="$(date '+%Y%m%dT%H%M%S')"
    BACKUP_DIR="$BACKUP_ROOT/$stamp"
  done
  mkdir -p "$BACKUP_DIR/files" "$HASH_DIR"
  chmod 0700 "$STATE_DIR" "$HASH_DIR" "$BACKUP_ROOT" \
    "$BACKUP_DIR" "$BACKUP_DIR/files"
  MANIFEST="$BACKUP_DIR/manifest.tsv"
  : > "$MANIFEST"
  chmod 0600 "$MANIFEST"
  if [[ -L "$BACKUP_ROOT/latest" ]]; then
    rm -f "$BACKUP_ROOT/latest"
  fi
  printf '%s\n' "$stamp" > "$BACKUP_ROOT/latest"
  chmod 0600 "$BACKUP_ROOT/latest"
}

already_backed_up() {
  local destination="$1"
  [[ -f "$MANIFEST" ]] || return 1
  awk -F '\t' -v destination="$destination" '
    $1 == destination { found = 1 }
    END { exit found ? 0 : 1 }
  ' "$MANIFEST"
}

backup_target() {
  local destination="$1" relative backup_relative key record
  local hash_status="absent" hash_value="-"
  already_backed_up "$destination" && return

  relative="${destination#"$TARGET_HOME"/}"
  backup_relative="files/$relative"
  key="$(sha256_text "$destination")"
  record="$HASH_DIR/$key.sha256"
  if [[ -f "$record" ]]; then
    hash_status="present"
    hash_value="$(cat "$record")"
  fi
  if [[ -f "$destination" || -L "$destination" ]]; then
    mkdir -p "$BACKUP_DIR/$(dirname "$backup_relative")"
    cp -p "$destination" "$BACKUP_DIR/$backup_relative"
    printf '%s\tpresent\t%s\t%s\t%s\n' \
      "$destination" "$backup_relative" "$hash_status" "$hash_value" >> "$MANIFEST"
  else
    printf '%s\tabsent\t-\t%s\t%s\n' \
      "$destination" "$hash_status" "$hash_value" >> "$MANIFEST"
  fi
}

deploy_file() {
  local source="$1" destination="$2"
  local source_hash destination_hash key record previous_hash candidate

  [[ -f "$source" ]] || die "missing source file: $source"
  source_hash="$(sha256_file "$source")"
  key="$(sha256_text "$destination")"
  record="$HASH_DIR/$key.sha256"
  candidate="$destination.macos-bootstrap.new"

  if [[ -L "$destination" ]]; then
    if [[ -L "$candidate" || ( -e "$candidate" && ! -f "$candidate" ) ]]; then
      warn "unsafe candidate path; refusing to write: $candidate"
      CONFLICTS=$((CONFLICTS + 1))
      return
    fi
    mkdir -p "$(dirname "$candidate")"
    backup_target "$candidate"
    cp "$source" "$candidate"
    warn "refusing to replace symlink: $destination; candidate: $candidate"
    CONFLICTS=$((CONFLICTS + 1))
    return
  fi

  if [[ -e "$destination" && ! -f "$destination" ]]; then
    if [[ -L "$candidate" || ( -e "$candidate" && ! -f "$candidate" ) ]]; then
      warn "unsafe candidate path; refusing to write: $candidate"
      CONFLICTS=$((CONFLICTS + 1))
      return
    fi
    mkdir -p "$(dirname "$candidate")"
    backup_target "$candidate"
    cp "$source" "$candidate"
    warn "refusing to replace non-file destination: $destination; candidate: $candidate"
    CONFLICTS=$((CONFLICTS + 1))
    return
  fi

  if [[ ! -e "$destination" ]]; then
    backup_target "$destination"
    backup_target "$candidate"
    mkdir -p "$(dirname "$destination")"
    cp -p "$source" "$destination"
    printf '%s\n' "$source_hash" > "$record"
    CHANGES=$((CHANGES + 1))
    log "created $destination"
    return
  fi

  if cmp -s "$source" "$destination"; then
    if [[ ! -f "$record" ]]; then
      backup_target "$destination"
      backup_target "$candidate"
    fi
    printf '%s\n' "$source_hash" > "$record"
    log "unchanged $destination"
    return
  fi

  previous_hash=""
  [[ -f "$record" ]] && previous_hash="$(cat "$record")"
  destination_hash="$(sha256_file "$destination")"
  if [[ -n "$previous_hash" && "$destination_hash" == "$previous_hash" ]]; then
    backup_target "$destination"
    cp -p "$source" "$destination"
    printf '%s\n' "$source_hash" > "$record"
    CHANGES=$((CHANGES + 1))
    log "updated $destination"
    return
  fi

  if [[ -L "$candidate" || ( -e "$candidate" && ! -f "$candidate" ) ]]; then
    warn "unsafe candidate path; refusing to write: $candidate"
    CONFLICTS=$((CONFLICTS + 1))
    return
  fi
  mkdir -p "$(dirname "$candidate")"
  backup_target "$candidate"
  cp -p "$source" "$candidate"
  warn "local file differs; preserved $destination and wrote $candidate"
  CONFLICTS=$((CONFLICTS + 1))
}

configure_git_include() {
  local managed_config="$TARGET_HOME/.config/macos-bootstrap/git/config"
  local current
  if [[ -L "$TARGET_HOME/.gitconfig" ]]; then
    warn "refusing to modify symlink: $TARGET_HOME/.gitconfig"
    CONFLICTS=$((CONFLICTS + 1))
    return
  fi
  current="$(git_global --get-all include.path 2>/dev/null || true)"
  if printf '%s\n' "$current" | grep -Fxq "$managed_config"; then
    log "Git include already configured"
    return
  fi
  backup_target "$TARGET_HOME/.gitconfig"
  mkdir -p "$(dirname "$TARGET_HOME/.gitconfig")"
  git_global --add include.path "$managed_config"
  CHANGES=$((CHANGES + 1))
  log "added Git include without changing user identity or credentials"
}

deploy_mappings() {
  local source_relative destination
  while IFS=$'\t' read -r source_relative destination; do
    deploy_file "$ROOT/$source_relative" "$destination"
  done
}

validate_directory_path() {
  local directory="$1" relative current component
  local -a components

  [[ "$directory" == "$TARGET_HOME" || "$directory" == "$TARGET_HOME/"* ]] ||
    die "destination directory escapes Home: $directory"
  [[ ! -L "$TARGET_HOME" ]] || die "refusing symlinked Home: $TARGET_HOME"
  [[ -d "$TARGET_HOME" ]] || die "Home is not a directory: $TARGET_HOME"
  [[ "$directory" == "$TARGET_HOME" ]] && return

  relative="${directory#"$TARGET_HOME"/}"
  current="$TARGET_HOME"
  IFS='/' read -r -a components <<< "$relative"
  for component in "${components[@]}"; do
    [[ -n "$component" ]] || continue
    current="$current/$component"
    [[ ! -L "$current" ]] ||
      die "refusing symlinked destination directory: $current"
    [[ ! -e "$current" || -d "$current" ]] ||
      die "destination parent is not a directory: $current"
  done
}

validate_shell_destinations() {
  local source_relative destination candidate

  validate_directory_path "$BACKUP_ROOT"
  validate_directory_path "$HASH_DIR"
  while IFS=$'\t' read -r source_relative destination; do
    candidate="$destination.macos-bootstrap.new"
    validate_directory_path "$(dirname "$destination")"
    [[ ! -L "$destination" ]] ||
      die "refusing symlinked destination: $destination"
    [[ ! -e "$destination" || -f "$destination" ]] ||
      die "destination is not a file: $destination"
    [[ ! -L "$candidate" ]] ||
      die "refusing symlinked conflict candidate: $candidate"
    [[ ! -e "$candidate" || -f "$candidate" ]] ||
      die "conflict candidate is not a file: $candidate"
  done < <(emit_shell_mappings)

  validate_directory_path "$(dirname "$ZSHRC")"
  validate_directory_path "$(dirname "$TARGET_HOME/.gitconfig")"
  [[ ! -L "$TARGET_HOME/.gitconfig" ]] ||
    die "refusing symlinked destination: $TARGET_HOME/.gitconfig"
  [[ ! -e "$TARGET_HOME/.gitconfig" || -f "$TARGET_HOME/.gitconfig" ]] ||
    die "destination is not a file: $TARGET_HOME/.gitconfig"
}

zshrc_marker_block_is_valid() {
  local begin_count end_count
  [[ -f "$ZSHRC" ]] || return 1
  begin_count="$(grep -cxF "$BEGIN_MARKER" "$ZSHRC" 2>/dev/null || true)"
  end_count="$(grep -cxF "$END_MARKER" "$ZSHRC" 2>/dev/null || true)"
  [[ "$begin_count" == "1" && "$end_count" == "1" ]] || return 1
  awk -v begin="$BEGIN_MARKER" -v end="$END_MARKER" '
    BEGIN       { state = 0; valid = 1 }
    $0 == begin {
      if (state != 0) valid = 0
      state = 1
      next
    }
    $0 == end {
      if (state != 1) valid = 0
      state = 2
      next
    }
    END         { exit !(valid && state == 2) }
  ' "$ZSHRC"
}

validate_zshrc_for_update() {
  local begin_count end_count
  if [[ -L "$ZSHRC" ]]; then
    die "refusing to modify symlink: $ZSHRC"
  fi
  if [[ -e "$ZSHRC" && ! -f "$ZSHRC" ]]; then
    die "refusing to modify non-file destination: $ZSHRC"
  fi
  begin_count="$(grep -cxF "$BEGIN_MARKER" "$ZSHRC" 2>/dev/null || true)"
  end_count="$(grep -cxF "$END_MARKER" "$ZSHRC" 2>/dev/null || true)"
  [[ "$begin_count" == "0" && "$end_count" == "0" ]] && return
  zshrc_marker_block_is_valid ||
    die "refusing to edit malformed marker block in $ZSHRC"
}

update_zshrc() {
  local temp_file managed_lines
  validate_zshrc_for_update

  if zshrc_marker_block_is_valid; then
    managed_lines="$(
      awk -v begin="$BEGIN_MARKER" -v end="$END_MARKER" '
        $0 == begin { managed = 1; next }
        $0 == end   { managed = 0; next }
        managed     { print }
      ' "$ZSHRC"
    )"
    if [[ "$managed_lines" == "$MANAGED_SOURCE" ]]; then
      log "unchanged managed shell block in $ZSHRC"
      return
    fi
  fi

  backup_target "$ZSHRC"
  mkdir -p "$(dirname "$ZSHRC")"
  temp_file="$(mktemp "$(dirname "$ZSHRC")/.zshrc.macos-bootstrap.XXXXXX")"
  trap 'rm -f "$temp_file"' RETURN
  if [[ -f "$ZSHRC" ]]; then
    awk -v begin="$BEGIN_MARKER" -v end="$END_MARKER" '
      $0 == begin { managed = 1; next }
      $0 == end   { managed = 0; next }
      !managed    { print }
    ' "$ZSHRC" > "$temp_file"
  fi
  {
    printf '\n%s\n' "$BEGIN_MARKER"
    printf '%s\n' "$MANAGED_SOURCE"
    printf '%s\n' "$END_MARKER"
  } >> "$temp_file"
  if [[ -f "$ZSHRC" ]]; then
    chmod --reference="$ZSHRC" "$temp_file" 2>/dev/null || chmod 0600 "$temp_file"
  else
    chmod 0600 "$temp_file"
  fi
  mv "$temp_file" "$ZSHRC"
  trap - RETURN
  CHANGES=$((CHANGES + 1))
  log "updated managed shell block in $ZSHRC"
}

cmd_shell_plan() {
  local source_relative destination
  cat <<EOF
Shell-only plan (read-only)
  Repository: $ROOT
  Home:       $TARGET_HOME

  Enables:
    Homebrew/mise shell environment, fzf, zoxide, direnv, eza aliases,
    Starship, Zsh completions/autosuggestions/syntax highlighting,
    Git Delta pager, Bat and ripgrep terminal integration

  Safety:
    installs and upgrades: none
    editors, AI/MCP and macOS defaults: untouched
    Git identity, credentials and signing: preserved
    local modifications: preserved with .macos-bootstrap.new candidates
    backups: private mode-0700 directories under $BACKUP_ROOT

Destinations:
EOF
  while IFS=$'\t' read -r source_relative destination; do
    printf '  %-42s -> %s\n' "$source_relative" "$destination"
  done < <(emit_shell_mappings)
  printf '  %-42s -> %s\n' ".zshrc" "$ZSHRC (managed source block)"
  printf '  %-42s -> %s\n' ".gitconfig" \
    "$TARGET_HOME/.config/macos-bootstrap/git/config (include only)"
}

check_shell_tools() {
  local failures=0 command_name brew_prefix plugin_file
  [[ "${MACOS_BOOTSTRAP_TEST_MODE:-0}" == "1" ]] && return

  printf '%s\n' "Shell tools"
  for command_name in bat delta direnv eza fd fzf mise rg starship yq zoxide; do
    if command -v "$command_name" >/dev/null 2>&1; then
      printf '  OK    %-12s %s\n' "$command_name" "$(command -v "$command_name")"
    else
      printf '  MISS  %s\n' "$command_name"
      failures=$((failures + 1))
    fi
  done

  brew_prefix="$(brew --prefix 2>/dev/null || true)"
  [[ -n "$brew_prefix" ]] || {
    printf '%s\n' "  MISS  Homebrew prefix"
    return 1
  }
  for plugin_file in \
    "$brew_prefix/share/zsh-autosuggestions/zsh-autosuggestions.zsh" \
    "$brew_prefix/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
  do
    if [[ -r "$plugin_file" ]]; then
      printf '  OK    %s\n' "$plugin_file"
    else
      printf '  MISS  %s\n' "$plugin_file"
      failures=$((failures + 1))
    fi
  done
  if [[ -d "$brew_prefix/share/zsh-completions" ]]; then
    printf '  OK    %s\n' "$brew_prefix/share/zsh-completions"
  else
    printf '  MISS  %s\n' "$brew_prefix/share/zsh-completions"
    failures=$((failures + 1))
  fi
  return "$failures"
}

cmd_shell_check() {
  local failures=0 source_relative destination managed_config includes
  local managed_lines
  check_shell_tools || failures=$((failures + 1))

  printf '%s\n' "Shell configuration"
  while IFS=$'\t' read -r source_relative destination; do
    check_file "$ROOT/$source_relative" "$destination" ||
      failures=$((failures + 1))
  done < <(emit_shell_mappings)

  managed_lines=""
  if zshrc_marker_block_is_valid; then
    managed_lines="$(
      awk -v begin="$BEGIN_MARKER" -v end="$END_MARKER" '
        $0 == begin { managed = 1; next }
        $0 == end   { managed = 0; next }
        managed     { print }
      ' "$ZSHRC"
    )"
  fi
  if [[ "$managed_lines" == "$MANAGED_SOURCE" ]]; then
    printf '  OK    managed shell block in %s\n' "$ZSHRC"
  else
    printf '  MISS  complete managed shell block in %s\n' "$ZSHRC"
    failures=$((failures + 1))
  fi

  managed_config="$TARGET_HOME/.config/macos-bootstrap/git/config"
  includes="$(git_global --get-all include.path 2>/dev/null || true)"
  if printf '%s\n' "$includes" | grep -Fxq "$managed_config"; then
    printf '  OK    Git include %s\n' "$managed_config"
  else
    printf '  MISS  Git include %s\n' "$managed_config"
    failures=$((failures + 1))
  fi

  if [[ "$failures" -gt 0 ]]; then
    die "$failures shell check group(s) failed"
  fi
  log "shell-only checks passed; LOCAL entries are preserved machine-specific edits"
}

cmd_shell() {
  parse_yes "$@"
  cmd_shell_plan
  validate_shell_destinations
  validate_zshrc_for_update
  check_shell_tools || die "required shell tools are missing; no changes made"
  confirm "Enable only this shell and terminal Git configuration?" ||
    die "no changes made"

  create_backup_run
  printf '%s\n' none > "$BACKUP_DIR/bootstrap-backup"
  chmod 0600 "$BACKUP_DIR/bootstrap-backup"
  deploy_mappings < <(emit_shell_mappings)
  configure_git_include
  update_zshrc
  log "shell-only configuration complete: $CHANGES changes, $CONFLICTS conflicts"
  log "backup: $BACKUP_DIR"
  if [[ "$CONFLICTS" -gt 0 ]]; then
    warn "review *.macos-bootstrap.new files and merge them manually"
  fi
  cmd_shell_check
}

cmd_plan() {
  local source_relative destination
  cat <<EOF
Complete workstation plan (read-only)
  Repository: $ROOT
  Home:       $TARGET_HOME

  Packages:
    Homebrew core CLI tools, VS Code, Cursor, Neovim, iTerm2, Ghostty,
    Claude Code, Codex CLI, fonts and terminal utilities
    mise runtimes plus codegraph, agently-cli, mcporter and browser MCPs

  Configuration:
    copied Git aliases/template/ignore, VS Code and Cursor settings/extensions,
    Neovim plugins pinned by commit, terminal and CLI themes,
    Claude/Codex/Cursor rules and three-agent skill copies

  macOS:
    Finder developer defaults and VS Code file associations

  Safety:
    no symlinks, no secret copying, no Homebrew cleanup
    locally modified destinations are preserved and receive a .macos-bootstrap.new file

Destinations:
EOF
  while IFS=$'\t' read -r source_relative destination; do
    printf '  %-42s -> %s\n' "$source_relative" "$destination"
  done < <(emit_mappings)
  "$ROOT/bin/configure-macos.sh" plan
}

cmd_init() {
  local mode="${1:-init}"
  shift || true
  parse_yes "$@"
  cmd_plan
  confirm "Install packages and deploy this complete profile?" ||
    die "no changes made"

  "$ROOT/bin/bootstrap" apply --yes
  create_backup_run
  if [[ -f "$TARGET_HOME/.local/state/macos-bootstrap/backups/latest" ]]; then
    cp "$TARGET_HOME/.local/state/macos-bootstrap/backups/latest" \
      "$BACKUP_DIR/bootstrap-backup"
  fi
  deploy_mappings < <(emit_mappings)
  configure_git_include

  backup_target "$TARGET_HOME/.claude.json"
  backup_target "$TARGET_HOME/.claude/settings.json"
  backup_target "$TARGET_HOME/.codex/config.toml"
  backup_target "$TARGET_HOME/.cursor/mcp.json"
  backup_target "$TARGET_HOME/.grok/config.toml"
  backup_target "$TARGET_HOME/Library/Application Support/Claude/claude_desktop_config.json"

  "$ROOT/bin/install-editors.sh"
  "$ROOT/bin/install-ai-cli.sh" --yes
  "$ROOT/bin/configure-macos.sh" apply

  log "$mode complete: $CHANGES file/config changes, $CONFLICTS conflicts"
  log "backup: $BACKUP_DIR"
  if [[ "$CONFLICTS" -gt 0 ]]; then
    warn "review *.macos-bootstrap.new files and merge them manually"
  fi
}

cmd_sync() {
  parse_yes "$@"
  [[ -f "$TARGET_HOME/.config/macos-bootstrap/shell.zsh" ]] ||
    die "sync requires an existing deployment; run init first"
  grep -qF '# >>> macos-bootstrap >>>' "$TARGET_HOME/.zshrc" 2>/dev/null ||
    die "managed shell marker missing; run init first"
  confirm "Copy reviewed configuration without installing packages?" ||
    die "no changes made"
  create_backup_run
  printf '%s\n' none > "$BACKUP_DIR/bootstrap-backup"
  deploy_mappings < <(emit_mappings)
  configure_git_include
  log "configuration sync complete: $CHANGES changes, $CONFLICTS conflicts"
  log "backup: $BACKUP_DIR"
  if [[ "$CONFLICTS" -gt 0 ]]; then
    warn "review *.macos-bootstrap.new files and merge them manually"
  fi
}

cmd_themes() {
  parse_yes "$@"
  confirm "Deploy iTerm2, Ghostty, btop, Starship, Yazi and Bat themes?" ||
    die "no changes made"
  create_backup_run
  printf '%s\n' none > "$BACKUP_DIR/bootstrap-backup"
  deploy_mappings < <(emit_theme_mappings)
  log "theme deployment complete: $CHANGES changes, $CONFLICTS conflicts"
}

check_file() {
  local source="$1" destination="$2"
  if [[ -L "$destination" ]]; then
    printf '  FAIL  symlink %s\n' "$destination"
    return 1
  elif [[ ! -f "$destination" ]]; then
    printf '  MISS  %s\n' "$destination"
    return 1
  elif cmp -s "$source" "$destination"; then
    printf '  OK    %s\n' "$destination"
  else
    printf '  LOCAL %s\n' "$destination"
  fi
}

cmd_check() {
  local failures=0 source_relative destination managed_config includes
  "$ROOT/bin/bootstrap" doctor || failures=$((failures + 1))
  if [[ "${MACOS_BOOTSTRAP_TEST_MODE:-0}" != "1" ]]; then
    "$ROOT/bin/check-ai-mcp.sh" || failures=$((failures + 1))
  fi

  printf '%s\n' "Copied configuration"
  while IFS=$'\t' read -r source_relative destination; do
    check_file "$ROOT/$source_relative" "$destination" ||
      failures=$((failures + 1))
  done < <(emit_mappings)

  managed_config="$TARGET_HOME/.config/macos-bootstrap/git/config"
  includes="$(git_global --get-all include.path 2>/dev/null || true)"
  if printf '%s\n' "$includes" | grep -Fxq "$managed_config"; then
    printf '  OK    Git include %s\n' "$managed_config"
  else
    printf '  MISS  Git include %s\n' "$managed_config"
    failures=$((failures + 1))
  fi

  "$ROOT/bin/configure-macos.sh" check || failures=$((failures + 1))
  if [[ "$failures" -gt 0 ]]; then
    die "$failures check group(s) failed"
  fi
  log "all checks passed; LOCAL entries are preserved machine-specific edits"
}

cmd_backups() {
  local backup
  if [[ ! -d "$BACKUP_ROOT" ]]; then
    log "no full deployment backups yet"
    return
  fi
  for backup in "$BACKUP_ROOT"/[0-9]*; do
    [[ -d "$backup" ]] || continue
    basename "$backup"
  done | sort
}

cmd_restore() {
  local name="${1:-}" backup destination status backup_relative bootstrap_backup
  local hash_status hash_value key record
  [[ -n "$name" ]] || die "restore requires latest or a timestamp"
  shift
  parse_yes "$@"
  if [[ "$name" == "latest" ]]; then
    if [[ -L "$BACKUP_ROOT/latest" ]]; then
      name="$(basename "$(readlink "$BACKUP_ROOT/latest")")"
    elif [[ -f "$BACKUP_ROOT/latest" ]]; then
      name="$(cat "$BACKUP_ROOT/latest")"
    else
      die "latest backup pointer not found"
    fi
  fi
  [[ "$name" != */* && "$name" != *..* ]] || die "invalid backup name"
  backup="$BACKUP_ROOT/$name"
  [[ -d "$backup" ]] || die "backup not found: $backup"
  backup="$(cd "$backup" && pwd)"
  [[ -f "$backup/manifest.tsv" ]] || die "backup manifest missing"
  confirm "Restore copied configuration from $backup?" || die "restore cancelled"

  while IFS=$'\t' read -r \
    destination status backup_relative hash_status hash_value
  do
    [[ "$destination" == "$TARGET_HOME/"* ]] ||
      die "backup manifest destination escapes Home: $destination"
    case "$status" in
      present)
        [[ "$backup_relative" != /* && "$backup_relative" != *..* ]] ||
          die "invalid backup-relative path: $backup_relative"
        mkdir -p "$(dirname "$destination")"
        [[ ! -e "$destination" || -f "$destination" || -L "$destination" ]] ||
          die "restore destination is not a file: $destination"
        if [[ -L "$destination" ]]; then
          rm -f "$destination"
        fi
        cp -p "$backup/$backup_relative" "$destination"
        ;;
      absent)
        rm -f "$destination"
        ;;
      *) die "invalid backup manifest status: $status" ;;
    esac

    key="$(sha256_text "$destination")"
    record="$HASH_DIR/$key.sha256"
    if [[ "$hash_status" == "present" && -n "$hash_value" && "$hash_value" != "-" ]]; then
      mkdir -p "$HASH_DIR"
      printf '%s\n' "$hash_value" > "$record"
    else
      rm -f "$record"
    fi
  done < "$backup/manifest.tsv"

  if [[ -f "$backup/bootstrap-backup" ]]; then
    bootstrap_backup="$(cat "$backup/bootstrap-backup")"
  else
    bootstrap_backup="latest"
    warn "legacy deployment backup has no bootstrap link; restoring latest shell backup"
  fi
  if [[ "$bootstrap_backup" != "none" ]]; then
    "$ROOT/bin/bootstrap" restore "$bootstrap_backup" --yes
  fi
  log "configuration restored; packages and macOS defaults were not removed"
}

command_name="${1:-plan}"
if [[ "$#" -gt 0 ]]; then
  shift
fi

case "$command_name" in
  plan) cmd_plan ;;
  init) cmd_init init "$@" ;;
  update) cmd_init update "$@" ;;
  shell) cmd_shell "$@" ;;
  shell-check) cmd_shell_check ;;
  sync) cmd_sync "$@" ;;
  themes) cmd_themes "$@" ;;
  check) cmd_check ;;
  backups) cmd_backups ;;
  restore) cmd_restore "$@" ;;
  help|-h|--help) usage ;;
  *) usage; die "unknown command: $command_name" ;;
esac
