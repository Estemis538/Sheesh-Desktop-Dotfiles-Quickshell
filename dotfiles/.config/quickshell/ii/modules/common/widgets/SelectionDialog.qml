import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell

Item {
    id: root
    property real dialogPadding: 15
    property real dialogMargin: 30
    property string titleText: "Selection Dialog"
    property string searchPlaceholderText: "Search..."
    property list<string> items: []
    property var defaultChoice
    // Tracked by value (not index) so a selection survives the list being re-filtered
    property var selectedValue: defaultChoice

    // Items filtered by whatever's typed into the search field
    readonly property var filteredItems: {
        const query = searchField.text.trim().toLowerCase();
        if (query.length === 0) return root.items;
        return root.items.filter(item => item.toString().toLowerCase().includes(query));
    }

    signal canceled();
    signal selected(var result);

    Component.onCompleted: searchField.forceActiveFocus()

    Rectangle { // Scrim
        id: scrimOverlay
        anchors.fill: parent
        radius: Appearance.rounding.small
        color: Appearance.colors.colScrim
        MouseArea {
            hoverEnabled: true
            anchors.fill: parent
            preventStealing: true
            propagateComposedEvents: false
        }
    }

    Rectangle { // The dialog
        id: dialog
        color: Appearance.m3colors.m3surfaceContainerHigh
        radius: Appearance.rounding.normal
        anchors.fill: parent
        anchors.margins: dialogMargin
        implicitHeight: dialogColumnLayout.implicitHeight
        
        ColumnLayout {
            id: dialogColumnLayout
            anchors.fill: parent
            spacing: 16

            StyledText {
                id: dialogTitle
                Layout.topMargin: dialogPadding
                Layout.leftMargin: dialogPadding
                Layout.rightMargin: dialogPadding
                Layout.alignment: Qt.AlignLeft
                color: Appearance.m3colors.m3onSurface
                font.pixelSize: Appearance.font.pixelSize.larger
                text: root.titleText
            }

            RowLayout {
                id: searchRow
                Layout.fillWidth: true
                Layout.leftMargin: dialogPadding
                Layout.rightMargin: dialogPadding
                spacing: 8

                MaterialSymbol {
                    text: "search"
                    iconSize: Appearance.font.pixelSize.larger
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                MaterialTextField {
                    id: searchField
                    Layout.fillWidth: true
                    placeholderText: root.searchPlaceholderText
                    onAccepted: {
                        if (choiceListView.count > 0) {
                            root.selected(root.filteredItems[0]);
                        }
                    }
                    Keys.onEscapePressed: root.canceled()
                }
            }

            Rectangle {
                color: Appearance.m3colors.m3outline
                implicitHeight: 1
                Layout.fillWidth: true
                Layout.leftMargin: dialogPadding
                Layout.rightMargin: dialogPadding
            }

            StyledListView {
                id: choiceListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                currentIndex: root.filteredItems.indexOf(root.selectedValue)
                spacing: 6

                model: ScriptModel {
                    id: choiceModel
                    values: root.filteredItems
                }

                delegate: StyledRadioButton {
                    id: radioButton
                    required property var modelData
                    required property int index
                    anchors {
                        left: parent?.left
                        right: parent?.right
                        leftMargin: root.dialogPadding
                        rightMargin: root.dialogPadding
                    }

                    description: modelData.toString()
                    checked: modelData === root.selectedValue

                    onCheckedChanged: {
                        if (checked) {
                            root.selectedValue = modelData;
                        }
                    }
                }

                StyledText { // Shown when the search matches nothing
                    anchors.centerIn: parent
                    visible: choiceListView.count === 0
                    text: Translation.tr("No matches")
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
            }

            Rectangle {
                color: Appearance.m3colors.m3outline
                implicitHeight: 1
                Layout.fillWidth: true
                Layout.leftMargin: dialogPadding
                Layout.rightMargin: dialogPadding
            }

            RowLayout {
                id: dialogButtonsRowLayout
                Layout.bottomMargin: dialogPadding
                Layout.leftMargin: dialogPadding
                Layout.rightMargin: dialogPadding
                Layout.alignment: Qt.AlignRight

                DialogButton {
                    buttonText: Translation.tr("Cancel")
                    onClicked: root.canceled()
                }
                DialogButton {
                    buttonText: Translation.tr("OK")
                    onClicked: root.selected(root.selectedValue ?? null)
                }
            }
        }
    }
}
