import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    Component.onCompleted: SystemStats.gpuUsers++
    Component.onDestruction: SystemStats.gpuUsers--
    readonly property color col: "#76b900"
    ColumnLayout {
        anchors.fill: parent
        spacing: 4
        RowLayout {
            spacing: 5
            MaterialSymbol { text: "developer_board"; iconSize: 15; color: root.col; fill: 1 }
            Text { Layout.fillWidth: true; text: SystemStats.gpuName || "Видеокарта"; color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold; elide: Text.ElideRight }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            RingGauge {
                id: ring
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height); height: width
                lineWidth: 9
                value: SystemStats.gpuAsleep ? 0 : SystemStats.gpuUtil
                color: root.col
                trackColor: root.track
            }
            Column {
                anchors.centerIn: ring
                MaterialSymbol { anchors.horizontalCenter: parent.horizontalCenter; visible: SystemStats.gpuAsleep || !SystemStats.gpuAvailable; text: SystemStats.gpuAvailable ? "bedtime" : "block"; iconSize: 24; fill: 1; color: root.fgDim }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: !SystemStats.gpuAvailable ? "Нет" : SystemStats.gpuAsleep ? "Спит" : Math.round(SystemStats.gpuUtil * 100) + "%"
                    color: root.fg; font.family: root.fontNum; font.pixelSize: SystemStats.gpuAsleep || !SystemStats.gpuAvailable ? 14 : 22; font.weight: Font.DemiBold
                }
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: !SystemStats.gpuAvailable ? "NVIDIA не найдена" : SystemStats.gpuAsleep ? "Выключена для экономии"
                : Math.round(SystemStats.gpuTemp) + "°C  ·  " + (SystemStats.gpuMemUsed / 1024).toFixed(1) + "/" + (SystemStats.gpuMemTotal / 1024).toFixed(0) + " ГБ"
            color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold
        }
    }
}
