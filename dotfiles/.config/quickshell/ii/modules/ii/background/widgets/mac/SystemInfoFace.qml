import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    Component.onCompleted: SystemStats.users++
    Component.onDestruction: SystemStats.users--
    RowLayout {
        anchors.fill: parent
        spacing: 16
        Rectangle {
            Layout.preferredWidth: 96; Layout.preferredHeight: 96
            radius: 24
            color: root.track
            IconImage {
                anchors.centerIn: parent
                implicitSize: 60
                source: Quickshell.iconPath(SystemInfo.distroIcon, "computer")
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            Text { Layout.fillWidth: true; text: SystemInfo.distroName; color: root.fg; font.family: root.fontMain; font.pixelSize: 18; font.weight: Font.Bold; elide: Text.ElideRight }
            Text { Layout.fillWidth: true; text: SystemInfo.username + "@" + SystemStats.hostname; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 12; elide: Text.ElideRight }
            Item { Layout.preferredHeight: 6 }
            Repeater {
                model: [
                    ["Ядро", SystemStats.kernel],
                    ["Работает", SystemStats.formatUptime(SystemStats.uptime)],
                    ["Память", (ResourceUsage.memoryTotal / 1048576).toFixed(0) + " ГБ"],
                ]
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Text { text: modelData[0]; color: root.fgFaint; font.family: root.fontMain; font.pixelSize: 11; Layout.preferredWidth: 62 }
                    Text { Layout.fillWidth: true; text: modelData[1]; color: root.fg; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold; elide: Text.ElideRight }
                }
            }
        }
    }
}
