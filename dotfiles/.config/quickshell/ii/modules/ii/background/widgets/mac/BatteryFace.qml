import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    readonly property real pct: Battery.percentage
    readonly property color col: Battery.isCharging ? "#30d158" : pct <= 0.1 ? "#ff453a" : pct <= 0.2 ? "#ff9f0a" : "#30d158"
    function hm(s) { if (!s || s <= 0) return ""; const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60); return (h > 0 ? h + " ч " : "") + m + " мин"; }
    readonly property string stateText: !Battery.available ? "Нет батареи"
        : Battery.isCharging ? "Заряжается" + (Battery.timeToFull > 0 ? " · " + hm(Battery.timeToFull) : "")
        : Battery.isPluggedIn ? "Подключено к сети"
        : "От батареи" + (Battery.timeToEmpty > 0 ? " · " + hm(Battery.timeToEmpty) : "")

    // small
    ColumnLayout {
        visible: root.isSmall
        anchors.fill: parent
        spacing: 4
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            RingGauge {
                id: ring
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height); height: width
                lineWidth: 10
                value: root.pct
                color: root.col
                trackColor: root.track
            }
            Column {
                anchors.centerIn: ring
                MaterialSymbol { anchors.horizontalCenter: parent.horizontalCenter; text: Battery.isCharging ? "bolt" : "battery_full"; iconSize: 22; fill: 1; color: root.col }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(root.pct * 100) + "%"; color: root.fg; font.family: root.fontNum; font.pixelSize: 20; font.weight: Font.DemiBold }
            }
        }
        Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: root.stateText; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold; elide: Text.ElideRight }
    }
    // medium
    ColumnLayout {
        visible: !root.isSmall
        anchors.fill: parent
        spacing: 6
        RowLayout {
            MaterialSymbol { text: "battery_full"; iconSize: 15; color: root.col; fill: 1 }
            Text { text: "Батарея"; color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold }
            Item { Layout.fillWidth: true }
            Text { text: Math.round(root.pct * 100) + "%"; color: root.fg; font.family: root.fontNum; font.pixelSize: 30; font.weight: Font.DemiBold }
        }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            Rectangle {
                id: shell
                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                width: parent.width - 8
                radius: 12
                color: "transparent"
                border.width: 2.5
                border.color: root.fgFaint
                Rectangle {
                    x: 5; y: 5
                    height: parent.height - 10
                    width: (parent.width - 10) * root.pct
                    radius: 8
                    color: root.col
                    Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                }
                MaterialSymbol { anchors.centerIn: parent; visible: Battery.isCharging; text: "bolt"; iconSize: 26; fill: 1; color: "white" }
            }
            Rectangle { anchors.left: shell.right; anchors.leftMargin: 2; anchors.verticalCenter: parent.verticalCenter; width: 5; height: 14; radius: 2; color: root.fgFaint }
        }
        Text { text: root.stateText; color: root.fg; font.family: root.fontMain; font.pixelSize: 12; font.weight: Font.DemiBold }
        Text {
            visible: Battery.available
            text: "Мощность " + Math.abs(Battery.energyRate).toFixed(1) + " Вт" + (Battery.health > 0 ? "  ·  Здоровье " + Math.round(Battery.health) + "%" : "")
            color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11
        }
    }
}
