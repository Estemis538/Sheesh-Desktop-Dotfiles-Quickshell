import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

QuickToggleModel {
    name: Translation.tr("Screen snip")
    hasStatusText: false
    toggled: false
    icon: "screenshot_region"

    mainAction: () => {
        GlobalStates.sidebarRightOpen = false;
        // Delay runs inside the detached process: the sidebar content (and any Timer here)
        // is unloaded when the sidebar closes, which used to cancel the action.
        Quickshell.execDetached(["bash", "-c", "sleep 0.3; exec qs -p \"$1\" ipc call region screenshot", "_", Quickshell.shellPath("")]);
    }
    tooltipText: Translation.tr("Screen snip")
}
