import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

QuickToggleModel {
    name: Translation.tr("Color picker")
    hasStatusText: false
    toggled: false
    icon: "colorize"

    mainAction: () => {
        GlobalStates.sidebarRightOpen = false;
        // Delay runs inside the detached process: the sidebar content (and any Timer here)
        // is unloaded when the sidebar closes, which used to cancel the action.
        Quickshell.execDetached(["bash", "-c", "sleep 0.3; exec hyprpicker -a"]);
    }
    tooltipText: Translation.tr("Color picker")
}
