#!/usr/bin/env bash
# Sheesh Desktop — one-command installer (Arch Linux / CachyOS)
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh)
#
# Downloads (or updates) the repo into ~/.local/share/sheesh-desktop and runs install.sh.
# Any options are passed to install.sh, e.g.  ... setup.sh) --yes
set -euo pipefail

REPO_URL="https://github.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell"
DIR="${XDG_DATA_HOME:-$HOME/.local/share}/sheesh-desktop"

[ "$(id -u)" -eq 0 ] && { echo "Run as your normal user, not root (sudo is used where needed)." >&2; exit 1; }
command -v pacman >/dev/null || { echo "Sheesh Desktop is for Arch Linux / CachyOS (pacman)." >&2; exit 1; }

printf '\e[1;35m%s\e[0m\n' "  ▄▄ Sheesh Desktop ▄▄  Hyprland + Quickshell"

command -v git >/dev/null || sudo pacman -S --needed --noconfirm git

if [ -d "$DIR/.git" ]; then
    echo ":: Updating $DIR"
    git -C "$DIR" fetch --depth 1 origin main
    git -C "$DIR" reset --hard origin/main
else
    echo ":: Downloading into $DIR"
    rm -rf "$DIR"; mkdir -p "$(dirname "$DIR")"
    git clone --depth 1 "$REPO_URL" "$DIR"
fi

# stdin may be a pipe (curl | bash): give the installer the real terminal for its questions
if [ -r /dev/tty ]; then
    exec bash "$DIR/install.sh" "$@" </dev/tty
else
    exec bash "$DIR/install.sh" --yes "$@"
fi
