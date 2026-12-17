#!/usr/bin/env bash
# Sheesh Desktop — Hyprland + Quickshell (illogical-impulse based) dotfiles installer
# for Arch Linux / CachyOS.
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh)
# or, from a clone:  ./install.sh
#
# Options:
#   --skip-deps         don't install packages (only copy configs)
#   --no-plugins        don't set up Hyprland plugins
#   --apps=LIST         apps to install without asking: ids from packages/apps.txt,
#                       comma separated (--apps=firefox,obsidian), or "all" / "none"
#   --keybinds=PRESET   sheesh (default) | windows | keep  — see the menu for what they are
#   --no-menu           plain y/n questions instead of the menu
#   --yes               don't ask anything (defaults; apps marked "on" in apps.txt)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKIP_DEPS=0; NO_PLUGINS=0; YES=0; MENU=1; APPS_ARG=""; KEYBINDS=""
for a in "$@"; do
    case "$a" in
        --skip-deps) SKIP_DEPS=1 ;;
        --no-plugins) NO_PLUGINS=1 ;;
        --yes|-y) YES=1 ;;
        --no-menu) MENU=0 ;;
        --apps=*) APPS_ARG="${a#--apps=}" ;;
        --keybinds=*) KEYBINDS="${a#--keybinds=}"
            [[ "$KEYBINDS" =~ ^(sheesh|windows|keep)$ ]] || { echo "--keybinds: sheesh, windows or keep" >&2; exit 1; } ;;
        -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
        *) echo "Unknown option: $a" >&2; exit 1 ;;
    esac
done

c_info() { printf '\e[1;34m::\e[0m %s\n' "$*"; }
c_ok()   { printf '\e[1;32m✓\e[0m %s\n' "$*"; }
c_warn() { printf '\e[1;33m!\e[0m %s\n' "$*"; }
gb() { awk -v m="$1" 'BEGIN { if (m >= 1024) printf "%.1f ГБ", m/1024; else printf "%d МБ", m }'; }

[ "$(id -u)" -eq 0 ] && { echo "Run as your normal user, not root." >&2; exit 1; }
command -v pacman >/dev/null || { echo "This installer is for Arch Linux / CachyOS (pacman)." >&2; exit 1; }

# Distro: CachyOS sets up GPU drivers and networking by itself, a fresh Arch does not
DISTRO=$( . /etc/os-release 2>/dev/null; echo "${ID:-arch}" )
DISTRO_NAME=$( . /etc/os-release 2>/dev/null; echo "${NAME:-Arch Linux}" )
IS_CACHY=0; [[ "$DISTRO" == cachyos* ]] && IS_CACHY=1
if [ $SKIP_DEPS -eq 0 ] && ! sudo -v; then
    echo "sudo does not work for $USER. As root: pacman -S sudo, then run  EDITOR=nano visudo  and" >&2
    echo "uncomment  %wheel ALL=(ALL:ALL) ALL , then  usermod -aG wheel $USER  and log in again." >&2
    exit 1
fi

XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}
XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
XDG_STATE_HOME=${XDG_STATE_HOME:-$HOME/.local/state}

pkglist() { grep -vE '^\s*(#|$)' "$1" | awk '{print $1}'; }
installed() { pacman -Qq "$1" >/dev/null 2>&1; }

# ── Sizes (measured by tools/compute-sizes.sh) ───────────────────────────
CORE_DISK=4150; CORE_DL=1250
if [ -f "$REPO/packages/sizes.txt" ]; then
    v=$(sed -n 's/^core_disk=//p' "$REPO/packages/sizes.txt"); [ -n "$v" ] && CORE_DISK=$v
    v=$(sed -n 's/^core_download=//p' "$REPO/packages/sizes.txt"); [ -n "$v" ] && CORE_DL=$v
fi
CORE_COUNT=$(pkglist "$REPO/packages/repo.txt" | wc -l)

