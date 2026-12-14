import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Last few notifications, laid out as a horizontal strip that fits the wide
 * bottom tile (one column per notification instead of stacking vertically).
 */
RowLayout {
    id: root
    anchors.fill: parent
    spacing: 16
    property int maxCount: 3

    // Notifications.list grows at the end (newest last), so take the last N
    // and reverse to show the newest first.
    readonly property var recent: Notifications.list.slice(-root.maxCount).reverse()

    Repeater {
        model: root.recent
        delegate: ColumnLayout {
            id: notifDelegate
            required property var modelData
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: notifDelegate.modelData.appName
                font.pixelSize: Appearance.font.pixelSize.smallest
                font.weight: Font.DemiBold
                color: Appearance.colors.colSubtext
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                text: notifDelegate.modelData.summary || notifDelegate.modelData.body
                font.pixelSize: Appearance.font.pixelSize.smaller
                elide: Text.ElideRight
            }
        }
    }

    StyledText {
        visible: root.recent.length === 0
        Layout.fillWidth: true
        text: Translation.tr("No notifications")
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colSubtext
    }
}
