#!/usr/bin/env bash
# Sheesh Desktop — Hyprland + Quickshell (illogical-impulse based) dotfiles installer
# for Arch Linux / CachyOS.
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh)
# or, from a clone:  ./install.sh
#
# Options:
#   --skip-deps      don't install packages (only copy configs)
#   --no-plugins     don't set up Hyprland plugins
#   --yes            don't ask questions (assume defaults)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKIP_DEPS=0; NO_PLUGINS=0; YES=0
for a in "$@"; do
    case "$a" in
        --skip-deps) SKIP_DEPS=1 ;;
        --no-plugins) NO_PLUGINS=1 ;;
        --yes|-y) YES=1 ;;
        -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
        *) echo "Unknown option: $a" >&2; exit 1 ;;
    esac
done

c_info() { printf '\e[1;34m::\e[0m %s\n' "$*"; }
c_ok()   { printf '\e[1;32m✓\e[0m %s\n' "$*"; }
c_warn() { printf '\e[1;33m!\e[0m %s\n' "$*"; }
ask() { # ask "question" default(y/n)
    local d=${2:-y} r
    [ $YES -eq 1 ] && { [ "$d" = y ]; return; }
    read -r -p "$1 [$([ "$d" = y ] && echo Y/n || echo y/N)] " r
    r=${r:-$d}; [[ $r =~ ^[Yy] ]]
}

[ "$(id -u)" -eq 0 ] && { echo "Run as your normal user, not root." >&2; exit 1; }
command -v pacman >/dev/null || { echo "This installer is for Arch Linux / CachyOS (pacman)." >&2; exit 1; }

XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}
XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
XDG_STATE_HOME=${XDG_STATE_HOME:-$HOME/.local/state}

# ── 1. Packages ──────────────────────────────────────────────────────────
pkglist() { grep -vE '^\s*(#|$)' "$1" | awk '{print $1}'; }

