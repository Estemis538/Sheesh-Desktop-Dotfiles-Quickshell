import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

Rectangle {
    id: btn
    property string text: ""
    property string icon: ""
    property bool accent: false
    property bool danger: false
    property bool busy: false
    signal clicked
    implicitHeight: 32
    implicitWidth: row.implicitWidth + 28
    radius: 8
    opacity: enabled ? 1 : 0.45
    color: accent ? (ma.containsMouse ? SysTheme.accentHover : SysTheme.accent)
         : danger ? (ma.containsMouse ? Qt.rgba(0.93, 0.37, 0.35, 0.3) : Qt.rgba(0.93, 0.37, 0.35, 0.18))
         : (ma.pressed ? SysTheme.pressed : ma.containsMouse ? SysTheme.controlHover : SysTheme.control)
    border.width: 0
    border.color: Qt.rgba(1, 1, 1, 0.07)
    Behavior on color { ColorAnimation { duration: 90 } }
    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 7
        MaterialSymbol {
            visible: btn.icon !== "" || btn.busy
            text: btn.busy ? "progress_activity" : btn.icon
            iconSize: 17
            color: btn.accent ? "white" : btn.danger ? "#f08680" : SysTheme.fg
            RotationAnimation on rotation { running: btn.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
        }
        Text {
            visible: btn.text !== ""
            text: btn.text
            color: btn.accent ? "white" : btn.danger ? "#f08680" : SysTheme.fg
            font.family: SysTheme.font
            font.pixelSize: 13
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: if (!btn.busy) btn.clicked()
    }
}
