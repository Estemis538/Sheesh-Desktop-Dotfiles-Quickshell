import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Compact unfinished-tasks checklist. Lives in one of the small square tiles.
 */
ColumnLayout {
    id: root
    anchors.fill: parent
    spacing: 4
    property int maxCount: 4

    // Same "tag with originalIndex, filter unfinished" pattern as
    // sidebarRight/todo/TodoWidget.qml, capped for the compact tile.
    readonly property var unfinished: Todo.list
        .map(function (item, i) { return Object.assign({}, item, { originalIndex: i }); })
        .filter(function (item) { return !item.done; })
        .slice(0, root.maxCount)

    Repeater {
        model: root.unfinished
        delegate: RowLayout {
            id: taskDelegate
            required property var modelData
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                implicitWidth: 13
                implicitHeight: 13
                radius: 3
                color: "transparent"
                border.width: 1.5
                border.color: Appearance.colors.colOnLayer0

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -3
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Todo.markDone(taskDelegate.modelData.originalIndex)
                }
            }
            StyledText {
                Layout.fillWidth: true
                text: taskDelegate.modelData.content
                font.pixelSize: Appearance.font.pixelSize.smaller
                elide: Text.ElideRight
            }
        }
    }

    StyledText {
        visible: root.unfinished.length === 0
        Layout.fillWidth: true
        text: Translation.tr("Nothing to do!")
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colSubtext
    }

    Item { Layout.fillHeight: true }
}
