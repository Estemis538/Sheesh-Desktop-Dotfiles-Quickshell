import QtQuick
import QtQuick.Layouts

// Thin usage bar (0..1)
Rectangle {
    id: bar
    property real value: 0
    property color fill: value > 0.9 ? SysTheme.danger : value > 0.75 ? SysTheme.warn : SysTheme.accent
    implicitWidth: 180
    implicitHeight: 6
    radius: height / 2
    color: Qt.rgba(1, 1, 1, 0.1)
    Rectangle {
        width: Math.max(parent.height, parent.width * Math.min(1, Math.max(0, bar.value)))
        height: parent.height
        radius: parent.radius
        color: bar.fill
        visible: bar.value > 0
        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    }
}
