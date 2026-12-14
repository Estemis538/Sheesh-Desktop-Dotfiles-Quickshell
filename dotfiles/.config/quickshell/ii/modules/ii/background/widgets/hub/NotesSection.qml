import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Compact pinned/recent notes list. Lives in one of the small square tiles.
 */
ColumnLayout {
    id: root
    anchors.fill: parent
    spacing: 3

    // Pinned notes first, then the rest, capped to fit the small tile
    readonly property var shownNotes: {
        const pinned = DesktopHub.notes.filter(n => n.pinned);
        const rest = DesktopHub.notes.filter(n => !n.pinned);
        return [...pinned, ...rest].slice(0, 4);
    }

    Repeater {
        model: root.shownNotes
        delegate: RowLayout {
            id: noteDelegate
            required property var modelData
            Layout.fillWidth: true
            spacing: 4

            MaterialSymbol {
                visible: noteDelegate.modelData.pinned === true
                text: "push_pin"
                iconSize: Appearance.font.pixelSize.smallest
                color: Appearance.colors.colPrimary
            }
            StyledText {
                Layout.fillWidth: true
                text: "•  " + noteDelegate.modelData.text
                font.pixelSize: Appearance.font.pixelSize.smaller
                elide: Text.ElideRight
            }
        }
    }

    StyledText {
        visible: root.shownNotes.length === 0
        Layout.fillWidth: true
        text: Translation.tr("No notes yet")
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colSubtext
        wrapMode: Text.Wrap
    }

    Item { Layout.fillHeight: true }
}
