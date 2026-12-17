import QtQuick
import QtQuick.Layouts

// One card holding several rows separated by thin lines. Rows (SRow) inside it lose their own card look.
//   SGroup { SRow {...} SRow {...} }
Rectangle {
    id: g
    default property alias rows: col.data
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight
    radius: SysTheme.radius
    color: SysTheme.card
    border.width: 1
    border.color: SysTheme.border
    ColumnLayout {
        id: col
        // marks this column so SRow knows it is grouped
        readonly property bool sGroupColumn: true
        width: parent.width
        spacing: 0
    }
}
