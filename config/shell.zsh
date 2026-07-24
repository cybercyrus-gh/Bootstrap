# Managed by macos-bootstrap. Keep personal aliases and application setup in
# ~/.zshrc outside the macos-bootstrap marker block.

typeset -U path PATH
path=("$HOME/.local/bin" $path)

if [[ -x /opt/homebrew/bin/mise ]]; then
  eval "$(/opt/homebrew/bin/mise activate zsh)"
elif command -v mise >/dev/null 2>&1; then
  eval "$(mise activate zsh)"
fi

