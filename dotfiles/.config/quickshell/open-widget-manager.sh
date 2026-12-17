#!/bin/bash
# Usage: open-widget-manager.sh [page]
# page: overview | instances | inst:<id> | squareClock | clock | weatherCard | weather | music | musicWaves | photos | obsidianNotes | desktopHub | screenTime
# Only one manager window: an already open one is replaced (so it jumps to the requested page).
pkill -f "qs -p $HOME/.config/quickshell/ii/widget-manager.qml" 2>/dev/null
page="${1:-}"
focus=""
if [[ "$page" == inst:* ]]; then
    focus="${page#inst:}"
    page="instances"
fi
WIDGET_PAGE="$page" WIDGET_FOCUS="$focus" exec qs -p "$HOME/.config/quickshell/ii/widget-manager.qml"
