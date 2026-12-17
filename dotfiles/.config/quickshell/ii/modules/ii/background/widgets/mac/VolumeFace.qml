import QtQuick
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    readonly property bool muted: Audio.sink?.audio?.muted ?? false
    readonly property real vol: Audio.value
    RingGauge {
        id: ring
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: 104; height: 104
        lineWidth: 9
        value: root.muted ? 0 : Math.min(1, root.vol)
        color: root.vol > 1 ? "#ff9f0a" : root.accent
        trackColor: root.track
    }
    Column {
        anchors.centerIn: ring
        MaterialSymbol {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.muted ? "volume_off" : root.vol < 0.01 ? "volume_mute" : root.vol < 0.5 ? "volume_down" : "volume_up"
            iconSize: 28; fill: 1; color: root.fg
        }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(root.vol * 100) + "%"; color: root.fg; font.family: root.fontNum; font.pixelSize: 16; font.weight: Font.DemiBold }
    }
    Text {
        anchors.bottom: parent.bottom
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: Audio.sink ? Audio.friendlyDeviceName(Audio.sink) : "Нет устройства"
        color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold
        elide: Text.ElideRight
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Audio.toggleMute()
        onWheel: (w) => {
            if (!Audio.sink?.audio) return;
            const v = Audio.sink.audio.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05);
            Audio.sink.audio.volume = Math.max(0, Math.min(1, v));
        }
    }
}
