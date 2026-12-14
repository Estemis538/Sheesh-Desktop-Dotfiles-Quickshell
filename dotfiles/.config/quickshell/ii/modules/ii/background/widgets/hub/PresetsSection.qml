import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * The Hub's main feature: one-click workspace presets. Lives in the tall
 * "hero" tile, so entries stack as vertical cards with room for an icon,
 * name and app count - internally scrollable so the tile stays a fixed
 * bento shape regardless of how many presets exist.
 */
Flickable {
    id: root
    anchors.fill: parent
    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: column
        width: parent.width
        spacing: 8

        Repeater {
            model: DesktopHub.presets
            delegate: Rectangle {
                id: presetDelegate
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 54
                radius: Appearance.rounding.small
                color: presetMouseArea.containsMouse ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2
                scale: presetMouseArea.pressed ? 0.97 : 1.0

                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 100 } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        HubAppIcon {
                            iconName: presetDelegate.modelData.icon
                            implicitSize: 18
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: presetDelegate.modelData.name
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        Layout.leftMargin: 24
                        text: Translation.tr("%1 apps").arg((presetDelegate.modelData.apps || []).length)
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: Appearance.colors.colSubtext
                    }
                }

                MouseArea {
                    id: presetMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DesktopHub.launchPreset(presetDelegate.modelData)
                }
            }
        }

        StyledText {
            visible: DesktopHub.presets.length === 0
            Layout.fillWidth: true
            text: Translation.tr("No presets yet")
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            wrapMode: Text.Wrap
        }
    }
}
