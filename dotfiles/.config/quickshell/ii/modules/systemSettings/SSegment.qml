import QtQuick
import QtQuick.Layouts

// Segmented choice: model [{ value, label }], emits activated(value)
Rectangle {
    id: root
    property var model: []
    property var value
    signal activated(var value)
    implicitHeight: 32
    implicitWidth: rowL.implicitWidth + 6
    radius: 9
    color: SysTheme.field
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.06)
    opacity: enabled ? 1 : 0.4
    RowLayout {
        id: rowL
        anchors.fill: parent
        anchors.margins: 3
        spacing: 2
        Repeater {
            model: root.model
            Rectangle {
                id: seg
                required property var modelData
                readonly property bool cur: seg.modelData.value === root.value
                Layout.fillHeight: true
                implicitWidth: Math.max(64, segText.implicitWidth + 24)
                radius: 7
                color: cur ? Qt.rgba(1, 1, 1, 0.13) : segMa.containsMouse ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                Behavior on color { ColorAnimation { duration: 110 } }
                Text {
                    id: segText
                    anchors.centerIn: parent
                    text: seg.modelData.label
                    color: seg.cur ? SysTheme.fg : SysTheme.fgDim
                    font.family: SysTheme.font
                    font.pixelSize: 13
                }
                MouseArea { id: segMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.activated(seg.modelData.value) }
            }
        }
    }
}
