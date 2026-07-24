# Managed by macos-bootstrap. Keep personal aliases and application setup in
# ~/.zshrc outside the macos-bootstrap marker block.

typeset -U path PATH
path=("$HOME/.local/bin" $path)

if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

if [[ -x /opt/homebrew/bin/mise ]]; then
  eval "$(/opt/homebrew/bin/mise activate zsh)"
elif [[ -x /usr/local/bin/mise ]]; then
  eval "$(/usr/local/bin/mise activate zsh)"
elif command -v mise >/dev/null 2>&1; then
  eval "$(mise activate zsh)"
fi

[[ -r "$HOME/.config/macos-bootstrap/interactive.zsh" ]] &&
  source "$HOME/.config/macos-bootstrap/interactive.zsh"
