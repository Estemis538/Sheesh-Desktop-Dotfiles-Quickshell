import QtQuick
import QtQuick.Controls
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Row of app-icon "chips" for quick launching. Lives inside a wide, short
 * HubTile, so apps are laid out left to right with a soft rounded
 * background and a small label under each icon, like a dock.
 */
Flow {
    id: root
    anchors.fill: parent
    spacing: 14

    Repeater {
        model: DesktopHub.quickApps
        delegate: Item {
            id: appDelegate
            required property var modelData
            width: 52
            height: 62

            Rectangle {
                id: chip
                width: 44
                height: 44
                anchors.horizontalCenter: parent.horizontalCenter
                radius: Appearance.rounding.small
                color: appMouseArea.containsMouse ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2
                scale: appMouseArea.containsMouse ? 1.08 : 1.0

                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 120 } }

                HubAppIcon {
                    anchors.centerIn: parent
                    implicitSize: 26
                    iconName: appDelegate.modelData.icon
                }
            }

            StyledText {
                anchors.top: chip.bottom
                anchors.topMargin: 4
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: appDelegate.modelData.name
                font.pixelSize: Appearance.font.pixelSize.smallest
                color: Appearance.colors.colSubtext
                elide: Text.ElideRight
            }

            MouseArea {
                id: appMouseArea
                anchors.fill: chip
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: DesktopHub.launchQuickApp(appDelegate.modelData)

                ToolTip.visible: appMouseArea.containsMouse
                ToolTip.delay: 500
                ToolTip.text: appDelegate.modelData.name
            }
        }
    }

    StyledText {
        visible: DesktopHub.quickApps.length === 0
        text: Translation.tr("No quick apps yet")
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colSubtext
    }
}
