import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common

QuickToggleModel {
    name: "Hyprsunset (Script)"
    
    property bool scriptActive: false

    Process {
        id: checkActive
        command: ["bash", "-c", "pgrep hyprsunset > /dev/null"]
        onExited: (code) => {
            scriptActive = (code === 0)
        }
    }

    Timer {
        interval: 1500
        running: true
        repeat: true
        onTriggered: {
            // Only check if we are actually visible to save CPU, but wait!
            // QuickToggleModels are active if they are in the list.
            checkActive.running = true
        }
    }

    toggled: scriptActive
    icon: scriptActive ? "wb_sunny" : "brightness_2"
    
    mainAction: () => {
        Quickshell.execDetached(["bash", "-c", "$HOME/.config/hypr/Scripts/hyprsunset-toggle.sh"])
        // Wait a tiny bit and check again
        refreshTimer.start()
    }

    Timer {
        id: refreshTimer
        interval: 300
        onTriggered: checkActive.running = true
    }

    Component.onCompleted: checkActive.running = true
}
