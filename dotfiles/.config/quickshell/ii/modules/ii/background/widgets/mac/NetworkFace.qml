import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    Component.onCompleted: SystemStats.users++
    Component.onDestruction: SystemStats.users--
    ColumnLayout {
        anchors.fill: parent
        spacing: 2
        RowLayout {
            spacing: 5
            MaterialSymbol { text: Network.materialSymbol; iconSize: 15; color: root.accent; fill: 1 }
            Text { Layout.fillWidth: true; text: Network.networkName || (Network.ethernet ? "Ethernet" : "Нет сети"); color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold; elide: Text.ElideRight }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0
                Text { text: "↓ Загрузка"; color: "#30d158"; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold }
                Text { text: SystemStats.formatSpeed(SystemStats.netDown); color: root.fg; font.family: root.fontNum; font.pixelSize: root.isSmall ? 22 : 24; font.weight: Font.DemiBold }
                Text { visible: root.isSmall; text: "↑ " + SystemStats.formatSpeed(SystemStats.netUp); color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold }
                Sparkline { Layout.fillWidth: true; Layout.fillHeight: true; values: SystemStats.netDownHistory; maxValue: 0; color: "#30d158" }
            }
            ColumnLayout {
                visible: !root.isSmall
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0
                Text { text: "↑ Отдача"; color: "#ff375f"; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold }
                Text { text: SystemStats.formatSpeed(SystemStats.netUp); color: root.fg; font.family: root.fontNum; font.pixelSize: 24; font.weight: Font.DemiBold }
                Sparkline { Layout.fillWidth: true; Layout.fillHeight: true; values: SystemStats.netUpHistory; maxValue: 0; color: "#ff375f" }
            }
        }
    }
}
