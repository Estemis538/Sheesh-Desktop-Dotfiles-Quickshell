import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    Component.onCompleted: SystemStats.users++
    Component.onDestruction: SystemStats.users--
    readonly property color col: "#0a84ff"
    readonly property real cpu: ResourceUsage.cpuUsage
    RowLayout {
        anchors.fill: parent
        spacing: 16
        ColumnLayout {
            Layout.preferredWidth: root.isSmall ? parent.width : 130
            Layout.fillHeight: true
            spacing: 4
            RowLayout {
                spacing: 5
                MaterialSymbol { text: "memory"; iconSize: 15; color: root.col; fill: 1 }
                Text { text: "Процессор"; color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold }
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                RingGauge {
                    id: ring
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height); height: width
                    lineWidth: 9
                    value: root.cpu
                    color: root.cpu > 0.85 ? "#ff453a" : root.col
                    trackColor: root.track
                }
                Text { anchors.centerIn: ring; text: Math.round(root.cpu * 100) + "%"; color: root.fg; font.family: root.fontNum; font.pixelSize: 22; font.weight: Font.DemiBold }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: [SystemStats.cpuTemp > 0 ? Math.round(SystemStats.cpuTemp) + "°C" : "", SystemStats.cpuFreq > 0 ? SystemStats.cpuFreq.toFixed(1) + " ГГц" : ""].filter(x => x).join("  ·  ")
                color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold
            }
        }
        ColumnLayout {
            visible: !root.isSmall
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 4
            RowLayout {
                Text { text: "История"; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold }
                Item { Layout.fillWidth: true }
                Text { text: "Нагрузка " + SystemStats.loadAvg; color: root.fgFaint; font.family: root.fontMain; font.pixelSize: 10 }
            }
            Sparkline {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: ResourceUsage.cpuUsageHistory
                maxValue: 1
                color: root.col
            }
            RowLayout {
                Text { text: "Темп."; color: root.fgFaint; font.family: root.fontMain; font.pixelSize: 10 }
                Text { text: SystemStats.cpuTemp > 0 ? Math.round(SystemStats.cpuTemp) + "°C" : "—"; color: SystemStats.cpuTemp > 85 ? "#ff453a" : root.fg; font.family: root.fontMain; font.pixelSize: 12; font.weight: Font.DemiBold }
                Item { Layout.fillWidth: true }
                Text { text: "Макс."; color: root.fgFaint; font.family: root.fontMain; font.pixelSize: 10 }
                Text { text: ResourceUsage.maxAvailableCpuString; color: root.fg; font.family: root.fontMain; font.pixelSize: 12; font.weight: Font.DemiBold }
            }
        }
    }
}
