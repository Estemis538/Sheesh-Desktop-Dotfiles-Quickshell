import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    readonly property int secsLeft: TimerService.pomodoroSecondsLeft
    readonly property int lap: Math.max(1, TimerService.pomodoroLapDuration)
    readonly property color ringColor: TimerService.pomodoroBreak ? "#30d158" : "#ff453a"
    function mmss(s) { const m = Math.floor(s / 60), x = s % 60; return m + ":" + (x < 10 ? "0" : "") + x; }
    RingGauge {
        id: ring
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: -4
        width: 100; height: 100
        lineWidth: 9
        value: root.secsLeft / root.lap
        color: root.ringColor
        trackColor: root.track
    }
    Column {
        anchors.centerIn: ring
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.mmss(root.secsLeft); color: root.fg; font.family: root.fontNum; font.pixelSize: 23; font.weight: Font.DemiBold }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: TimerService.pomodoroLongBreak ? "Длинный перерыв" : TimerService.pomodoroBreak ? "Перерыв" : "Фокус"
            color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold
        }
    }
    Row {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: -4
        spacing: 10
        Rectangle {
            width: 30; height: 30; radius: 15
            color: playMouse.containsMouse ? Qt.lighter(root.ringColor, 1.15) : root.ringColor
            MaterialSymbol { anchors.centerIn: parent; text: TimerService.pomodoroRunning ? "pause" : "play_arrow"; iconSize: 20; fill: 1; color: "white" }
            MouseArea { id: playMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: TimerService.togglePomodoro() }
        }
        Rectangle {
            width: 30; height: 30; radius: 15
            color: root.track
            MaterialSymbol { anchors.centerIn: parent; text: "restart_alt"; iconSize: 18; color: root.fg }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: TimerService.resetPomodoro() }
        }
    }
}
