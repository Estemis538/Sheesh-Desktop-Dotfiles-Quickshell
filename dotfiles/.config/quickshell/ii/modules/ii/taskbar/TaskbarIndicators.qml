import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.bar

// Status icons (layout/caps, notifications, wifi, bluetooth, volume).
// Click → right sidebar (quick toggles), scroll → volume.
RippleButton {
    id: root

    implicitWidth: indicatorsRow.implicitWidth + 10 * 2
    implicitHeight: Math.min(36, Appearance.sizes.baseBarHeight - 4)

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

    readonly property real volume: Audio.sink?.audio?.volume ?? 0
    readonly property bool muted: Audio.sink?.audio?.muted ?? false

    RowLayout {
        id: indicatorsRow
        anchors.centerIn: parent
        spacing: 12

        MaterialSymbol {
            visible: Audio.source?.audio?.muted ?? false
            text: "mic_off"
            iconSize: Appearance.font.pixelSize.larger
            color: root.colText
        }
        HyprlandXkbIndicator {
            Layout.alignment: Qt.AlignVCenter
            color: root.colText
        }
        NotificationUnreadCount {
            visible: Notifications.silent || Notifications.unread > 0
            color: root.colText
        }
        MaterialSymbol {
            text: Network.materialSymbol
            iconSize: Appearance.font.pixelSize.larger
            color: root.colText
        }
        MaterialSymbol {
            visible: BluetoothStatus.available
            text: BluetoothStatus.connected ? "bluetooth_connected" : BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled"
            iconSize: Appearance.font.pixelSize.larger
            color: root.colText
        }
        MaterialSymbol {
            text: root.muted || root.volume === 0 ? "volume_off" : root.volume < 0.5 ? "volume_down" : "volume_up"
            iconSize: Appearance.font.pixelSize.larger
            color: root.colText
        }
    }
}
