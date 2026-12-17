import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

// A plain row inside an SExpander: label ..... controls
RowLayout {
    id: r
    property string title: ""
    property string subtitle: ""
    property string icon: ""
    default property alias trailing: t.data
    Layout.fillWidth: true
    Layout.minimumHeight: 44
    spacing: 12
    MaterialSymbol { visible: r.icon !== ""; text: r.icon; iconSize: 18; color: SysTheme.fgDim }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 1
        Text { Layout.fillWidth: true; text: r.title; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 13; elide: Text.ElideRight }
        Text { Layout.fillWidth: true; visible: r.subtitle !== ""; text: r.subtitle; color: SysTheme.fgDim; font.family: SysTheme.font; font.pixelSize: 11; elide: Text.ElideRight }
    }
    RowLayout { id: t; spacing: 8 }
}
