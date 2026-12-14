import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Io
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland

Scope { // Scope
    id: root
    property bool pinned: Config.options?.dock.pinnedOnStartup ?? false

    // Dock position: 0=bottom, 1=top, 2=left, 3=right
    property int dockPosition: Config.options?.dock.position ?? 0
    property bool dockIsVertical: dockPosition === 2 || dockPosition === 3

    Variants {
        // For each monitor
        model: Quickshell.screens

        PanelWindow {
            id: dockRoot
            // Window
            required property var modelData
            screen: modelData
            visible: !GlobalStates.screenLocked

            property bool reveal: root.pinned || (Config.options?.dock.hoverToReveal && dockMouseArea.containsMouse) || (root.dockIsVertical ? dockAppsVertical.requestDockShow : dockApps.requestDockShow) || (!ToplevelManager.activeToplevel?.activated) || dockManager.show

            anchors {
                bottom: root.dockPosition === 0
                top:    root.dockPosition === 1
                left:   root.dockPosition === 0 || root.dockPosition === 1 || root.dockPosition === 2
                right:  root.dockPosition === 0 || root.dockPosition === 1 || root.dockPosition === 3
            }

            exclusiveZone: root.pinned ? (root.dockIsVertical ? implicitWidth - (Appearance.sizes.hyprlandGapsOut) - (Appearance.sizes.elevationMargin - Appearance.sizes.hyprlandGapsOut) : implicitHeight - (Appearance.sizes.hyprlandGapsOut) - (Appearance.sizes.elevationMargin - Appearance.sizes.hyprlandGapsOut)) : 0

            implicitWidth: root.dockIsVertical
                ? ((Config.options?.dock.height ?? 70) + Appearance.sizes.elevationMargin + Appearance.sizes.hyprlandGapsOut)
                : dockBackground.implicitWidth
            WlrLayershell.namespace: "quickshell:dock"
            color: "transparent"

            implicitHeight: root.dockIsVertical
                ? dockBackground.implicitHeight
                : (Config.options?.dock.height ?? 70) + Appearance.sizes.elevationMargin + Appearance.sizes.hyprlandGapsOut

            mask: Region {
                item: dockMouseArea
            }

MouseArea {
                id: dockMouseArea
                anchors {
                    // Привязка к «начальной» кромке, сдвиг — наружу за экран
                    top:  root.dockIsVertical ? undefined : parent.top
                    left: root.dockIsVertical ? parent.left : undefined
                    right: root.dockIsVertical ? parent.right : undefined
                    horizontalCenter: root.dockIsVertical ? undefined : parent.horizontalCenter
                    verticalCenter:   root.dockIsVertical ? parent.verticalCenter : undefined

                    // Нижний док — уезжает вниз, верхний — вверх
                    topMargin: root.dockIsVertical ? undefined
                        : root.dockPosition === 1
                            ? (dockRoot.reveal ? 0 : Config.options?.dock.hoverToReveal ? -(dockRoot.implicitHeight - Config.options.dock.hoverRegionHeight) : -(dockRoot.implicitHeight + 1))
                            : (dockRoot.reveal ? 0 : Config.options?.dock.hoverToReveal ? (dockRoot.implicitHeight - Config.options.dock.hoverRegionHeight) : (dockRoot.implicitHeight + 1))

                    // Левый док — уезжает влево, правый — вправо
                    leftMargin: !root.dockIsVertical ? undefined
                        : root.dockPosition === 2
                            ? (dockRoot.reveal ? 0 : Config.options?.dock.hoverToReveal ? -(dockRoot.implicitWidth - Config.options.dock.hoverRegionHeight) : -(dockRoot.implicitWidth + 1))
                            : (dockRoot.reveal ? 0 : Config.options?.dock.hoverToReveal ? (dockRoot.implicitWidth - Config.options.dock.hoverRegionHeight) : (dockRoot.implicitWidth + 1))
                }
                implicitWidth: root.dockIsVertical
                    ? parent.width
                    : (dockHoverRegion.implicitWidth + Appearance.sizes.elevationMargin * 2)
                implicitHeight: root.dockIsVertical
                    ? (dockHoverRegion.implicitHeight + Appearance.sizes.elevationMargin * 2)
                    : parent.height
                hoverEnabled: true

                Behavior on anchors.topMargin {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on anchors.bottomMargin {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on anchors.leftMargin {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on anchors.rightMargin {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                Item {
                    id: dockHoverRegion
                    anchors.fill: parent
                    implicitWidth: root.dockIsVertical ? parent.width : dockBackground.implicitWidth
                    implicitHeight: root.dockIsVertical ? dockBackground.implicitHeight : parent.height

                    Item { // Wrapper for the dock background
                        id: dockBackground
                        anchors {
                            top: root.dockIsVertical ? undefined : parent.top
                            bottom: root.dockIsVertical ? undefined : parent.bottom
                            left: root.dockPosition === 3 ? undefined : (root.dockIsVertical ? parent.left : undefined)
                            right: root.dockPosition === 2 ? undefined : (root.dockIsVertical ? parent.right : undefined)
                            horizontalCenter: !root.dockIsVertical ? parent.horizontalCenter : undefined
                            verticalCenter: root.dockIsVertical ? parent.verticalCenter : undefined
                        }

                        implicitWidth: root.dockIsVertical
                            ? (parent.width - Appearance.sizes.elevationMargin - Appearance.sizes.hyprlandGapsOut)
                            : (dockContentLayout.implicitWidth + 5 * 2)
                        implicitHeight: root.dockIsVertical
                            ? (dockContentLayoutVertical.implicitHeight + 5 * 2)
                            : (parent.height - Appearance.sizes.elevationMargin - Appearance.sizes.hyprlandGapsOut)

                        StyledRectangularShadow {
                            target: dockVisualBackground
                        }
                        Rectangle { // The real rectangle that is visible
                            id: dockVisualBackground
                            property real margin: Appearance.sizes.elevationMargin
                            anchors.fill: parent
                            anchors.topMargin:    root.dockPosition === 1 ? Appearance.sizes.hyprlandGapsOut : (root.dockIsVertical ? Appearance.sizes.elevationMargin : Appearance.sizes.elevationMargin)
                            anchors.bottomMargin: root.dockPosition === 0 ? Appearance.sizes.hyprlandGapsOut : (root.dockIsVertical ? Appearance.sizes.elevationMargin : 0)
                            anchors.leftMargin:   root.dockPosition === 2 ? Appearance.sizes.hyprlandGapsOut : (root.dockIsVertical ? 0 : 0)
                            anchors.rightMargin:  root.dockPosition === 3 ? Appearance.sizes.hyprlandGapsOut : (root.dockIsVertical ? 0 : 0)
                            color: Appearance.colors.colLayer0
                            radius: Appearance.rounding.large
                        }

                        // Use RowLayout for horizontal dock, ColumnLayout for vertical
                        RowLayout {
                            id: dockContentLayout
                            visible: !root.dockIsVertical
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 3
                            property real padding: 5

                            VerticalButtonGroup {
                                Layout.topMargin: Appearance.sizes.hyprlandGapsOut
                                GroupButton {
                                    baseWidth: 35
                                    baseHeight: 35
                                    clickedWidth: baseWidth
                                    clickedHeight: baseHeight + 20
                                    buttonRadius: Appearance.rounding.normal
                                    toggled: root.pinned
                                    onClicked: root.pinned = !root.pinned
                                    contentItem: MaterialSymbol {
                                        text: "keep"
                                        horizontalAlignment: Text.AlignHCenter
                                        iconSize: Appearance.font.pixelSize.larger
                                        color: root.pinned ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                                    }
                                }
                            }
                            VerticalButtonGroup {
                                Layout.topMargin: Appearance.sizes.hyprlandGapsOut
                                Layout.bottomMargin: 6
                                GroupButton {
                                    baseWidth: 35
                                    baseHeight: 35
                                    clickedWidth: baseWidth
                                    clickedHeight: baseHeight + 20
                                    buttonRadius: Appearance.rounding.normal
                                    toggled: GlobalStates.overviewOpen
                                    onClicked: GlobalStates.overviewOpen = !GlobalStates.overviewOpen
                                    contentItem: MaterialSymbol {
                                        text: "search"
                                        horizontalAlignment: Text.AlignHCenter
                                        iconSize: Appearance.font.pixelSize.larger
                                        color: GlobalStates.overviewOpen ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                                    }
                                }
                            }
                            DockSeparator {}
                            DockApps {
                                id: dockApps
                                buttonPadding: dockContentLayout.padding
                            }
                            DockSeparator {}
                            DockButton {
                                id: managerButton
                                Layout.fillHeight: true
                                onClicked: {
                                    dockManager.show = !dockManager.show;
                                }
                                topInset: Appearance.sizes.hyprlandGapsOut + dockContentLayout.padding
                                bottomInset: Appearance.sizes.hyprlandGapsOut + dockContentLayout.padding
                                contentItem: MaterialSymbol {
                                    anchors.fill: parent
                                    horizontalAlignment: Text.AlignHCenter
                                    font.pixelSize: parent.width / 2
                                    text: "apps"
                                    color: Appearance.colors.colOnLayer0
                                }
                            }
                        }

                        // Vertical layout for left/right positions
                        ColumnLayout {
                            id: dockContentLayoutVertical
                            visible: root.dockIsVertical
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            property real padding: 5

                            VerticalButtonGroup {
                                Layout.leftMargin: Appearance.sizes.hyprlandGapsOut
                                GroupButton {
                                    baseWidth: 35
                                    baseHeight: 35
                                    clickedWidth: baseWidth + 20
                                    clickedHeight: baseHeight
                                    buttonRadius: Appearance.rounding.normal
                                    toggled: root.pinned
                                    onClicked: root.pinned = !root.pinned
                                    contentItem: MaterialSymbol {
                                        text: "keep"
                                        horizontalAlignment: Text.AlignHCenter
                                        iconSize: Appearance.font.pixelSize.larger
                                        color: root.pinned ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                                    }
                                }
                            }
                            VerticalButtonGroup {
                                Layout.leftMargin: Appearance.sizes.hyprlandGapsOut
                                Layout.rightMargin: 6
                                GroupButton {
                                    baseWidth: 35
                                    baseHeight: 35
                                    clickedWidth: baseWidth + 20
                                    clickedHeight: baseHeight
                                    buttonRadius: Appearance.rounding.normal
                                    toggled: GlobalStates.overviewOpen
                                    onClicked: GlobalStates.overviewOpen = !GlobalStates.overviewOpen
                                    contentItem: MaterialSymbol {
                                        text: "search"
                                        horizontalAlignment: Text.AlignHCenter
                                        iconSize: Appearance.font.pixelSize.larger
                                        color: GlobalStates.overviewOpen ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                                    }
                                }
                            }
                            DockSeparator { isVertical: true }
                            DockApps {
                                id: dockAppsVertical
                                buttonPadding: dockContentLayoutVertical.padding
                                isVertical: true
                            }
                            DockSeparator { isVertical: true }
                            DockButton {
                                Layout.fillWidth: true
                                onClicked: {
                                    dockManager.show = !dockManager.show;
                                }
                                leftInset:  Appearance.sizes.hyprlandGapsOut + dockContentLayoutVertical.padding
                                rightInset: Appearance.sizes.hyprlandGapsOut + dockContentLayoutVertical.padding
                                contentItem: MaterialSymbol {
                                    anchors.fill: parent
                                    horizontalAlignment: Text.AlignHCenter
                                    font.pixelSize: parent.height / 2
                                    text: "apps"
                                    color: Appearance.colors.colOnLayer0
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    DockManager {
        id: dockManager
    }
}
