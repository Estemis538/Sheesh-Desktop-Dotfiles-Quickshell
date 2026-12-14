import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

QuickToggleModel {
    id: root
    name: Translation.tr("Screen record")
    statusText: toggled ? Translation.tr("Recording") : Translation.tr("Off")
    toggled: false
    icon: toggled ? "stop_circle" : "videocam"

    mainAction: () => {
        if (root.toggled) { // Stop recording
            Quickshell.execDetached([Directories.recordScriptPath]);
            root.toggled = false;
            return;
        }
        GlobalStates.sidebarRightOpen = false;
        // Delay runs inside the detached process: the sidebar content (and any Timer here)
        // is unloaded when the sidebar closes, which used to cancel the action.
        Quickshell.execDetached(["bash", "-c", "sleep 0.3; exec \"$1\"", "_", Directories.recordScriptPath]);
    }

    // Check whether wf-recorder is running, only while the sidebar is open
    Process {
        id: checkProc
        command: ["pgrep", "-x", "wf-recorder"]
        onExited: (exitCode, exitStatus) => root.toggled = (exitCode === 0)
    }
    Timer {
        running: GlobalStates.sidebarRightOpen
        interval: 2000
        repeat: true
        triggeredOnStart: true
        onTriggered: checkProc.running = true
    }

    tooltipText: Translation.tr("Screen record (select a region). Click again to stop")
}
