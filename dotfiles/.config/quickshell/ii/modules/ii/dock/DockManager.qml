import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services

Scope {
    id: managerRoot
    property bool show: false

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: managerWindow
            required property var modelData
            screen: modelData

            visible: managerRoot.show
            color: "transparent"

            WlrLayershell.namespace: "quickshell:dockmanager"
            WlrLayershell.keyboardFocus: managerRoot.show ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            WlrLayershell.layer: WlrLayer.Overlay

            anchors {
                bottom: true
                left: true
                right: true
            }

            exclusiveZone: 0
            implicitHeight: 560

            MouseArea {
                anchors.fill: parent
                onClicked: managerRoot.show = false
            }

            MouseArea {
                id: panelContainer
                width: 380
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: (Config.options?.dock.height ?? 70) + Appearance.sizes.elevationMargin + Appearance.sizes.hyprlandGapsOut + 8
                height: panelBg.implicitHeight
                hoverEnabled: true
                onClicked: (mouse) => mouse.accepted = true

                StyledRectangularShadow {
                    target: panelBg
                }

                Rectangle {
                    id: panelBg
                    anchors.fill: parent
                    color: Appearance.m3colors.m3surfaceContainer
                    radius: Appearance.rounding.normal
                    clip: true
                    implicitHeight: Math.min(contentCol.implicitHeight + 28, 400)

                    ColumnLayout {
                        id: contentCol
                        anchors {
                            fill: parent
                            margins: 14
                        }
                        spacing: 10

                        // Header
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            MaterialSymbol {
                                text: "push_pin"
                                iconSize: Appearance.font.pixelSize.larger
                                color: Appearance.colors.colPrimary
                            }

                            StyledText {
                                text: "Закреплённые"
                                font.pixelSize: Appearance.font.pixelSize.larger
                                font.weight: Font.Bold
                                color: Appearance.colors.colOnSurface
                                Layout.fillWidth: true
                            }

                            GroupButton {
                                baseWidth: 26
                                baseHeight: 26
                                buttonRadius: Appearance.rounding.full
                                contentItem: MaterialSymbol {
                                    text: "close"
                                    horizontalAlignment: Text.AlignHCenter
                                    iconSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colOnSurface
                                }
                                onClicked: managerRoot.show = false
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 1
                            color: Appearance.colors.colLayer0Border
                        }

                        // Pinned apps list
                        ListView {
                            id: pinnedListView
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.min(contentHeight, 320)
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            spacing: 4
                            model: Config.options.dock.pinnedApps

                            delegate: Item {
                                id: delegateRoot
                                required property var modelData
                                required property int index
                                width: pinnedListView.width
                                height: 40
                                z: pMouse.drag.active ? 10 : 1

                                Rectangle {
                                    id: pinnedItem
                                    width: parent.width
                                    height: 40
                                    radius: Appearance.rounding.small
                                    color: pMouse.containsMouse || pMouse.drag.active ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2

                                    property var entry: DesktopEntries.byId(delegateRoot.modelData)

                                    MouseArea {
                                        id: pMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        drag.target: pinnedItem
                                        drag.axis: Drag.YAxis
                                        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                                        onReleased: {
                                            if (pinnedItem.y !== 0) {
                                                var dy = pinnedItem.y;
                                                pinnedItem.y = 0; // snap back immediately
                                                
                                                var newIndex = delegateRoot.index + Math.round(dy / (delegateRoot.height + pinnedListView.spacing));
                                                newIndex = Math.max(0, Math.min(newIndex, pinnedListView.count - 1));
                                                
                                                if (newIndex !== delegateRoot.index) {
                                                    var list = Config.options.dock.pinnedApps.slice();
                                                    var tmp = list[delegateRoot.index];
                                                    list.splice(delegateRoot.index, 1);
                                                    list.splice(newIndex, 0, tmp);
                                                    Config.options.dock.pinnedApps = list;
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 6
                                        anchors.rightMargin: 4
                                        spacing: 8

                                        MaterialSymbol {
                                            text: "drag_indicator"
                                            iconSize: Appearance.font.pixelSize.normal
                                            color: Appearance.colors.colOutline
                                            opacity: pMouse.containsMouse || pMouse.drag.active ? 1.0 : 0.0
                                            Behavior on opacity { NumberAnimation { duration: 150 } }
                                        }

                                        IconImage {
                                            source: Quickshell.iconPath(
                                                pinnedItem.entry ? pinnedItem.entry.icon : AppSearch.guessIcon(delegateRoot.modelData),
                                                "image-missing"
                                            )
                                            implicitSize: 22
                                        }

                                        StyledText {
                                            text: pinnedItem.entry ? pinnedItem.entry.name : delegateRoot.modelData
                                            color: Appearance.colors.colOnSurface
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            font.pixelSize: Appearance.font.pixelSize.small
                                        }

                                        GroupButton {
                                            baseWidth: 26
                                            baseHeight: 26
                                            buttonRadius: Appearance.rounding.small
                                            contentItem: MaterialSymbol {
                                                text: "close"
                                                horizontalAlignment: Text.AlignHCenter
                                                iconSize: Appearance.font.pixelSize.small
                                                color: Appearance.m3colors.m3error
                                            }
                                            onClicked: TaskbarApps.togglePin(delegateRoot.modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
