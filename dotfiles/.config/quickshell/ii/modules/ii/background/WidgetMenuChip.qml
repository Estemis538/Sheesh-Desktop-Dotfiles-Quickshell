import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: chip
    property string label: ""
    property bool active: false
    signal picked
    implicitWidth: chipText.implicitWidth + 16
    implicitHeight: 26
    radius: 13
    color: active ? Appearance.colors.colPrimary : chipMouse.containsMouse ? Appearance.colors.colLayer2 : Appearance.colors.colLayer1
    StyledText {
        id: chipText
        anchors.centerIn: parent
        text: chip.label
        font.pixelSize: 12
        color: chip.active ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
    }
    MouseArea {
        id: chipMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.picked()
    }
}
