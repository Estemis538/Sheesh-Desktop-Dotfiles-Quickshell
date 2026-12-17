import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

// Quiet info line (icon + text), for hints under groups
RowLayout {
    id: n
    property string text: ""
    property string icon: "info"
    property color tint: SysTheme.fgFaint
    Layout.fillWidth: true
    Layout.leftMargin: 4
    Layout.topMargin: 4
    spacing: 8
    MaterialSymbol { text: n.icon; iconSize: 15; color: n.tint; Layout.alignment: Qt.AlignTop; Layout.topMargin: 1 }
    Text { Layout.fillWidth: true; text: n.text; color: SysTheme.fgFaint; font.family: SysTheme.font; font.pixelSize: 12; wrapMode: Text.Wrap }
}
