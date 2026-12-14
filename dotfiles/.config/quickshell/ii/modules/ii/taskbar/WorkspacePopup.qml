import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.bar

// Workspace indicator at the top of the screen.
// Floats over everything (no exclusive zone, windows don't move) and is only
// shown for a moment after switching workspaces (e.g. Win+1).
PanelWindow {
    id: root

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.screen)
    readonly property int activeWorkspaceId: monitor?.activeWorkspace?.id ?? 0
    property bool shown: false
    property bool ready: false

    WlrLayershell.namespace: "quickshell:workspacePopup"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    // Window must be mapped before the show animation can run
    visible: root.shown || popupContent.opacity > 0

    anchors.top: true
    implicitWidth: popupContent.implicitWidth + Appearance.sizes.elevationMargin * 2
    implicitHeight: popupContent.implicitHeight + Appearance.sizes.elevationMargin * 2 + 10

    mask: Region {
        item: popupContent
    }

    function flash() {
        root.shown = true;
        hideTimer.restart();
    }

    // Don't flash on startup / reload
    Timer {
        running: true
        interval: 800
        onTriggered: root.ready = true
    }

    onActiveWorkspaceIdChanged: {
        if (root.ready && root.activeWorkspaceId > 0)
            root.flash();
    }

    Timer {
        id: hideTimer
        interval: Config.options.taskbar.workspacePopup.duration
        onTriggered: {
            // Stay while hovered
            if (hoverArea.containsMouse)
                restart();
            else
                root.shown = false;
        }
    }

    StyledRectangularShadow {
        target: popupContent
        opacity: popupContent.opacity
    }

    Rectangle {
        id: popupContent
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.shown ? 10 : -height
        opacity: root.shown ? 1 : 0
        implicitWidth: workspaceGroup.implicitWidth + 8
        implicitHeight: workspaceGroup.implicitHeight + 8
        width: implicitWidth
        height: implicitHeight
        radius: Appearance.rounding.normal
        // Same look as the taskbar, but never fully invisible
        color: Qt.rgba(TaskbarStyle.baseColor.r, TaskbarStyle.baseColor.g, TaskbarStyle.baseColor.b, Math.max(0.15, Config.options.taskbar.look.panelOpacity))
        border.width: Config.options.taskbar.look.border ? 1 : 0
        border.color: TaskbarStyle.borderColor

        Behavior on y {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        MouseArea {
            id: hoverArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.RightButton
            onPressed: GlobalStates.overviewOpen = !GlobalStates.overviewOpen
        }

        TaskbarGroup {
            id: workspaceGroup
            anchors.centerIn: parent
            padding: workspacesWidget.widgetPadding

            Workspaces {
                id: workspacesWidget
            }
        }
    }
}
