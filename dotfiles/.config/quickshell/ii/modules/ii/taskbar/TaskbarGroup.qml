import QtQuick
import QtQuick.Layouts
import qs.modules.common

// Like the bar's BarGroup, but colored by TaskbarStyle
Item {
    id: root
    property real padding: 5
    implicitWidth: gridLayout.implicitWidth + padding * 2
    implicitHeight: Appearance.sizes.baseBarHeight
    default property alias items: gridLayout.children

    Rectangle {
        anchors {
            fill: parent
            topMargin: 4
            bottomMargin: 4
        }
        color: TaskbarStyle.groupColor
        radius: Appearance.rounding.small
    }

    GridLayout {
        id: gridLayout
        columns: -1
        anchors {
            verticalCenter: parent.verticalCenter
            left: parent.left
            right: parent.right
            margins: root.padding
        }
        columnSpacing: 4
    }
}
