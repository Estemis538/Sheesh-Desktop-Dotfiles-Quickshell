#!/usr/bin/env bash
# Copy the live config of this machine into the repo, stripping personal stuff.
# Run from anywhere:  ./tools/sync-from-system.sh
# Then review `git status` / `git diff` before committing.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$HOME/.config"
DST="$REPO/dotfiles/.config"
WALL="$REPO/wallpapers"
ME="$HOME"

echo ":: Syncing into $REPO"
mkdir -p "$DST" "$WALL"

# ── Quickshell ───────────────────────────────────────────────────────────
mkdir -p "$DST/quickshell"
rsync -a --delete \
    --exclude '.git' --exclude '__pycache__' --exclude '*.bak*' --exclude '*.orig' \
    --exclude '*.save*' --exclude '_*test*.qml' \
    "$SRC/quickshell/ii/" "$DST/quickshell/ii/"
cp -f "$SRC/quickshell/open-widget-manager.sh" "$SRC/quickshell/open-system-settings.sh" "$DST/quickshell/"
cp -f "$REPO/extras/fonts/FONTS-LICENSE.md" "$DST/quickshell/ii/assets/fonts/depth/"

# Personal defaults in the code → neutral
sed -i \
    -e 's|property string vaultPath: ".*"|property string vaultPath: ""|' \
    -e 's|property string defaultNote: ".*"|property string defaultNote: ""|' \
    "$DST/quickshell/ii/modules/common/Config.qml"
# Hard-coded home paths → $HOME (run through bash so it expands)
grep -rlF "$ME" "$DST/quickshell/ii" --include='*.qml' --include='*.sh' --include='*.py' 2>/dev/null \
    | xargs -r sed -i "s|$ME|\$HOME|g"
sed -i 's|Quickshell.execDetached(\["bash", "\$HOME/.config/hypr/Scripts/hyprsunset-toggle.sh"\])|Quickshell.execDetached(["bash", "-c", "$HOME/.config/hypr/Scripts/hyprsunset-toggle.sh"])|' \
    "$DST/quickshell/ii/modules/common/models/quickToggles/HyprsunsetToggle.qml"

# ── Hyprland ─────────────────────────────────────────────────────────────
H="$DST/hypr"
rm -rf "$H"; mkdir -p "$H/custom/scripts" "$H/Scripts"
cp -f "$SRC/hypr/hyprland.lua" "$SRC/hypr/hypridle.conf" "$H/"
touch "$H/monitors.conf" "$H/workspaces.conf"
rsync -a --exclude '*.bak*' --exclude '*.save*' --exclude 'tail' "$SRC/hypr/hyprland/" "$H/hyprland/"
for f in execs general keybinds rules variables; do
    cp -f "$SRC/hypr/custom/$f.lua" "$H/custom/$f.lua"
done
# Autostart list managed by «Параметры» → Автозагрузка: ship it empty
cat > "$H/custom/autostart.lua" <<'LUA'
-- Managed by «Параметры» → Приложения → Автозагрузка. Edits here may be overwritten.
hl.on("hyprland.start", function ()
end)
LUA
cp -f "$SRC/hypr/custom/scripts/__restore_video_wallpaper.sh" "$H/custom/scripts/"
cp -f "$SRC/hypr/Scripts/hyprsunset-toggle.sh" "$H/Scripts/"
# NVIDIA env: installed only on machines with an NVIDIA GPU (install.sh decides)
cp -f "$SRC/hypr/custom/env.lua" "$H/custom/env.nvidia.lua"

# Autostart: drop machine-specific lines (own scripts, own sound theme, uninstalled apps)
sed -i -E '/move_iso\.sh|start_my_stuff\.sh|UbuntuCustom|easyeffects|org\.gnome\.desktop\.sound/d' "$H/hyprland/execs.lua"
# CS2 / csgo-vulkan-fix block at the end of custom/general.lua
sed -i '/^-- CS2 4:3/,$d' "$H/custom/general.lua"
# Home paths → $HOME
grep -rlF "$ME" "$H" | xargs -r sed -i "s|$ME|\$HOME|g"

# Repo-only additions (plugin installer) + first-login hook in custom/execs.lua
rsync -a "$REPO/extras/hypr/" "$H/"
cat >> "$H/custom/execs.lua" <<'LUA'

-- Sheesh Desktop: build the Hyprland plugins on the first login after ./install.sh
hl.on("hyprland.start", function ()
    hl.exec_cmd("[ -f ~/.local/state/sheesh/plugins-pending ] && kitty -1 --title 'Sheesh: plugins' ~/.config/hypr/custom/scripts/sheesh-plugins.sh")
    -- theme colours from the wallpaper, once
    hl.exec_cmd("[ -f ~/.local/state/sheesh/colors-pending ] && sleep 3 && ~/.config/quickshell/ii/scripts/colors/switchwall.sh --noswitch && rm -f ~/.local/state/sheesh/colors-pending")
end)
LUA

# Keybind preset picked in the installer (Windows-like, ...): loaded after all Sheesh binds
cat >> "$H/custom/keybinds.lua" <<'LUA'

-- Sheesh Desktop: keybind preset chosen in the installer (custom/keybinds_preset.lua)
if is_file_exists(HOME .. "/.config/hypr/custom/keybinds_preset.lua") then
    require("custom.keybinds_preset")
end
LUA

