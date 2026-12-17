import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    Component.onCompleted: SystemStats.users++
    Component.onDestruction: SystemStats.users--
    readonly property color col: "#bf5af2"
    readonly property real used: SystemStats.diskUsedPercentage
    ColumnLayout {
        anchors.fill: parent
        spacing: 4
        RowLayout {
            spacing: 5
            MaterialSymbol { text: "hard_drive"; iconSize: 15; color: root.col; fill: 1 }
            Text { text: "Диск"; color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            RingGauge {
                id: ring
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height); height: width
                lineWidth: 9
                value: root.used
                color: root.used > 0.9 ? "#ff453a" : root.col
                trackColor: root.track
            }
            Text { anchors.centerIn: ring; text: Math.round(root.used * 100) + "%"; color: root.fg; font.family: root.fontNum; font.pixelSize: 22; font.weight: Font.DemiBold }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: SystemStats.formatBytes(SystemStats.diskTotal - SystemStats.diskUsed) + " свободно"
            color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold
        }
    }
}
