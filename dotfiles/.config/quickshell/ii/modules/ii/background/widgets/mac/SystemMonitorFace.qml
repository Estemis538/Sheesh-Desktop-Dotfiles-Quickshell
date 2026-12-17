import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    Component.onCompleted: SystemStats.users++
    Component.onDestruction: SystemStats.users--
    readonly property var gauges: [
        ["ЦП", ResourceUsage.cpuUsage, "#0a84ff"],
        ["ОЗУ", ResourceUsage.memoryUsedPercentage, "#30d158"],
        ["Подкачка", ResourceUsage.swapUsedPercentage, "#ff9f0a"],
        ["Диск", SystemStats.diskUsedPercentage, "#bf5af2"],
    ]
    ColumnLayout {
        anchors.fill: parent
        spacing: 10
        RowLayout {
            spacing: 5
            MaterialSymbol { text: "monitor_heart"; iconSize: 15; color: "#ff375f"; fill: 1 }
            Text { text: "Монитор системы"; color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold }
            Item { Layout.fillWidth: true }
            Text { text: SystemStats.cpuTemp > 0 ? Math.round(SystemStats.cpuTemp) + "°C" : ""; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 96
            spacing: 4
            Repeater {
                model: root.gauges
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: 4
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 66; Layout.preferredHeight: 66
                        RingGauge { anchors.fill: parent; lineWidth: 7; value: modelData[1]; color: modelData[2]; trackColor: root.track }
                        Text { anchors.centerIn: parent; text: Math.round(modelData[1] * 100) + "%"; color: root.fg; font.family: root.fontNum; font.pixelSize: 14; font.weight: Font.DemiBold }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: modelData[0]; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold }
                }
            }
        }
        // large: graphs
        ColumnLayout {
            visible: root.isLarge
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 4
            RowLayout {
                Text { text: "Процессор"; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold }
                Item { Layout.fillWidth: true }
                Text { text: SystemStats.cpuFreq > 0 ? SystemStats.cpuFreq.toFixed(1) + " ГГц" : ""; color: root.fgFaint; font.family: root.fontMain; font.pixelSize: 10 }
            }
            Sparkline { Layout.fillWidth: true; Layout.fillHeight: true; values: ResourceUsage.cpuUsageHistory; maxValue: 1; color: "#0a84ff" }
            RowLayout {
                Text { text: "Сеть"; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold }
                Item { Layout.fillWidth: true }
                Text { text: "↓ " + SystemStats.formatSpeed(SystemStats.netDown) + "   ↑ " + SystemStats.formatSpeed(SystemStats.netUp); color: root.fgFaint; font.family: root.fontMain; font.pixelSize: 10 }
            }
            Sparkline { Layout.fillWidth: true; Layout.fillHeight: true; values: SystemStats.netDownHistory; maxValue: 0; color: "#30d158" }
            Text { text: "Работает " + SystemStats.formatUptime(SystemStats.uptime); color: root.fgFaint; font.family: root.fontMain; font.pixelSize: 10 }
        }
    }
}
