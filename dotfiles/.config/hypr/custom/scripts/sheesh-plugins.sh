#!/usr/bin/env bash
# Build & enable the Hyprland plugins used by Sheesh Desktop (hyprbars, hyprtasking).
# Runs automatically in a terminal on the first login after install; safe to re-run.
set -u
flag="${XDG_STATE_HOME:-$HOME/.local/state}/sheesh/plugins-pending"
echo ":: Hyprland plugins for Sheesh Desktop (may ask for your password)"
notify-send -a "Sheesh" "Hyprland plugins" "Building hyprbars and hyprtasking…" 2>/dev/null || true

ok=1
hyprpm update || ok=0
if [ $ok -eq 1 ]; then
    hyprpm list 2>/dev/null | grep -q 'hyprland-plugins' || yes | hyprpm add https://github.com/hyprwm/hyprland-plugins || ok=0
    hyprpm list 2>/dev/null | grep -q 'hyprtasking'      || yes | hyprpm add https://github.com/raybbian/hyprtasking   || ok=0
    hyprpm enable hyprbars    || ok=0
    hyprpm enable hyprtasking || ok=0
    hyprpm reload -n
fi

if [ $ok -eq 1 ]; then
    rm -f "$flag"
    notify-send -a "Sheesh" "Hyprland plugins" "Done ✓" 2>/dev/null || true
    echo ":: Done"
else
    notify-send -a "Sheesh" "Hyprland plugins" "Something failed — run this again: ~/.config/hypr/custom/scripts/sheesh-plugins.sh" 2>/dev/null || true
    echo "!! Something failed. Re-run: ~/.config/hypr/custom/scripts/sheesh-plugins.sh"
fi
read -r -p "Press Enter to close" _ || true
