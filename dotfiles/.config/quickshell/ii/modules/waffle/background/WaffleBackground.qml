pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.widgets.widgetCanvas
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtMultimedia

import qs.modules.ii.background.widgets
import qs.modules.ii.background.widgets.clock
import qs.modules.ii.background.widgets.weather

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: panelRoot
        required property var modelData

        screen: modelData
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "quickshell:background"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"

        property bool wallpaperIsVideo: Config.options.background.wallpaperPath.endsWith(".mp4") || Config.options.background.wallpaperPath.endsWith(".webm") || Config.options.background.wallpaperPath.endsWith(".mkv") || Config.options.background.wallpaperPath.endsWith(".avi") || Config.options.background.wallpaperPath.endsWith(".mov")
        property string wallpaperPath: Config.options.background.wallpaperPath

        Item {
            anchors.fill: parent

            StyledImage {
                anchors.fill: parent
                visible: !panelRoot.wallpaperIsVideo
                source: panelRoot.wallpaperIsVideo ? "" : panelRoot.wallpaperPath
                fillMode: Image.PreserveAspectCrop
            }

            MediaPlayer {
                id: player
                source: !panelRoot.wallpaperIsVideo ? "" : panelRoot.wallpaperPath
                audioOutput: null
                videoOutput: videoOut
                loops: MediaPlayer.Infinite

                onSourceChanged: {
                    if (source !== "") {
                        play();
                    }
                }
                onPlaybackStateChanged: {
                    if (playbackState === MediaPlayer.StoppedState && source !== "") {
                        play();
                    }
                }
                Component.onCompleted: {
                    if (source !== "") {
                        play();
                    }
                }
            }

            VideoOutput {
                id: videoOut
                anchors.fill: parent
                visible: panelRoot.wallpaperIsVideo
                fillMode: VideoOutput.PreserveAspectCrop
            }
        }
    }
}
