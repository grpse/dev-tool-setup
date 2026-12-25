#!/usr/bin/env bash
# Install Superlogical Rex and Starship.
set -euo pipefail

if [ "${EUID:-$(id -u)}" -eq 0 ]; then
  echo "Run ./install.sh as your desktop user, without sudo." >&2
  exit 1
fi

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
BACKUP=~/.config/dev-setup-backup/$(date +%Y%m%d-%H%M%S)

# write <target> : stdin -> target, backing up an existing real file first
write() {
  local backup_file tmp
  mkdir -p "$(dirname "$1")"
  tmp=$(mktemp)
  cat > "$tmp"
  if [ -f "$1" ] && cmp -s "$tmp" "$1"; then
    rm "$tmp"
    echo "unchanged $1"
    return
  fi
  if [ -e "$1" ] || [ -L "$1" ]; then
    mkdir -p "$BACKUP"
    backup_file="$BACKUP/$(echo "${1#$HOME/}" | tr / _)"
    # A startup file can be updated several times during one run.
    if [ -L "$1" ]; then
      cp -P "$1" "$backup_file"
      rm "$1"
    else
      cp "$1" "$backup_file"
    fi
  fi
  cat "$tmp" > "$1"
  rm "$tmp"
  echo "wrote $1"
}

ROOT=${XDG_CONFIG_HOME:-$HOME/.config}
export PATH="$HOME/.local/bin:$PATH"
install_mac_rex() (
  set -e
  tmp=$(mktemp -d)
  trap 'if [ -d "$tmp/mount/Rex.app" ]; then hdiutil detach "$tmp/mount"; fi; rm -f "$tmp/rex.dmg"; rmdir "$tmp" || true' EXIT
  curl -fsSL https://blob.superlogical.com/download/rex-app/stable/latest.dmg -o "$tmp/rex.dmg"
  hdiutil attach -readonly -nobrowse -mountpoint "$tmp/mount" "$tmp/rex.dmg"
  spctl --assess --type execute "$tmp/mount/Rex.app"
  mkdir -p "$HOME/Applications"
  ditto "$tmp/mount/Rex.app" "$HOME/Applications/Rex.app"
)

case $(uname -s) in
  Darwin)
    for prefix in /opt/homebrew /usr/local; do
      if [ -x "$prefix/bin/brew" ]; then export PATH="$prefix/bin:$PATH"; break; fi
    done
    app="$HOME/Applications/Rex.app"
    if [ ! -d "$app" ] && [ -d /Applications/Rex.app ]; then app=/Applications/Rex.app; fi
    if [ ! -d "$app" ]; then install_mac_rex; fi
    cli="$app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
    if ! command -v starship >/dev/null; then brew install starship; fi
    ;;
  Linux)
    if ! command -v rex >/dev/null; then
      curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh -s -- --user
    fi
    cli=rex
    if ! command -v starship >/dev/null; then
      mkdir -p "$HOME/.local/bin"
      curl -fsSL https://starship.rs/install.sh | sh -s -- -y -b "$HOME/.local/bin"
    fi
    ;;
  *) echo "Rex setup supports macOS and Linux." >&2; exit 1 ;;
esac
"$cli" config check "$SCRIPT_DIR/init.lua" >/dev/null
command -v starship >/dev/null
write "$ROOT/rex/init.lua" < "$SCRIPT_DIR/init.lua"
if [ "$(uname -s)" = Darwin ]; then
  # Rex stores sidebar orientation and position separately from init.lua.
  defaults write com.superlogical.rex Workspace.sidebarPosition -string left
  defaults write com.superlogical.rex Workspace.tabStyle -string vertical
fi
write "$ROOT/starship.toml" < "$SCRIPT_DIR/starship.toml"

# Preserve unrelated shell settings and remove only previous managed hooks.
shell_name=${SHELL:-/bin/bash}
shell_name=${shell_name##*/}
case "$shell_name" in
  zsh) rc="${ZDOTDIR:-$HOME}/.zshrc"
       write "$ROOT/rex/selection.zsh" < "$SCRIPT_DIR/selection.zsh" ;;
  bash) rc="$HOME/.bashrc" ;;
  fish) rc="$ROOT/fish/config.fish" ;;
  *) echo "Configure Starship manually for $shell_name." >&2; exit 1 ;;
esac
update_rc() {
  local file=$1 tmp
  tmp=$(mktemp)
  if [ -f "$file" ]; then
    sed -e '/# dev-setup path$/d' -e '/^source ".*\/rex\/selection.zsh"$/d' \
        -e '/^# dev-setup: begin Bash startup$/,/^# dev-setup: end Bash startup$/d' \
        -e '/^# dev-setup: finish interactive shell startup$/d' \
        -e '/^# dev-setup: herdr tab names$/d' \
        -e '/^source ~\/.config\/herdr\/[a-z]*\.bash$/d' \
        -e '/^if \[\[ \$- == \*i\* && ${BLE_VERSION:-} \]\]; then ble-attach; fi$/d' \
        -e '/^# dev-setup: Starship$/d' \
        -e '/^eval "$(starship init [a-z]*)"$/d' \
        -e '/^starship init fish | source$/d' "$file" > "$tmp"
  fi
  if [ "$file" = "$rc" ]; then
    if [ -s "$tmp" ] && [ -n "$(tail -c 1 "$tmp")" ]; then echo >> "$tmp"; fi
    echo '# dev-setup: Starship' >> "$tmp"
    if [ "$shell_name" = zsh ]; then
      echo 'source "${XDG_CONFIG_HOME:-$HOME/.config}/rex/selection.zsh"' >> "$tmp"
    fi
    starship_dir=$(dirname "$(command -v starship)")
    if [ "$shell_name" = fish ]; then
      printf 'fish_add_path --path "%s" # dev-setup path\n' "$starship_dir" >> "$tmp"
      echo 'starship init fish | source' >> "$tmp"
    else
      printf 'export PATH="%s:$PATH" # dev-setup path\n' "$starship_dir" >> "$tmp"
      printf 'eval "$(starship init %s)"\n' "$shell_name" >> "$tmp"
    fi
  fi
  write "$file" < "$tmp"
  rm "$tmp"
}
if [ "$rc" != "$HOME/.bashrc" ] && grep -q '^# dev-setup: begin Bash startup' "$HOME/.bashrc" 2>/dev/null; then
  update_rc "$HOME/.bashrc"
fi
update_rc "$rc"
if [ "$shell_name" = bash ]; then
  profile="$HOME/.bash_profile"
  for candidate in "$profile" "$HOME/.bash_login" "$HOME/.profile"; do
    if [ -f "$candidate" ]; then profile=$candidate; break; fi
  done
  if ! grep -q '\.bashrc' "$profile" 2>/dev/null; then
    { if [ -f "$profile" ]; then cat "$profile"; fi
      printf '\nif [ -n "${BASH_VERSION:-}" ]; then . "$HOME/.bashrc"; fi\n'
    } | write "$profile"
  fi
fi
echo "Rex and Starship configured. Open a new session."