if [ $SKIP_DEPS -eq 0 ]; then
    c_info "Installing packages from the official repos"
    sudo pacman -Syu --needed $( [ $YES -eq 1 ] && echo --noconfirm ) $(pkglist "$REPO/packages/repo.txt")

    AUR=""
    for h in paru yay; do command -v $h >/dev/null && { AUR=$h; break; }; done
    if [ -z "$AUR" ]; then
        c_info "No AUR helper found — installing yay-bin"
        sudo pacman -S --needed --noconfirm base-devel git
        tmp=$(mktemp -d)
        git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
        (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
        rm -rf "$tmp"
        AUR=yay
    fi
    c_info "Installing AUR packages with $AUR"
    $AUR -S --needed $( [ $YES -eq 1 ] && echo --noconfirm ) $(pkglist "$REPO/packages/aur.txt")

    # Python env used by the shell's colour / image scripts
    c_info "Setting up the Python virtual environment"
    VENV="$XDG_STATE_HOME/quickshell/.venv"
    mkdir -p "$(dirname "$VENV")"
    [ -d "$VENV" ] || uv venv --prompt .venv "$VENV" -p 3.12
    VIRTUAL_ENV="$VENV" uv pip install --python "$VENV/bin/python" -r "$REPO/packages/requirements.txt"

    # Google Sans Flex (shell UI font, not packaged)
    if ! fc-list | grep -qi "Google Sans Flex"; then
        c_info "Installing the Google Sans Flex font"
        fdir="$XDG_DATA_HOME/fonts/illogical-impulse-google-sans-flex"
        rm -rf "$fdir"; git clone --depth 1 https://github.com/end-4/google-sans-flex "$fdir"
        rm -rf "$fdir/.git"
        fc-cache -f >/dev/null
    fi

    # Permissions: brightness of external monitors (ddcutil), ydotool (input)
    c_info "Groups / modules for brightness and input tools"
    sudo usermod -aG video,i2c,input "$USER" || true
    echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf >/dev/null
    systemctl --user enable --now ydotool.service 2>/dev/null || true
    sudo systemctl enable bluetooth.service 2>/dev/null || true
    xdg-user-dirs-update 2>/dev/null || true

    # Login screen: without one Hyprland has to be started from a TTY
    if ! systemctl is-enabled display-manager.service >/dev/null 2>&1; then
        if ask "No login screen found. Install and enable SDDM?" y; then
            sudo pacman -S --needed --noconfirm sddm
            sudo systemctl enable sddm.service
            c_ok "SDDM enabled — pick 'Hyprland' on the login screen"
        else
            c_warn "Start Hyprland from a TTY with: start-hyprland  (or Hyprland)"
        fi
    fi
    c_ok "Packages done"
fi

# ── 2. Back up existing configs ──────────────────────────────────────────
BACKUP="$XDG_CONFIG_HOME/sheesh-backup-$(date +%Y%m%d-%H%M%S)"
c_info "Backing up configs that will be replaced → $BACKUP"
for d in "$REPO/dotfiles/.config/"*; do
    name=$(basename "$d")
    if [ -e "$XDG_CONFIG_HOME/$name" ]; then
        mkdir -p "$BACKUP"
        cp -a "$XDG_CONFIG_HOME/$name" "$BACKUP/"
    fi
done

# ── 3. Copy configs ──────────────────────────────────────────────────────
c_info "Copying configs"
rsync -a "$REPO/dotfiles/.config/" "$XDG_CONFIG_HOME/"

# NVIDIA environment only on NVIDIA machines
if lspci 2>/dev/null | grep -qi 'vga.*nvidia\|3d.*nvidia'; then
    cp -f "$XDG_CONFIG_HOME/hypr/custom/env.nvidia.lua" "$XDG_CONFIG_HOME/hypr/custom/env.lua"
    c_ok "NVIDIA GPU detected — NVIDIA env enabled (hypr/custom/env.lua)"
else
    printf -- '-- Your own environment variables (see env.nvidia.lua for an NVIDIA example)\n' > "$XDG_CONFIG_HOME/hypr/custom/env.lua"
fi

# Wallpapers + paths in the shell config
WALLDIR="$HOME/Pictures/Wallpapers/Sheesh"
mkdir -p "$WALLDIR"
cp -f "$REPO/wallpapers/"* "$WALLDIR/"
sed -i "s|__HOME__|$HOME|g" "$XDG_CONFIG_HOME/illogical-impulse/config.json"
c_ok "Configs installed"

# ── 4. Hyprland plugins (hyprbars, hyprtasking) ──────────────────────────
mkdir -p "$XDG_STATE_HOME/sheesh"
touch "$XDG_STATE_HOME/sheesh/colors-pending" # theme colours are generated on the first login
if [ $NO_PLUGINS -eq 0 ]; then
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        c_info "Building Hyprland plugins (needs a minute)"
        bash "$XDG_CONFIG_HOME/hypr/custom/scripts/sheesh-plugins.sh" || c_warn "Plugins failed — run ~/.config/hypr/custom/scripts/sheesh-plugins.sh later"
    else
        # Not inside Hyprland now: build them automatically at the first login
        touch "$XDG_STATE_HOME/sheesh/plugins-pending"
        c_ok "Plugins will be built automatically on your first Hyprland login"
    fi
fi

# ── 5. Shell ─────────────────────────────────────────────────────────────
if [ "$(basename "${SHELL:-}")" != fish ] && command -v fish >/dev/null; then
    if ask "Make fish your default shell?" n; then chsh -s "$(command -v fish)"; fi
fi

echo
c_ok "Sheesh Desktop installed!"
echo "   • Log out and choose Hyprland, or reboot."
[ -d "$BACKUP" ] && echo "   • Old configs are in: $BACKUP"
echo "   • All shortcuts: Super + /   ·   Sidebars: Super + B / Super + N   ·   Search: Super"