# ── Apps catalogue ───────────────────────────────────────────────────────
APP_IDS=(); declare -A APP_PKG APP_DEF APP_SIZE APP_NAME APP_DESC
trim() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; printf '%s' "${s%"${s##*[![:space:]]}"}"; }
while IFS='|' read -r id pkg src def size name desc; do
    id=$(trim "$id"); [[ -z "$id" || "$id" == \#* ]] && continue
    APP_IDS+=("$id")
    APP_PKG[$id]=$(trim "$pkg"); APP_DEF[$id]=$(trim "$def"); APP_SIZE[$id]=$(trim "$size")
    APP_NAME[$id]=$(trim "$name"); APP_DESC[$id]=$(trim "$desc")
done < "$REPO/packages/apps.txt"

# Choices (filled by the menu, the questions, or the options)
CHOSEN_APPS=()
DO_PLUGINS=$((1 - NO_PLUGINS))
DO_FISH=0
KEYBINDS_DECIDED=0; [ -n "$KEYBINDS" ] && KEYBINDS_DECIDED=1; KEYBINDS=${KEYBINDS:-sheesh}
# Keybinds already on this machine (Lua config: hyprland/keybinds.lua or custom/keybinds.lua)
HAS_OWN_BINDS=0
for f in hypr/hyprland/keybinds.lua hypr/custom/keybinds.lua; do [ -f "$XDG_CONFIG_HOME/$f" ] && HAS_OWN_BINDS=1; done
KEEP_TEXT=$([ $HAS_OWN_BINDS -eq 1 ] && echo "Оставить мои текущие сочетания Hyprland" || echo "Как в Hyprland по умолчанию (своих нет)")
HAS_DM=0; systemctl is-enabled display-manager.service >/dev/null 2>&1 && HAS_DM=1
DO_SDDM=$((1 - HAS_DM))
# NVIDIA GPU without a driver (fresh Arch): offer nvidia-open + headers for every installed kernel
NEED_NVIDIA=0; DO_NVIDIA=0
if lspci 2>/dev/null | grep -qiE '(vga|3d).*nvidia' && ! pacman -Qq nvidia-utils >/dev/null 2>&1; then
    NEED_NVIDIA=1; DO_NVIDIA=1
fi
NVIDIA_PKGS=(nvidia-open-dkms nvidia-utils)
for k in linux linux-lts linux-zen linux-hardened; do pacman -Qq "$k" >/dev/null 2>&1 && NVIDIA_PKGS+=("$k-headers"); done
NV_DISK=1450; [ -f "$REPO/packages/sizes.txt" ] && v=$(sed -n 's/^nvidia_disk=//p' "$REPO/packages/sizes.txt") && [ -n "$v" ] && NV_DISK=$v
# NetworkManager is what the shell's Wi-Fi / network panels talk to
NET_OTHER=""
for u in iwd systemd-networkd connman dhcpcd; do systemctl is-enabled "$u.service" >/dev/null 2>&1 && NET_OTHER="$u"; done

ask() { # ask "question" default(y/n)
    local d=${2:-y} r
    [ $YES -eq 1 ] && { [ "$d" = y ]; return; }
    read -r -p "$1 [$([ "$d" = y ] && echo Y/n || echo y/N)] " r
    r=${r:-$d}; [[ $r =~ ^[Yy] ]]
}

# ── Choosing ─────────────────────────────────────────────────────────────
APPS_DECIDED=0
if [ -n "$APPS_ARG" ]; then
    APPS_DECIDED=1
    case "$APPS_ARG" in
        none) ;;
        all) CHOSEN_APPS=("${APP_IDS[@]}") ;;
        *) IFS=',' read -r -a CHOSEN_APPS <<<"$APPS_ARG"
           for id in "${CHOSEN_APPS[@]}"; do
               [ -n "${APP_PKG[$id]:-}" ] || { echo "Unknown app: $id (see packages/apps.txt)" >&2; exit 1; }
           done ;;
    esac
fi
if [ $SKIP_DEPS -eq 1 ]; then APPS_DECIDED=1; CHOSEN_APPS=(); fi
if [ $YES -eq 1 ] && [ $APPS_DECIDED -eq 0 ]; then
    for id in "${APP_IDS[@]}"; do [ "${APP_DEF[$id]}" = on ] && CHOSEN_APPS+=("$id"); done
    APPS_DECIDED=1
fi

# Menu like the Arch-based distro installers (whiptail from libnewt, ~1 MB)
USE_MENU=0
if [ $YES -eq 0 ] && [ $MENU -eq 1 ] && [ -t 0 ] && [ -t 1 ]; then
    if ! command -v whiptail >/dev/null; then
        c_info "Installing the menu tool (libnewt, ~1 MB)"
        sudo pacman -S --needed --noconfirm libnewt || true
    fi
    command -v whiptail >/dev/null && USE_MENU=1
fi

