import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Compact "now playing" row - album art, title/artist, transport controls.
 * Lives in a wide rectangular tile next to the Presets hero tile.
 */
Item {
    id: root
    anchors.fill: parent

    property bool showAlbumCover: true
    property string preferredPlayer: "" // MprisPlayer.identity, "" = automatic
    // hideWhenIdle is handled by DesktopHubWidget (it decides whether to
    // load this tile at all), not by this section.

    readonly property bool hasPlayer: MprisController?.activePlayer != null

    function applyPreferredPlayer() {
        if (!root.preferredPlayer) return;
        const match = MprisController.players.find(p => p.identity === root.preferredPlayer);
        if (match && MprisController.activePlayer !== match) MprisController.setActivePlayer(match);
    }

    Component.onCompleted: applyPreferredPlayer()
    onPreferredPlayerChanged: applyPreferredPlayer()
    Connections {
        target: MprisController
        function onPlayersChanged() { root.applyPreferredPlayer(); }
    }

    RowLayout {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        spacing: 10
        visible: root.hasPlayer

        Rectangle {
            visible: root.showAlbumCover
            width: 44
            height: 44
            radius: Appearance.rounding.small
            color: Appearance.colors.colLayer2
            clip: true

            Image {
                anchors.fill: parent
                source: MprisController?.activePlayer?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                visible: status === Image.Ready
            }
            MaterialSymbol {
                anchors.centerIn: parent
                text: "music_note"
                iconSize: 20
                color: Appearance.colors.colSubtext
                visible: (MprisController?.activePlayer?.trackArtUrl ?? "") === ""
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            StyledText {
                Layout.fillWidth: true
                text: MprisController?.activeTrack?.title ?? ""
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                text: MprisController?.activeTrack?.artist ?? ""
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
                elide: Text.ElideRight
            }
        }

        RowLayout {
            spacing: 4

            MaterialSymbol {
                text: "skip_previous"
                iconSize: Appearance.font.pixelSize.larger
                color: MprisController?.canGoPrevious ? Appearance.colors.colOnLayer0 : Appearance.colors.colSubtext
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MprisController.previous()
                }
            }
            MaterialSymbol {
                text: MprisController?.isPlaying ? "pause" : "play_arrow"
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer0
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MprisController.togglePlaying()
                }
            }
            MaterialSymbol {
                text: "skip_next"
                iconSize: Appearance.font.pixelSize.larger
                color: MprisController?.canGoNext ? Appearance.colors.colOnLayer0 : Appearance.colors.colSubtext
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MprisController.next()
                }
            }
        }
    }

    StyledText {
        visible: !root.hasPlayer
        anchors.centerIn: parent
        text: Translation.tr("Nothing playing")
        font.pixelSize: Appearance.font.pixelSize.small
        color: Appearance.colors.colSubtext
    }
}
