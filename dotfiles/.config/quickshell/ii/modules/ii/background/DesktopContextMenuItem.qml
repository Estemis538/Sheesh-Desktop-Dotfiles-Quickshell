import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

MouseArea {
    id: menuItem
    required property string menuIconName
    required property string menuLabel
    signal itemClicked()

    Layout.fillWidth: true
    implicitHeight: 38
    implicitWidth: 260
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onClicked: menuItem.itemClicked()

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: Appearance.rounding.small
        color: menuItem.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"

        Behavior on color {
            ColorAnimation { duration: 100 }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            MaterialSymbol {
                text: menuItem.menuIconName
                iconSize: Appearance.font.pixelSize.large
                color: Appearance.colors.colOnLayer1
                Layout.alignment: Qt.AlignVCenter
            }

            StyledText {
                text: menuItem.menuLabel
                Layout.fillWidth: true
                color: Appearance.colors.colOnLayer1
                font.pixelSize: Appearance.font.pixelSize.small
                horizontalAlignment: Text.AlignLeft
            }
        }
    }
}