W=78; H=22
if [ $USE_MENU -eq 1 ]; then
    export NEWT_COLORS='root=,black window=,black border=magenta,black title=brightmagenta,black
        textbox=white,black button=black,magenta actbutton=black,brightmagenta checkbox=white,black
        actcheckbox=black,magenta listbox=white,black actlistbox=black,magenta'
    if [ $SKIP_DEPS -eq 1 ]; then
        size_line="  • только конфиги (пакеты не ставятся): ~30 МБ"
    else
        size_line="  • система: $DISTRO_NAME
  • оболочка и нужные ей пакеты: $CORE_COUNT из репозиториев + AUR
  • займёт на диске:  ~$(gb "$CORE_DISK")   (скачать: ~$(gb "$CORE_DL"))
    — это на чистом Arch; то, что уже стоит, второй раз не ставится
  • потом выберешь приложения: Firefox, Obsidian, Spotify, Chromium..."
    fi
    whiptail --title " Sheesh Desktop " --yes-button "Далее" --no-button "Выход" --yesno \
"Hyprland + Quickshell: таскбар и док, виджеты на рабочем столе,
эффект глубины, «Параметры», ИИ-чат, плеер с текстом песен.

Что будет установлено:
$size_line

Старые конфиги сохранятся в ~/.config/sheesh-backup-<дата>." $H $W || exit 0

    # Components
    comp=(plugins "Плагины Hyprland: заголовки окон и обзор столов" "$([ $DO_PLUGINS -eq 1 ] && echo ON || echo OFF)")
    [ $HAS_DM -eq 0 ] && comp+=(sddm "Экран входа SDDM (сейчас его нет)" ON)
    [ $NEED_NVIDIA -eq 1 ] && comp+=(nvidia "Драйвер NVIDIA (видеокарта без драйвера, ~$(gb "$NV_DISK"))" ON)
    [ "$(basename "${SHELL:-}")" != fish ] && comp+=(fish "Сделать fish оболочкой по умолчанию" OFF)
    sel=$(whiptail --title " Компоненты " --ok-button "Далее" --cancel-button "Выход" --separate-output --checklist \
        "Пробел — отметить, Enter — дальше" $H $W 6 "${comp[@]}" 3>&1 1>&2 2>&3) || exit 0
    DO_PLUGINS=0; DO_SDDM=0; DO_FISH=0; DO_NVIDIA=0
    for s in $sel; do case $s in plugins) DO_PLUGINS=1 ;; sddm) DO_SDDM=1 ;; fish) DO_FISH=1 ;; nvidia) DO_NVIDIA=1 ;; esac; done

    # Keybinds
    if [ $KEYBINDS_DECIDED -eq 0 ]; then
        KEYBINDS=$(whiptail --title " Сочетания клавиш " --ok-button "Далее" --cancel-button "Выход" --radiolist \
"Какие сочетания клавиш использовать? Пробел — выбрать.

 Sheesh   — авторские: Win — обзор столов, Win+R терминал, Win+B/N панели,
            Win+стрелки — музыка, Win+W браузер, Win+Q диспетчер задач...
 Windows  — всё, что есть в Windows, работает так же: Win — поиск (Пуск),
            Win+D рабочий стол, Win+E файлы, Win+I параметры, Win+V буфер,
            Win+стрелки — окна, Alt+Tab, Win+Shift+S... остальное — как в Sheesh
 Как есть — $KEEP_TEXT" $H $W 3 \
            sheesh  "Sheesh (авторские)" ON \
            windows "Как в Windows" OFF \
            keep    "$KEEP_TEXT" OFF 3>&1 1>&2 2>&3) || exit 0
    fi

    # Apps
    if [ $APPS_DECIDED -eq 0 ]; then
        items=()
        for id in "${APP_IDS[@]}"; do
            if installed "${APP_PKG[$id]}"; then
                items+=("$id" "$(printf '%-14s %-9s %s' "${APP_NAME[$id]}" "уже есть" "${APP_DESC[$id]}")" OFF)
            else
                items+=("$id" "$(printf '%-14s %-9s %s' "${APP_NAME[$id]}" "$(gb "${APP_SIZE[$id]}")" "${APP_DESC[$id]}")" \
                    "$([ "${APP_DEF[$id]}" = on ] && echo ON || echo OFF)")
            fi
        done
        sel=$(whiptail --title " Приложения " --ok-button "Далее" --cancel-button "Выход" --separate-output --checklist \
            "Что скачать? Пробел — отметить. Размер — место на диске вместе с зависимостями." \
            $H $W 14 "${items[@]}" 3>&1 1>&2 2>&3) || exit 0
        CHOSEN_APPS=($sel)
    fi
elif [ $YES -eq 0 ]; then
    if [ $SKIP_DEPS -eq 0 ]; then
        echo; c_info "Sheesh Desktop: ~$(gb "$CORE_DISK") на диске (скачать ~$(gb "$CORE_DL")) на чистом Arch"
    fi
    if [ $NO_PLUGINS -eq 0 ]; then ask "Собрать плагины Hyprland (заголовки окон, обзор столов)?" y && DO_PLUGINS=1 || DO_PLUGINS=0; fi
    if [ $HAS_DM -eq 0 ] && [ $SKIP_DEPS -eq 0 ]; then ask "Экрана входа нет. Поставить SDDM?" y && DO_SDDM=1 || DO_SDDM=0; fi
    if [ $NEED_NVIDIA -eq 1 ] && [ $SKIP_DEPS -eq 0 ]; then ask "Видеокарта NVIDIA без драйвера. Поставить драйвер (~$(gb "$NV_DISK"))?" y && DO_NVIDIA=1 || DO_NVIDIA=0; fi
    if [ "$(basename "${SHELL:-}")" != fish ]; then ask "Сделать fish оболочкой по умолчанию?" n && DO_FISH=1 || true; fi
    if [ $KEYBINDS_DECIDED -eq 0 ]; then
        echo; c_info "Сочетания клавиш:"
        echo "   1) Sheesh — авторские"
        echo "   2) Windows — всё, что есть в Windows, работает так же; остальное как в Sheesh"
        echo "   3) Как есть — $KEEP_TEXT"
        read -r -p "   Выбор [1]: " r
        case "${r:-1}" in 2) KEYBINDS=windows ;; 3) KEYBINDS=keep ;; *) KEYBINDS=sheesh ;; esac
    fi
    if [ $APPS_DECIDED -eq 0 ]; then
        echo; c_info "Приложения (размер — вместе с зависимостями):"
        for id in "${APP_IDS[@]}"; do
            if installed "${APP_PKG[$id]}"; then printf '   %-14s уже установлено\n' "${APP_NAME[$id]}"; continue; fi
            if ask "   Скачать ${APP_NAME[$id]} ($(gb "${APP_SIZE[$id]}"), ${APP_DESC[$id]})?" \
                "$([ "${APP_DEF[$id]}" = on ] && echo y || echo n)"; then CHOSEN_APPS+=("$id"); fi
        done
    fi
