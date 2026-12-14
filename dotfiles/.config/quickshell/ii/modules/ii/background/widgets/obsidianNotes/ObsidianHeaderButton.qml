import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: hb
    property string icon: ""
    property color iconColor: Appearance.colors.colSubtext
    signal clicked
    implicitWidth: 28
    implicitHeight: 28
    radius: 14
    color: hbMouse.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"
    MaterialSymbol {
        anchors.centerIn: parent
        text: hb.icon
        iconSize: 16
        color: hb.iconColor
    }
    MouseArea {
        id: hbMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: hb.clicked()
    }
}
