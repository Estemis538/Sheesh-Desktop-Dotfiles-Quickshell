import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

// Card with a header row that unfolds more rows below it
Rectangle {
    id: root
    property string icon: ""
    property color iconColor: SysTheme.fgDim
    property string title: ""
    property string subtitle: ""
    property bool expanded: false
    default property alias body: bodyCol.data
    // control shown in the header row (e.g. a switch): headerControl: Component { SToggle {} }
    property Component headerControl: null
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight
    radius: SysTheme.radius
    color: SysTheme.card
    border.width: 1
    border.color: SysTheme.border
    clip: true
    Behavior on implicitHeight { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    ColumnLayout {
        id: col
        readonly property bool sGroupColumn: true
        width: parent.width
        spacing: 0
        SRow {
            icon: root.icon
            iconColor: root.iconColor
            title: root.title
            subtitle: root.subtitle
            clickable: true
            chevronIcon: root.expanded ? "expand_less" : "expand_more"
            onClicked: root.expanded = !root.expanded
            Loader { active: root.headerControl !== null; sourceComponent: root.headerControl }
        }
        Rectangle {
            visible: root.expanded
            Layout.fillWidth: true
            implicitHeight: 1
            color: SysTheme.divider
        }
        ColumnLayout {
            id: bodyCol
            visible: root.expanded
            Layout.fillWidth: true
            Layout.leftMargin: root.icon !== "" ? 54 : 16
            Layout.rightMargin: 14
            Layout.topMargin: 6
            Layout.bottomMargin: 8
            spacing: 2
        }
    }
}
