import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

MacCard {
    id: root
    Component.onCompleted: CavaService.users++
    Component.onDestruction: CavaService.users--
    readonly property var points: CavaService.visualizerPoints
    readonly property int bars: isLarge ? 32 : 28
    ColumnLayout {
        anchors.fill: parent
        spacing: 8
        RowLayout {
            MaterialSymbol { text: "equalizer"; iconSize: 16; color: "#ff375f"; fill: 1 }
            Text { Layout.fillWidth: true; text: MprisController.activePlayer?.trackTitle || "Визуализатор"; color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold; elide: Text.ElideRight }
            Text { text: MprisController.isPlaying ? "" : "пауза"; color: root.fgFaint; font.family: root.fontMain; font.pixelSize: 11 }
        }
        Row {
            id: barRow
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 3
            Repeater {
                model: root.bars
                Item {
                    id: bar
                    required property int index
                    width: (barRow.width - barRow.spacing * (root.bars - 1)) / root.bars
                    height: barRow.height
                    readonly property real raw: {
                        const p = root.points;
                        if (!p || p.length === 0) return 0;
                        const i = Math.floor(index / root.bars * p.length);
                        return Math.min(1, (p[i] ?? 0) / 1000);
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(width, parent.height * bar.raw)
                        Behavior on height { NumberAnimation { duration: 90 } }
                        radius: width / 2
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.hsla(0.95 - bar.index / root.bars * 0.25, 0.85, 0.65, 1) }
                            GradientStop { position: 1; color: Qt.hsla(0.75 - bar.index / root.bars * 0.2, 0.8, 0.55, 1) }
                        }
                    }
                }
            }
        }
    }
}
