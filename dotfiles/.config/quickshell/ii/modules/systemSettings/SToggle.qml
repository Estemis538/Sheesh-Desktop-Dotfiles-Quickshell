import QtQuick
import QtQuick.Layouts

// Switch. Controlled: set `checked`, react to toggled(value).
RowLayout {
    id: root
    property bool checked: false
    property bool showLabel: false
    property bool busy: false
    signal toggled(bool value)
    spacing: 10
    opacity: enabled ? 1 : 0.4
    Text {
        visible: root.showLabel
        text: root.checked ? "Вкл." : "Выкл."
        color: SysTheme.fgDim
        font.family: SysTheme.font
        font.pixelSize: 13
    }
    Rectangle {
        implicitWidth: 40
        implicitHeight: 24
        radius: 12
        color: root.checked ? (ma.containsMouse ? SysTheme.accentHover : SysTheme.accent) : (ma.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.14))
        Behavior on color { ColorAnimation { duration: 140 } }
        Rectangle {
            width: ma.pressed ? 23 : 18
            height: 18
            radius: 9
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - 3 : 3
            color: "white"
            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 100 } }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled(!root.checked)
        }
    }
}