fi

# Drop apps that are already there
TODO_APPS=()
for id in "${CHOSEN_APPS[@]}"; do installed "${APP_PKG[$id]}" || TODO_APPS+=("$id"); done

# ── Summary + free space ─────────────────────────────────────────────────
if [ $SKIP_DEPS -eq 0 ]; then
    APPS_DISK=0; for id in "${TODO_APPS[@]}"; do APPS_DISK=$((APPS_DISK + APP_SIZE[$id])); done
    NEED_DISK=$CORE_DISK
    # What this machine still needs from the repos (AUR, venv and fonts: +~500 MB)
    c_info "Считаю, сколько места нужно на этом компьютере…"
    if sudo pacman -Sy >/dev/null 2>&1; then
        repo_pkgs=$(pkglist "$REPO/packages/repo.txt"
            [ $DO_NVIDIA -eq 1 ] && printf '%s\n' "${NVIDIA_PKGS[@]}"
            for id in "${TODO_APPS[@]}"; do pacman -Si "${APP_PKG[$id]}" >/dev/null 2>&1 && echo "${APP_PKG[$id]}"; done)
        new=$(pacman -Sp --needed --print-format '%n' $repo_pkgs 2>/dev/null || true)
        NEED_DISK=500
        if [ -n "$new" ]; then
            NEED_DISK=$(LC_ALL=C pacman -Si $new 2>/dev/null | awk '/^Installed Size/ {
                v=$4; u=$5; if (u=="KiB") v/=1024; else if (u=="GiB") v*=1024; else if (u=="B") v/=1048576; s+=v }
                END { printf "%d", s + 500 }')
        fi
        APPS_DISK=0 # repo apps are inside NEED_DISK now; add the AUR ones
        for id in "${TODO_APPS[@]}"; do pacman -Si "${APP_PKG[$id]}" >/dev/null 2>&1 || APPS_DISK=$((APPS_DISK + APP_SIZE[$id])); done
    fi
    TOTAL=$((NEED_DISK + APPS_DISK))
    FREE=$(df -Pk / | awk 'NR==2 {printf "%d", $4/1024}')
    names=""; for id in "${TODO_APPS[@]}"; do names+="${APP_NAME[$id]}, "; done; names=${names%, }
    msg="Оболочка Sheesh и её пакеты
