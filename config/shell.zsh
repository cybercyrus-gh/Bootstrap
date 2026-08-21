# Managed by macos-bootstrap. Keep personal aliases and application setup in
# ~/.zshrc outside the macos-bootstrap marker block.

if [[ "${MACOS_BOOTSTRAP_PROFILE:-0}" == "1" ]]; then
  zmodload zsh/zprof
fi

typeset -U path PATH
path=("$HOME/.local/bin" $path)
export RIPGREP_CONFIG_PATH="$HOME/.config/ripgrep/config"

if (( ! $+commands[brew] )) && [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif (( ! $+commands[brew] )) && [[ -x /usr/local/bin/brew ]]; then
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
