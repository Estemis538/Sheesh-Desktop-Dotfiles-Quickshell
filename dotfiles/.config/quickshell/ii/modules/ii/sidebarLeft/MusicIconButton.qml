import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

// Round icon button for the sidebar music tab (light-on-dark)
Rectangle {
    id: btn
    property string icon
    property real size: 40
    property real iconSize: 24
    property bool highlighted: false
    property color accent: "#ffffff"
    signal clicked()
    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    opacity: enabled ? 1 : 0.35
    color: highlighted ? ColorUtils.transparentize(accent, 0.75) : (btnMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : "transparent")
    Behavior on color { ColorAnimation { duration: 120 } }
    MaterialSymbol {
        anchors.centerIn: parent
        text: btn.icon
        iconSize: btn.iconSize
        fill: btn.highlighted ? 1 : 0
        color: btn.highlighted ? btn.accent : "#ffffff"
    }
    MouseArea {
        id: btnMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