Приложения: ${names:-нет}
Клавиши: $(case $KEYBINDS in sheesh) echo Sheesh ;; windows) echo "как в Windows" ;; keep) echo "$KEEP_TEXT" ;; esac)
$([ $NEED_NVIDIA -eq 1 ] && echo "Драйвер NVIDIA: $([ $DO_NVIDIA -eq 1 ] && echo да || echo нет)" || true)
Плагины Hyprland: $([ $DO_PLUGINS -eq 1 ] && echo да || echo нет)$([ $HAS_DM -eq 0 ] && echo "   ·   SDDM: $([ $DO_SDDM -eq 1 ] && echo да || echo нет)")

Займёт на этом компьютере:  ~$(gb "$TOTAL")
Свободно на диске:          $(gb "$FREE")"
    [ "$FREE" -lt "$TOTAL" ] && msg+="

ВНИМАНИЕ: места может не хватить!"
    if [ $USE_MENU -eq 1 ]; then
        whiptail --title " Всё готово к установке " --yes-button "Установить" --no-button "Отмена" --yesno "$msg" 16 $W || exit 0
        clear
    else
        echo; echo "$msg"; echo
        if [ $YES -eq 0 ]; then ask "Установить?" y || exit 0; fi
    fi
fi

# ── 1. Packages ──────────────────────────────────────────────────────────
NC=""; { [ $YES -eq 1 ] || [ $USE_MENU -eq 1 ]; } && NC=--noconfirm
if [ $SKIP_DEPS -eq 0 ]; then
    # Steam lives in multilib
    if printf '%s\n' "${TODO_APPS[@]}" | grep -qx steam && ! grep -qE '^\s*\[multilib\]' /etc/pacman.conf; then
        c_info "Enabling the multilib repository (needed by Steam)"
        sudo sed -i '/^#\s*\[multilib\]/,/^#\s*Include/ s/^#\s*//' /etc/pacman.conf
    fi

    if [ $DO_NVIDIA -eq 1 ]; then
        c_info "Installing the NVIDIA driver: ${NVIDIA_PKGS[*]}"
        sudo pacman -Syu --needed $NC "${NVIDIA_PKGS[@]}"
        c_ok "NVIDIA driver installed (needs a reboot; for GTX 900/1000 and older use the nvidia-580xx-dkms AUR package)"
    fi

    c_info "Installing packages from the official repos"
    sudo pacman -Syu --needed $NC $(pkglist "$REPO/packages/repo.txt")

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
    $AUR -S --needed $NC $(pkglist "$REPO/packages/aur.txt")

    # Chosen apps: from the repos when the package is there (CachyOS has some AUR ones), else AUR
    if [ ${#TODO_APPS[@]} -gt 0 ]; then
        rp=(); ap=()
        for id in "${TODO_APPS[@]}"; do
            p=${APP_PKG[$id]}
            if pacman -Si "$p" >/dev/null 2>&1; then rp+=("$p"); else ap+=("$p"); fi
        done
        c_info "Installing apps: ${rp[*]} ${ap[*]}"
        if [ ${#rp[@]} -gt 0 ]; then sudo pacman -S --needed $NC "${rp[@]}" || c_warn "Some apps failed: ${rp[*]}"; fi
        if [ ${#ap[@]} -gt 0 ]; then $AUR -S --needed $NC "${ap[@]}" || c_warn "Some AUR apps failed: ${ap[*]}"; fi
    fi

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
    # Network: the shell's Wi-Fi panel needs NetworkManager
    if ! systemctl is-enabled NetworkManager.service >/dev/null 2>&1; then
        if [ -z "$NET_OTHER" ]; then
            sudo systemctl enable NetworkManager.service && c_ok "NetworkManager enabled"
        else
            c_warn "Network is managed by $NET_OTHER. The shell's Wi-Fi panel needs NetworkManager:"
            c_warn "  sudo systemctl disable --now $NET_OTHER && sudo systemctl enable --now NetworkManager"
        fi
    fi
    xdg-user-dirs-update 2>/dev/null || true

    # Login screen: without one Hyprland has to be started from a TTY
    if [ $HAS_DM -eq 0 ]; then
        if [ $DO_SDDM -eq 1 ]; then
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
# Files that «Параметры» / the user edit: keep the user's copy when there is one
excl=()
KEEP_FILES=(hypr/custom/autostart.lua hypr/monitors.conf hypr/workspaces.conf)
# "keep" keybinds: the user's own binds stay untouched
if [ "$KEYBINDS" = keep ] && [ $HAS_OWN_BINDS -eq 1 ]; then KEEP_FILES+=(hypr/hyprland/keybinds.lua hypr/custom/keybinds.lua); fi
for k in "${KEEP_FILES[@]}"; do
    [ -e "$XDG_CONFIG_HOME/$k" ] && excl+=(--exclude "/$k")
done
rsync -a "${excl[@]}" "$REPO/dotfiles/.config/" "$XDG_CONFIG_HOME/"
chmod +x "$XDG_CONFIG_HOME/quickshell/"*.sh 2>/dev/null || true

# Keybinds preset
PRESET="$XDG_CONFIG_HOME/hypr/custom/keybinds_preset.lua"
case "$KEYBINDS" in
    sheesh)  rm -f "$PRESET" ;;
    windows) printf -- '-- Keybinds preset chosen in the Sheesh installer\nrequire("custom.presets.windows")\n' > "$PRESET" ;;
    keep)
        rm -f "$PRESET"
        if [ $HAS_OWN_BINDS -eq 0 ]; then
            # No binds of their own: the ones of a fresh Hyprland
            cp -f "$XDG_CONFIG_HOME/hypr/custom/presets/hyprland.lua" "$XDG_CONFIG_HOME/hypr/hyprland/keybinds.lua"
            printf -- '-- Your own keybinds (loaded after hyprland/keybinds.lua)\n' > "$XDG_CONFIG_HOME/hypr/custom/keybinds.lua"
        fi ;;
esac
c_ok "Keybinds: $KEYBINDS"

# NVIDIA environment only on NVIDIA machines
if lspci 2>/dev/null | grep -qi 'vga.*nvidia\|3d.*nvidia'; then
    cp -f "$XDG_CONFIG_HOME/hypr/custom/env.nvidia.lua" "$XDG_CONFIG_HOME/hypr/custom/env.lua"
    c_ok "NVIDIA GPU detected — NVIDIA env enabled (hypr/custom/env.lua)"
else
    printf -- '-- Your own environment variables (see env.nvidia.lua for an NVIDIA example)\n' > "$XDG_CONFIG_HOME/hypr/custom/env.lua"
fi

# «Параметры» in the app launcher
mkdir -p "$XDG_DATA_HOME/applications"
cat > "$XDG_DATA_HOME/applications/quickshell-parametry.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Параметры
Name[en]=Settings
GenericName=Настройки системы
Comment=Все настройки системы в одном месте
Exec=$XDG_CONFIG_HOME/quickshell/open-system-settings.sh
Icon=preferences-system
Categories=Settings;System;
Keywords=settings;настройки;параметры;control;panel;
StartupNotify=false
EOF

# Wallpapers + paths in the shell config
WALLDIR="$HOME/Pictures/Wallpapers/Sheesh"
mkdir -p "$WALLDIR"
cp -f "$REPO/wallpapers/"* "$WALLDIR/"
sed -i "s|__HOME__|$HOME|g" "$XDG_CONFIG_HOME/illogical-impulse/config.json"
c_ok "Configs installed"

# ── 4. Hyprland plugins (hyprbars, hyprtasking) ──────────────────────────
mkdir -p "$XDG_STATE_HOME/sheesh"
touch "$XDG_STATE_HOME/sheesh/colors-pending" # theme colours are generated on the first login
if [ $DO_PLUGINS -eq 1 ]; then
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
if [ $DO_FISH -eq 1 ] && command -v fish >/dev/null; then chsh -s "$(command -v fish)"; fi

echo
c_ok "Sheesh Desktop installed!"
echo "   • Log out and choose Hyprland, or reboot."
[ -d "$BACKUP" ] && echo "   • Old configs are in: $BACKUP"
case "$KEYBINDS" in
    windows) echo "   • Keys like Windows: Win — search, Win+D desktop, Win+I settings, Win+V clipboard, Alt+Tab · all: Super + /" ;;
    keep)    echo "   • Keybinds: $KEEP_TEXT" ;;
    *)       echo "   • All shortcuts: Super + /   ·   Settings: Super + T   ·   Sidebars: Super + B / Super + N" ;;
esac
if printf '%s\n' "${TODO_APPS[@]}" | grep -qx obsidian; then
    echo "   • Obsidian: укажи свою папку (vault) в «Виджеты» → «Заметки Obsidian», чтобы включить виджет"
fi
