import qs.services
import qs.modules.common
import qs.modules.common.functions
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

DockButton {
    id: root
    property var appToplevel
    property var appListRoot
    property int lastFocused: -1
    property real iconSize: 35
    property real countDotWidth: 10
    property real countDotHeight: 4
    property bool appIsActive: appToplevel.toplevels.find(t => (t.activated == true)) !== undefined

    readonly property bool isSeparator: appToplevel.appId === "SEPARATOR"
    property var desktopEntry: DesktopEntries.heuristicLookup(appToplevel.appId)
    enabled: !isSeparator
    implicitWidth: isSeparator ? 1 : implicitHeight - topInset - bottomInset

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.desktopEntry = DesktopEntries.heuristicLookup(appToplevel.appId);
        }
    }

    Loader {
        active: isSeparator
        anchors {
            fill: parent
            topMargin: Appearance.sizes.elevationMargin + 5 + Appearance.rounding.normal
            bottomMargin: Appearance.sizes.hyprlandGapsOut + 5 + Appearance.rounding.normal
        }
        sourceComponent: DockSeparator {}
    }

    // Always track hover for tooltip (even when app has no open windows)
    onHoveredChanged: {
        if (isSeparator) return
        if (hovered) {
            appListRoot.lastHoveredButton = root
            appListRoot.buttonHovered = true
        } else {
            if (appListRoot.lastHoveredButton === root)
                appListRoot.buttonHovered = false
        }
    }

    Loader {
        anchors.fill: parent
        active: appToplevel.toplevels.length > 0
        sourceComponent: MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onEntered: {
                appListRoot.lastHoveredButton = root
                appListRoot.buttonHovered = true
                lastFocused = appToplevel.toplevels.length - 1
            }
            onExited: {
                if (appListRoot.lastHoveredButton === root) {
                    appListRoot.buttonHovered = false
                }
            }
        }
    }

    onClicked: {
        if (appToplevel.toplevels.length === 0) {
            root.desktopEntry?.execute();
            return;
        }
        lastFocused = (lastFocused + 1) % appToplevel.toplevels.length
        HyprlandData.activateOrRestore(appToplevel.toplevels[lastFocused])
    }

    middleClickAction: () => {
        root.desktopEntry?.execute();
    }

    altAction: () => {
        if (appListRoot.activeContextMenuButton === root) {
            appListRoot.activeContextMenuButton = null;
        } else {
            appListRoot.activeContextMenuButton = root;
        }
    }

    contentItem: Loader {
        active: !isSeparator
        sourceComponent: Item {
            anchors.centerIn: parent

            Loader {
                id: iconImageLoader
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                active: !root.isSeparator
                sourceComponent: Item {
                    implicitWidth: root.iconSize
                    implicitHeight: root.iconSize

                    IconImage {
                        id: iconImg
                        source: Quickshell.iconPath(AppSearch.guessIcon(appToplevel.appId), "image-missing")
                        anchors.fill: parent

                        transform: Scale {
                            id: iconScale
                            origin.x: iconImg.width / 2
                            origin.y: iconImg.height / 2

                            property real hoverScale: root.hovered ? 1.15 : 1.0
                            Behavior on hoverScale {
                                NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
                            }

                            xScale: hoverScale * clickScaleX
                            yScale: hoverScale * clickScaleY

                            property real clickScaleX: 1.0
                            property real clickScaleY: 1.0
                        }

                        SequentialAnimation {
                            id: bounceAnimation
                            NumberAnimation {
                                target: iconScale; property: "clickScaleX"
                                from: 1.0; to: 0.75; duration: 80
                                easing.type: Easing.OutQuad
                            }
                            NumberAnimation {
                                target: iconScale; property: "clickScaleY"
                                from: 1.0; to: 0.75; duration: 80
                                easing.type: Easing.OutQuad
                            }
                            ParallelAnimation {
                                NumberAnimation {
                                    target: iconScale; property: "clickScaleX"
                                    to: 1.15; duration: 120; easing.type: Easing.OutBack
                                }
                                NumberAnimation {
                                    target: iconScale; property: "clickScaleY"
                                    to: 1.15; duration: 120; easing.type: Easing.OutBack
                                }
                            }
                            ParallelAnimation {
                                NumberAnimation {
                                    target: iconScale; property: "clickScaleX"
                                    to: 1.0; duration: 100; easing.type: Easing.OutQuad
                                }
                                NumberAnimation {
                                    target: iconScale; property: "clickScaleY"
                                    to: 1.0; duration: 100; easing.type: Easing.OutQuad
                                }
                            }
                        }

                        Connections {
                            target: root
                            function onClicked() {
                                bounceAnimation.restart();
                            }
                        }
                    }
                }
            }

            Loader {
                active: Config.options.dock.monochromeIcons
                anchors.fill: iconImageLoader
                sourceComponent: Item {
                    Desaturate {
                        id: desaturatedIcon
                        visible: false // There's already color overlay
                        anchors.fill: parent
                        source: iconImageLoader
                        desaturation: 0.8
                    }
                    ColorOverlay {
                        anchors.fill: desaturatedIcon
                        source: desaturatedIcon
                        color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.9)
                    }
                }
            }

            RowLayout {
                spacing: 3
                anchors {
                    top: iconImageLoader.bottom
                    topMargin: 2
                    horizontalCenter: parent.horizontalCenter
                }
                Repeater {
                    model: Math.min(appToplevel.toplevels.length, 3)
                    delegate: Rectangle {
                        required property int index
                        radius: Appearance.rounding.full
                        implicitWidth: (appToplevel.toplevels.length <= 3) ? 
                            root.countDotWidth : root.countDotHeight // Circles when too many
                        implicitHeight: root.countDotHeight
                        color: appIsActive ? Appearance.colors.colPrimary : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.4)
                    }
                }
            }
        }
    }
}