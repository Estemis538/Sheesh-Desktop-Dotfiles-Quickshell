import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    readonly property color col: "#30d158"
    readonly property real used: ResourceUsage.memoryUsedPercentage
    function gb(kb) { return (kb / 1048576).toFixed(1); }
    RowLayout {
        anchors.fill: parent
        spacing: 16
        ColumnLayout {
            Layout.preferredWidth: root.isSmall ? parent.width : 130
            Layout.fillHeight: true
            spacing: 4
            RowLayout {
                spacing: 5
                MaterialSymbol { text: "memory_alt"; iconSize: 15; color: root.col; fill: 1 }
                Text { text: "Память"; color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold }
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
                    color: root.used > 0.9 ? "#ff453a" : root.used > 0.75 ? "#ff9f0a" : root.col
                    trackColor: root.track
                }
                Text { anchors.centerIn: ring; text: Math.round(root.used * 100) + "%"; color: root.fg; font.family: root.fontNum; font.pixelSize: 22; font.weight: Font.DemiBold }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.gb(ResourceUsage.memoryUsed) + " из " + root.gb(ResourceUsage.memoryTotal) + " ГБ"
                color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold
            }
        }
        ColumnLayout {
            visible: !root.isSmall
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6
            Repeater {
                model: [
                    ["ОЗУ", ResourceUsage.memoryUsedPercentage, root.gb(ResourceUsage.memoryUsed) + " / " + root.gb(ResourceUsage.memoryTotal) + " ГБ", root.col],
                    ["Подкачка", ResourceUsage.swapUsedPercentage, root.gb(ResourceUsage.swapUsed) + " / " + root.gb(ResourceUsage.swapTotal) + " ГБ", "#ff9f0a"],
                ]
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 3
                    RowLayout {
                        Text { text: modelData[0]; color: root.fg; font.family: root.fontMain; font.pixelSize: 12; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        Text { text: modelData[2]; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 10 }
                    }
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 6; radius: 3; color: root.track
                        Rectangle { width: parent.width * Math.min(1, modelData[1]); height: parent.height; radius: 3; color: modelData[3]
                            Behavior on width { NumberAnimation { duration: 500 } } }
                    }
                }
            }
            Sparkline {
                Layout.fillWidth: true
                Layout.fillHeight: true
                values: ResourceUsage.memoryUsageHistory
                maxValue: 1
                color: root.col
            }
        }
    }
}
