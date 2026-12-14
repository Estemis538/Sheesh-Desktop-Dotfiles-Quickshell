import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

/**
 * An editable text box used by the translator. Both the "top" and "bottom"
 * boxes use this component: either one can be typed into, and the other one
 * gets updated with the translation.
 */
Rectangle {
    id: root

    property string placeholderText
    property alias text: textArea.text
    property alias textArea: textArea
    // Action buttons (copy, paste, clear...) shown as an overlay in the top-right
    // corner, so they're always in a fixed, reachable spot regardless of scrolling.
    default property alias actionButtons: buttonRow.data
    property bool _programmaticChange: false

    // Emitted only when the text changes because of the user (typing, pasting,
    // clearing) as opposed to a programmatic update (e.g. displaying a translation).
    signal textEdited()

    function setTextSilently(newText) {
        root._programmaticChange = true;
        textArea.text = newText;
        root._programmaticChange = false;
    }

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumHeight: 100
    color: Appearance.colors.colLayer2
    radius: Appearance.rounding.normal
    clip: true

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        ScrollView {
            id: scrollView

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            // Has to be a direct child of ScrollView for proper scrolling
            StyledTextArea {
                id: textArea

                placeholderText: root.placeholderText
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colOnLayer1
                padding: 15
                topPadding: 15 + buttonRow.height + 6
                background: null
                onTextChanged: {
                    if (!root._programmaticChange)
                        root.textEdited();

                }

                anchors {
                    left: parent.left
                    right: parent.right
                }

            }

        }

        // Status row
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 10
            spacing: 10

            Text {
                Layout.leftMargin: 10
                text: Translation.tr("%1 characters").arg(textArea.text.length)
                color: Appearance.colors.colOnLayer1
                font.pixelSize: Appearance.font.pixelSize.smaller
            }

        }

    }

    // Action buttons overlay, always on top and clickable
    Row {
        id: buttonRow

        spacing: 4
        z: 5

        anchors {
            top: parent.top
            right: parent.right
            topMargin: 6
            rightMargin: 6
        }

    }

}
