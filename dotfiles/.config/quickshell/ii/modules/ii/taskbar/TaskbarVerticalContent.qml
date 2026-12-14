import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.bar as Bar
import qs.modules.ii.verticalBar as VBar
import qs.modules.ii.dock

// Taskbar content for a panel on the left/right edge. Apps that don't fit are clipped.
Item {
    id: root
    property bool barAtStart: true // left edge

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        spacing: 6

        // ───────────── TOP: star · search ─────────────
        Bar.LeftSidebarButton {
            Layout.alignment: Qt.AlignHCenter
            colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
        }

        RippleButton {
            id: searchButton
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: root.width - 12
            implicitHeight: root.width - 12
            buttonRadius: Appearance.rounding.small
            colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
            colBackgroundHover: Appearance.colors.colLayer1Hover
            colRipple: Appearance.colors.colLayer1Active
            toggled: GlobalStates.overviewOpen
            onClicked: GlobalStates.overviewOpen = !GlobalStates.overviewOpen
            contentItem: MaterialSymbol {
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "search"
                iconSize: Appearance.font.pixelSize.huge
                color: searchButton.toggled ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
            }
        }

        // ───────────── MIDDLE: pinned/running apps (clipped to the free space) ─────────────
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            clip: true

            DockApps {
                id: dockApps
                isVertical: true
                barAtStart: root.barAtStart
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                }
                height: Math.min(implicitHeight, parent.height)
                buttonPadding: Math.max(0, (root.width - 36) / 2 - Appearance.sizes.hyprlandGapsOut)
            }
        }

        // ───────────── BOTTOM: tray · indicators · battery · clock ─────────────
        Bar.SysTray {
            vertical: true
            Layout.fillWidth: true
            Layout.fillHeight: false
            invertSide: !root.barAtStart
        }

        RippleButton {
            id: rightSidebarButton
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: root.width - 12
            implicitHeight: indicatorsColumn.implicitHeight + 12
            buttonRadius: Appearance.rounding.full
            colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
            colBackgroundHover: Appearance.colors.colLayer1Hover
            colRipple: Appearance.colors.colLayer1Active
            colBackgroundToggled: Appearance.colors.colSecondaryContainer
            colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
            colRippleToggled: Appearance.colors.colSecondaryContainerActive
            toggled: GlobalStates.sidebarRightOpen
            property color colText: toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer0
            onPressed: GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    if (event.angleDelta.y > 0)
                        Audio.incrementVolume();
                    else if (event.angleDelta.y < 0)
                        Audio.decrementVolume();
                }
            }

            ColumnLayout {
                id: indicatorsColumn
                anchors.centerIn: parent
                spacing: 8

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    visible: Audio.source?.audio?.muted ?? false
                    text: "mic_off"
                    iconSize: Appearance.font.pixelSize.larger
                    color: rightSidebarButton.colText
                }
                Bar.NotificationUnreadCount {
                    Layout.alignment: Qt.AlignHCenter
                    visible: Notifications.silent || Notifications.unread > 0
                }
                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: Network.materialSymbol
                    iconSize: Appearance.font.pixelSize.larger
                    color: rightSidebarButton.colText
                }
                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    visible: BluetoothStatus.available
                    text: BluetoothStatus.connected ? "bluetooth_connected" : BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled"
                    iconSize: Appearance.font.pixelSize.larger
                    color: rightSidebarButton.colText
                }
                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    readonly property real volume: Audio.sink?.audio?.volume ?? 0
                    readonly property bool muted: Audio.sink?.audio?.muted ?? false
                    text: muted || volume === 0 ? "volume_off" : volume < 0.5 ? "volume_down" : "volume_up"
                    iconSize: Appearance.font.pixelSize.larger
                    color: rightSidebarButton.colText
                }
            }
        }

        VBar.BatteryIndicator {
            visible: Battery.available
            Layout.fillWidth: true
            Layout.fillHeight: false
        }

        VBar.VerticalClockWidget {
            Layout.fillWidth: true
            Layout.fillHeight: false
        }
    }
}
