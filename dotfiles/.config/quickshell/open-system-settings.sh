#!/bin/bash
# «Параметры» (Windows-like system settings). Usage: open-system-settings.sh [page]
# Only one window: an already open one is replaced (so it jumps to the requested page).
pkill -f "qs -p $HOME/.config/quickshell/ii/system-settings.qml" 2>/dev/null
SETTINGS_PAGE="${1:-}" exec qs -p "$HOME/.config/quickshell/ii/system-settings.qml"
