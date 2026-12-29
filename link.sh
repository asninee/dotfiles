#!/bin/sh
# Symlink every tracked config into place. Safe to re-run.
set -e
repo="$(cd "$(dirname "$0")" && pwd)"
ghostty="$HOME/Library/Application Support/com.mitchellh.ghostty"

link() {
  mkdir -p "$(dirname "$2")"
  ln -sfn "$repo/$1" "$2"
  echo "$2 -> $1"
}

# Profile selection is Pi-only. A general relink must not replace a custom install.
case "$*" in
  '--pi-profile copilot-astra') exec sh "$repo/pi/install-astra.sh" ;;
  '--pi-profile opencode-go')
    d=${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}
    if [ -e "$d" ]; then echo "Use a fresh directory: $d" >&2; exit 1; fi
    link pi/settings.json "$d/settings.json"
    link pi/pi-prune.json "$d/pi-prune.json"
    exit 0 ;;
  '') ;;
  *) echo 'Usage: link.sh [--pi-profile copilot-astra|opencode-go]' >&2; exit 2 ;;
esac

link fish/config.fish            "$HOME/.config/fish/config.fish"
link fish/conf.d/00-settings.fish "$HOME/.config/fish/conf.d/00-settings.fish"
link fish/functions/sd.fish      "$HOME/.config/fish/functions/sd.fish"
link fish/functions/search.fish  "$HOME/.config/fish/functions/search.fish"
link fish/fish_plugins           "$HOME/.config/fish/fish_plugins"
link zed/settings.json           "$HOME/.config/zed/settings.json"
link ghostty/config              "$ghostty/config"
link mise/config.toml            "$HOME/.config/mise/config.toml"
link git/gitconfig               "$HOME/.gitconfig"
link git/gitignore_global        "$HOME/.gitignore_global"
link git/gitmessage              "$HOME/.gitmessage"
if [ ! -e "$HOME/.pi/agent/settings.json" ] && [ ! -e "$HOME/.pi/agent/pi-prune.json" ]; then
  link pi/settings.json "$HOME/.pi/agent/settings.json"
  link pi/pi-prune.json "$HOME/.pi/agent/pi-prune.json"
fi
link Brewfile                    "$HOME/Brewfile"
