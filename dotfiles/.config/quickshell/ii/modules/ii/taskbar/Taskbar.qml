pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Unified taskbar: old top bar + dock merged into one bottom panel.
// Enabled with Config.options.taskbar.enable (Settings → Taskbar, Win+T).
Scope {
    id: root

    readonly property int panelHeight: Config.options.taskbar.height
    readonly property int panelMargin: Config.options.taskbar.margin
    readonly property int panelRounding: Config.options.taskbar.rounding
    // Bar position config: bottom=false/vertical=false → top, true/false → bottom, false/true → left, true/true → right
    readonly property bool vertical: Config.options.bar.vertical
    readonly property bool atBottom: Config.options.bar.bottom
    readonly property bool atEnd: vertical && atBottom // vertical: right edge
    readonly property real widthFraction: Math.max(30, Math.min(100, Config.options.taskbar.widthPercent)) / 100

    // Recreate the panel windows when the side changes: reusing one window while its anchors,
    // size and layout flip between horizontal and vertical leaves it empty
    property bool windowsAlive: true
    readonly property string sideKey: `${vertical}-${atBottom}`
    onSideKeyChanged: {
        windowsAlive = false;
        recreateTimer.restart();
    }
    Timer {
        id: recreateTimer
        interval: 80
        onTriggered: root.windowsAlive = true
    }

    Variants {
        model: {
            const screens = Quickshell.screens;
            const list = Config.options.bar.screenList;
            if (!list || list.length === 0)
                return screens;
            return screens.filter(screen => list.includes(screen.name));
        }

        LazyLoader {
            id: taskbarLoader
            required property ShellScreen modelData
            active: root.windowsAlive && GlobalStates.barOpen && !GlobalStates.screenLocked

            component: PanelWindow {
                id: taskbarWindow
                screen: taskbarLoader.modelData

                WlrLayershell.namespace: "quickshell:bar"
                color: "transparent"
                anchors {
                    bottom: root.vertical || root.atBottom
                    top: root.vertical || !root.atBottom
                    left: root.vertical ? !root.atEnd : true
                    right: root.vertical ? root.atEnd : true
                }
                implicitHeight: root.vertical ? 0 : root.panelHeight + root.panelMargin
                implicitWidth: root.vertical ? root.panelHeight + root.panelMargin : 0
                // Space reserved for the panel. windowGap moves windows further away (or closer if negative),
                // but only for a floating panel: an attached one (margin 0) keeps windows flush against it
                exclusiveZone: Math.max(0, root.panelHeight + root.panelMargin
                    + (root.panelMargin > 0 ? Config.options.taskbar.windowGap : 0))

                mask: Region {
                    item: panelBackground
                }

                Component.onCompleted: GlobalFocusGrab.addPersistent(taskbarWindow)
                Component.onDestruction: GlobalFocusGrab.removePersistent(taskbarWindow)

                Loader {
                    active: root.panelMargin > 0 && Config.options.taskbar.look.panelOpacity > 0.5
                    anchors.fill: panelBackground
                    sourceComponent: StyledRectangularShadow {
                        anchors.fill: undefined
                        target: panelBackground
                    }
                }

                Rectangle {
                    id: panelBackground
                    readonly property real offscreen: root.panelMargin > 0 ? root.panelMargin : -root.panelRounding
                    anchors {
                        bottom: (!root.vertical && root.atBottom) ? parent.bottom : undefined
                        top: (!root.vertical && !root.atBottom) ? parent.top : undefined
                        left: (root.vertical && !root.atEnd) ? parent.left : undefined
                        right: (root.vertical && root.atEnd) ? parent.right : undefined
                        // Attached to the edge: push the rounded corners off-screen
                        bottomMargin: offscreen
                        topMargin: offscreen
                        leftMargin: offscreen
                        rightMargin: offscreen
                        horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
                        verticalCenter: root.vertical ? parent.verticalCenter : undefined
                    }
                    width: root.vertical ? root.panelHeight + (root.panelMargin > 0 ? 0 : root.panelRounding)
                                         : Math.round(parent.width * root.widthFraction)
                    height: root.vertical ? Math.round(parent.height * root.widthFraction)
                                          : root.panelHeight + (root.panelMargin > 0 ? 0 : root.panelRounding)
                    radius: root.panelRounding
                    color: TaskbarStyle.panelColor

                    // Border drawn over the fill (a Rectangle's own border replaces the fill,
                    // which left a see-through 1px line at the screen edges)
                    Rectangle {
                        visible: Config.options.taskbar.look.border && root.panelMargin > 0
                        anchors.fill: parent
                        radius: parent.radius
                        color: "transparent"
                        border.width: 1
                        border.color: TaskbarStyle.borderColor
                    }
                    // Attached to the screen edge: only a line on the inner side
                    Rectangle {
                        visible: Config.options.taskbar.look.border && root.panelMargin === 0
                        width: root.vertical ? 1 : parent.width
                        height: root.vertical ? parent.height : 1
                        x: root.vertical ? (root.atEnd ? 0 : parent.width - 1) : 0
                        y: root.vertical ? 0 : (root.atBottom ? 0 : parent.height - 1)
                        color: TaskbarStyle.borderColor
                    }

                    // Content area: the visible part of the panel (the rounding extension stays off-screen)
                    Item {
                        id: contentArea
                        width: root.vertical ? root.panelHeight : parent.width
                        height: root.vertical ? parent.height : root.panelHeight
                        x: root.vertical ? (root.atEnd ? 0 : parent.width - width) : 0
                        y: root.vertical ? 0 : (root.atBottom ? 0 : parent.height - height)

                        Loader {
                            anchors.fill: parent
                            sourceComponent: root.vertical ? verticalContent : horizontalContent
                        }
                    }
                }

                Component {
                    id: horizontalContent
                    TaskbarContent {
                        sidePadding: Math.max(6, root.panelRounding / 2)
                    }
                }
                Component {
                    id: verticalContent
                    TaskbarVerticalContent {
                        barAtStart: !root.atEnd
                    }
                }
            }
        }
    }

    // Workspace indicator: pops up at the top of the screen when switching workspaces
    Variants {
        model: Quickshell.screens
        LazyLoader {
            id: wsPopupLoader
            required property ShellScreen modelData
            active: Config.options.taskbar.workspacePopup.enable && !GlobalStates.screenLocked
            component: WorkspacePopup {
                screen: wsPopupLoader.modelData
            }
        }
    }
}