# ── Other apps ───────────────────────────────────────────────────────────
for d in kitty fuzzel matugen Kvantum qt6ct; do
    rsync -a --delete "$SRC/$d/" "$DST/$d/"
done
mkdir -p "$DST/fish"
cp -f "$SRC/fish/config.fish" "$DST/fish/config.fish"
# personal PATH additions (LM Studio, bun)
sed -i -E '/LM Studio|lmstudio|^# bun|BUN_INSTALL|flutter|CHROME_EXECUTABLE/d' "$DST/fish/config.fish"

# ── illogical-impulse config (sanitized, paths become __HOME__) ──────────
mkdir -p "$DST/illogical-impulse"
python3 -I - "$SRC/illogical-impulse/config.json" "$DST/illogical-impulse/config.json" "$ME" <<'PY'
import json, sys
src, dst, home = sys.argv[1], sys.argv[2], sys.argv[3]
c = json.load(open(src))
W = "__HOME__/Pictures/Wallpapers/Sheesh"

# Wallpapers that ship with the repo (background + cut-out subject for the depth effect)
free = {
    "windows-11-blue-stock-white-background-light-official-3840x2160-5616.jpg": ("win11-light.jpg", "win11-light.subject.png"),
    "windows-11-dark-mode-blue-stock-official-3840x2160-5630.jpg": ("win11-dark.jpg", "win11-dark.subject.png"),
    "wp10(4).jpg": ("aesthetic-cat.jpg", "aesthetic-cat.subject.png"),
    "sebastian-svenson-d2w-_1LJioQ-unsplash.jpg": ("abstract-light.jpg", "abstract-light.subject.png"),
    "antony-sklivagkos-iTYShprNeRE-unsplash.jpg": ("mountain.jpg", "mountain.subject.png"),
}
bg = c["background"]
de = bg["depthEffect"]
presets = []
for p in de.get("presets", []):
    name = p["backgroundPath"].rsplit("/", 1)[-1]
    if name in free:
        b, f = free[name]
        p["backgroundPath"] = f"{W}/{b}"
        p["foregroundPath"] = f"{W}/{f}"
        presets.append(p)
de["presets"] = presets
active = presets[-1] if presets else None
if active:
    de["activePreset"] = active["id"]
    de.update(active["settings"])
    de["backgroundPath"] = active["backgroundPath"]
    de["foregroundPath"] = active["foregroundPath"]
    bg["wallpaperPath"] = active["backgroundPath"]
else:
    de["enable"] = False
bg["thumbnailPath"] = ""

# Desktop widget layout: no empty photo frames, no NVIDIA-only widgets, one of each type
wd = bg["widgets"]
wd["photos"] = [p for p in wd.get("photos", []) if p.get("path")]
seen, inst = set(), []
for i in wd.get("instances", []):
    if i.get("type") in ("gpu",) or i.get("type") in seen:
        continue
    seen.add(i.get("type")); inst.append(i)
wd["instances"] = inst

obs = bg["widgets"].get("obsidianNotes", {})
obs.update({"enable": False, "vaultPath": "", "defaultNote": ""})

# Anything else pointing into this home folder
def fix(o):
    if isinstance(o, dict):
        return {k: fix(v) for k, v in o.items()}
    if isinstance(o, list):
        return [fix(v) for v in o]
    if isinstance(o, str):
        return o.replace(home, "__HOME__")
    return o
c = fix(c)
json.dump(c, open(dst, "w"), indent=4, ensure_ascii=False)
PY

# ── Wallpapers ───────────────────────────────────────────────────────────
WP="$HOME/Pictures/Wallparers"; TH="$HOME/Pictures/ThinnedWallparers"
cp -f "$WP/windows-11-blue-stock-white-background-light-official-3840x2160-5616.jpg" "$WALL/win11-light.jpg"
cp -f "$TH/windows-11-blue-stock-white-background-light-official-3840x2160-5616.png" "$WALL/win11-light.subject.png"
cp -f "$WP/windows-11-dark-mode-blue-stock-official-3840x2160-5630.jpg" "$WALL/win11-dark.jpg"
cp -f "$TH/windows-11-dark-mode-blue-stock-official-3840x2160-no-bg-preview (carve.photos).png" "$WALL/win11-dark.subject.png"
cp -f "$WP/wp10(4).jpg" "$WALL/aesthetic-cat.jpg"
cp -f "$TH/wp10(4)-no-bg-preview (carve.photos).png" "$WALL/aesthetic-cat.subject.png"
cp -f "$HOME/Pictures/Wallparers/sebastian-svenson-d2w-_1LJioQ-unsplash.jpg" "$WALL/abstract-light.jpg"
cp -f "$TH/sebastian-svenson-d2w-_1LJioQ-unsplash-no-bg-preview (carve.photos).png" "$WALL/abstract-light.subject.png"
cp -f "$HOME/Pictures/Wallparers/antony-sklivagkos-iTYShprNeRE-unsplash.jpg" "$WALL/mountain.jpg"
cp -f "$HOME/Downloads/antony-sklivagkos-iTYShprNeRE-unsplash-Photoroom.png" "$WALL/mountain.subject.png"

# ── Final safety net: nothing personal may remain ────────────────────────
if grep -rIl -e "$ME" -e "$(id -un)" -e 'ghp_' -e 'sk-or-v1' "$REPO/dotfiles" 2>/dev/null; then
    echo "!! Personal data found in the files above — fix before committing" >&2
    exit 1
fi
echo ":: Done. Review with: git -C '$REPO' status"
