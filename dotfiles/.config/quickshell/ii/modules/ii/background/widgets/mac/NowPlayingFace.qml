import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    padding: isSmall ? 14 : 16
    readonly property var player: MprisController.activePlayer
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property string title: player?.trackTitle || "Ничего не играет"
    readonly property string artist: player?.trackArtist || (player ? "" : "Запустите плеер")
    readonly property bool playing: MprisController.isPlaying
    property real pos: 0
    readonly property real len: player?.length ?? 0
    Timer { interval: 1000; running: root.visible && !!root.player; repeat: true; triggeredOnStart: true; onTriggered: root.pos = root.player?.position ?? 0 }
    function fmt(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + (s % 60); }
    customBg: art !== "" ? "#1a1a1e" : "transparent"
    readonly property color tfg: art !== "" ? "white" : fg
    readonly property color tdim: art !== "" ? Qt.rgba(1, 1, 1, 0.65) : fgDim

    // blurred cover as background
    Item {
        parent: root
        anchors.fill: parent
        visible: root.art !== ""
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: bgMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
        Image {
            id: bgArt
            anchors.fill: parent
            source: root.art
            fillMode: Image.PreserveAspectCrop
            visible: false
            asynchronous: true
            sourceSize.width: 200
            sourceSize.height: 200
        }
        MultiEffect {
            anchors.fill: parent
            source: bgArt
            blurEnabled: true
            blur: 1
            blurMax: 56
            saturation: 0.3
            brightness: -0.25
        }
    }
    Rectangle { id: bgMask; parent: root; anchors.fill: parent; radius: root.radius; visible: false; layer.enabled: true }

    component Btn: Item {
        id: btn
        property string icon: ""
        property real sz: 26
        property bool primary: false
        signal clicked
        implicitWidth: sz + 8
        implicitHeight: sz + 8
        Rectangle {
            anchors.centerIn: parent
            width: parent.width; height: width; radius: width / 2
            visible: btn.primary
            color: Qt.rgba(1, 1, 1, bm.containsMouse ? 0.32 : 0.22)
        }
        MaterialSymbol { anchors.centerIn: parent; text: btn.icon; iconSize: btn.sz; fill: 1; color: root.tfg; opacity: bm.containsMouse ? 1 : 0.92 }
        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
    }

    // ── small ──
    ColumnLayout {
        visible: root.isSmall
        anchors.fill: parent
        spacing: 2
        RowLayout {
            Layout.fillWidth: true
            RoundImage {
                Layout.preferredWidth: 58; Layout.preferredHeight: 58
                source: root.art; radius: 10
                Rectangle { anchors.fill: parent; radius: 10; color: root.track; visible: !parent.ready
                    MaterialSymbol { anchors.centerIn: parent; text: "music_note"; iconSize: 28; color: root.fgDim } }
            }
            Item { Layout.fillWidth: true }
            Btn { Layout.alignment: Qt.AlignTop; icon: root.playing ? "pause" : "play_arrow"; sz: 24; primary: true; onClicked: MprisController.togglePlaying() }
        }
        Item { Layout.fillHeight: true }
        Text { Layout.fillWidth: true; text: root.title; color: root.tfg; font.family: root.fontMain; font.pixelSize: 14; font.weight: Font.Bold; elide: Text.ElideRight }
        Text { Layout.fillWidth: true; text: root.artist; color: root.tdim; font.family: root.fontMain; font.pixelSize: 12; elide: Text.ElideRight }
    }

    // ── medium ──
    RowLayout {
        visible: root.size === "medium"
        anchors.fill: parent
        spacing: 16
        RoundImage {
            Layout.preferredWidth: 138; Layout.preferredHeight: 138
            source: root.art; radius: 14
            Rectangle { anchors.fill: parent; radius: 14; color: root.track; visible: !parent.ready
                MaterialSymbol { anchors.centerIn: parent; text: "music_note"; iconSize: 54; color: root.fgDim } }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { Layout.fillWidth: true; text: root.title; color: root.tfg; font.family: root.fontMain; font.pixelSize: 16; font.weight: Font.Bold; elide: Text.ElideRight }
            Text { Layout.fillWidth: true; text: root.artist; color: root.tdim; font.family: root.fontMain; font.pixelSize: 13; elide: Text.ElideRight }
            Item { Layout.fillHeight: true }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.2)
                Rectangle { width: parent.width * (root.len > 0 ? Math.min(1, root.pos / root.len) : 0); height: parent.height; radius: 2; color: root.tfg }
            }
            RowLayout {
                Text { text: root.fmt(root.pos); color: root.tdim; font.family: root.fontMain; font.pixelSize: 10 }
                Item { Layout.fillWidth: true }
                Text { text: root.len > 0 ? "-" + root.fmt(root.len - root.pos) : ""; color: root.tdim; font.family: root.fontMain; font.pixelSize: 10 }
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 14
                Btn { icon: "skip_previous"; onClicked: MprisController.previous() }
                Btn { icon: root.playing ? "pause" : "play_arrow"; sz: 30; onClicked: MprisController.togglePlaying() }
                Btn { icon: "skip_next"; onClicked: MprisController.next() }
            }
        }
    }

    // ── large ──
    ColumnLayout {
        visible: root.isLarge
        anchors.fill: parent
        spacing: 8
        RoundImage {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 196; Layout.preferredHeight: 196
            source: root.art; radius: 18
            Rectangle { anchors.fill: parent; radius: 18; color: root.track; visible: !parent.ready
                MaterialSymbol { anchors.centerIn: parent; text: "music_note"; iconSize: 80; color: root.fgDim } }
        }
        Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: root.title; color: root.tfg; font.family: root.fontMain; font.pixelSize: 17; font.weight: Font.Bold; elide: Text.ElideRight }
        Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: root.artist; color: root.tdim; font.family: root.fontMain; font.pixelSize: 13; elide: Text.ElideRight; Layout.topMargin: -6 }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.2)
            Rectangle { width: parent.width * (root.len > 0 ? Math.min(1, root.pos / root.len) : 0); height: parent.height; radius: 2; color: root.tfg }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 26
            Btn { icon: "skip_previous"; sz: 30; onClicked: MprisController.previous() }
            Btn { icon: root.playing ? "pause" : "play_arrow"; sz: 40; onClicked: MprisController.togglePlaying() }
            Btn { icon: "skip_next"; sz: 30; onClicked: MprisController.next() }
        }
    }
}
