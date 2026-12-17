import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    padding: isSmall ? 12 : 16
    readonly property var player: MprisController.activePlayer
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property bool playing: MprisController.isPlaying

    RowLayout {
        anchors.fill: parent
        spacing: 18
        Item {
            id: discBox
            Layout.preferredWidth: root.isSmall ? parent.width : 138
            Layout.fillHeight: true
            Item {
                id: disc
                width: Math.min(discBox.width, discBox.height) * (root.isSmall ? 0.9 : 1)
                height: width
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: root.isSmall ? -6 : 0
                NumberAnimation on rotation {
                    from: 0; to: 360; duration: 5000
                    loops: Animation.Infinite
                    running: true
                    paused: !root.playing || !root.visible
                }
                Rectangle { anchors.fill: parent; radius: width / 2; color: "#111114"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.1) }
                Repeater {
                    model: 7
                    Rectangle {
                        required property int index
                        anchors.centerIn: parent
                        width: disc.width * (0.92 - index * 0.06); height: width; radius: width / 2
                        color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.05 + (index % 2) * 0.03)
                    }
                }
                RoundImage {
                    anchors.centerIn: parent
                    width: disc.width * 0.4; height: width
                    radius: width / 2
                    source: root.art
                    Rectangle { anchors.fill: parent; radius: width / 2; color: "#ff375f"; visible: !parent.ready }
                }
                Rectangle { anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: "#d0d0d0" }
            }
            // static sheen
            Rectangle {
                anchors.fill: disc
                radius: width / 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.07) }
                    GradientStop { position: 0.55; color: "transparent" }
                }
                rotation: 35
            }
            // tonearm
            Item {
                x: disc.x + disc.width * 0.86
                y: disc.y - 2
                width: 10; height: disc.height * 0.62
                transformOrigin: Item.Top
                rotation: root.playing ? 24 : 6
                Behavior on rotation { NumberAnimation { duration: 600; easing.type: Easing.OutBack } }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 3; height: parent.height; radius: 1.5; color: "#c8c8cc" }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; width: 9; height: 14; radius: 2; color: "#8e8e93" }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 12; height: 12; radius: 6; color: "#636366" }
            }
            MouseArea { anchors.fill: disc; cursorShape: Qt.PointingHandCursor; onClicked: MprisController.togglePlaying() }
        }
        ColumnLayout {
            visible: !root.isSmall
            Layout.fillWidth: true
            spacing: 2
            Text { Layout.fillWidth: true; text: root.player?.trackTitle || "Ничего не играет"; color: root.fg; font.family: root.fontMain; font.pixelSize: 15; font.weight: Font.Bold; elide: Text.ElideRight }
            Text { Layout.fillWidth: true; text: root.player?.trackArtist ?? ""; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 12; elide: Text.ElideRight }
            Item { Layout.fillHeight: true }
            RowLayout {
                spacing: 14
                Repeater {
                    model: [["skip_previous", 24], [root.playing ? "pause" : "play_arrow", 32], ["skip_next", 24]]
                    MaterialSymbol {
                        required property var modelData
                        required property int index
                        text: modelData[0]; iconSize: modelData[1]; fill: 1; color: root.fg
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                            onClicked: index === 0 ? MprisController.previous() : index === 1 ? MprisController.togglePlaying() : MprisController.next()
                        }
                    }
                }
            }
        }
    }
}
