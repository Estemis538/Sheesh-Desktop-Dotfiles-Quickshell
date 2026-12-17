import QtQuick
import QtQuick.Controls

TextField {
    id: f
    implicitHeight: 34
    implicitWidth: 240
    color: SysTheme.fg
    placeholderTextColor: SysTheme.fgFaint
    selectionColor: SysTheme.accent
    selectedTextColor: "white"
    font.family: SysTheme.font
    font.pixelSize: 13
    leftPadding: 12
    rightPadding: 12
    verticalAlignment: TextInput.AlignVCenter
    background: Rectangle {
        radius: 8
        color: SysTheme.field
        border.width: 1
        border.color: f.activeFocus ? SysTheme.accent : Qt.rgba(1, 1, 1, 0.08)
        Behavior on border.color { ColorAnimation { duration: 120 } }
    }
}
