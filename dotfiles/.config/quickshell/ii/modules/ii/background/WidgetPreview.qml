pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.clock
import qs.modules.ii.background.widgets.weather
import qs.modules.ii.background.widgets.screenTime
import qs.modules.ii.background.widgets.squareClock
import qs.modules.ii.background.widgets.weatherCard
import qs.modules.ii.background.widgets.photo
import qs.modules.ii.background.widgets.mac

// Natural-size preview of a gallery item (scale it to fit a tile from outside)
Item {
    id: root
    required property var item
    property int screenWidth: 1920
    property int screenHeight: 1080

    implicitWidth: loader.item ? loader.item.implicitWidth : 170
    implicitHeight: loader.item ? loader.item.implicitHeight : 170

    readonly property var widgets: Config.options.background.widgets
    readonly property string kind: item?.inst || item?.instId ? "instance" : item?.photo || item?.photoId ? "photo" : (item?.config ?? "")

    Loader {
        id: loader
        anchors.centerIn: parent
        sourceComponent: {
            switch (root.kind) {
            case "instance": return instanceC;
            case "squareClock": return squareClockC;
            case "weatherCard": return weatherCardC;
            case "photo": return photoC;
            case "clock": return clockC;
            case "weather": return weatherC;
            case "screenTime": return screenTimeC;
            case "music": return musicMockC;
            case "musicWaves": return wavesMockC;
            case "obsidianNotes": return notesMockC;
            case "desktopHub": return hubMockC;
            default: return genericC;
            }
        }
    }

    Component {
        id: instanceC
        // disabled: buttons inside faces must not steal the tile drag
        Item {
            enabled: false
            implicitWidth: iface.implicitWidth
            implicitHeight: iface.implicitHeight
            InstanceFace {
                id: iface
                anchors.fill: parent
                type: root.item?.type ?? ""
                size: root.item?.variant?.size ?? "small"
                opts: DesktopWidgets.optsFor(root.item?.instId ? DesktopWidgets.instanceById(root.item.instId) : { type: root.item?.type })
            }
        }
    }
    Component {
        id: squareClockC
        SquareClockFace {
            size: 170
            theme: root.widgets.squareClock.theme
            use24h: root.widgets.squareClock.use24h
            secondsTicks: root.widgets.squareClock.secondsTicks
            showDate: root.widgets.squareClock.showDate
            radius: Math.min(root.widgets.squareClock.borderRadius, 85)
        }
    }
    Component {
        id: weatherCardC
        WeatherCardFace {
            size: root.item?.variant?.size ?? "wide"
            theme: root.widgets.weatherCard.theme
            cityLabel: root.widgets.weatherCard.cityLabel
            radius: root.widgets.weatherCard.borderRadius
        }
    }
    Component {
        id: photoC
        PhotoFace {
            // empty frame templates show the wallpaper as a sample picture
            readonly property string wp: Config.options.background.wallpaperPath
            readonly property bool wpIsImage: /\.(png|jpe?g|webp|avif|bmp)$/i.test(wp)
            path: root.item?.path || (root.item?.photo && wpIsImage ? wp : "")
            size: root.item?.variant?.size ?? "small"
            placeholderHint: false
        }
    }
    Component {
        id: clockC
        ClockWidget {
            previewMode: true
            x: 0; y: 0
            screenWidth: root.screenWidth; screenHeight: root.screenHeight
            scaledScreenWidth: root.screenWidth; scaledScreenHeight: root.screenHeight
            wallpaperScale: 1
        }
    }
    Component {
        id: weatherC
        WeatherWidget {
            previewMode: true
            x: 0; y: 0
            screenWidth: root.screenWidth; screenHeight: root.screenHeight
            scaledScreenWidth: root.screenWidth; scaledScreenHeight: root.screenHeight
            wallpaperScale: 1
        }
    }
    Component {
        id: screenTimeC
        ScreenTimeWidget {
            previewMode: true
            x: 0; y: 0
            screenWidth: root.screenWidth; screenHeight: root.screenHeight
            scaledScreenWidth: root.screenWidth; scaledScreenHeight: root.screenHeight
            wallpaperScale: 1
        }
    }

    // ── Light-weight mock-ups for heavy widgets ──
    component MockCard: Rectangle {
        radius: 22
        color: Qt.rgba(0.1, 0.1, 0.13, 0.78)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.1)
        RectangularShadow {
            z: -1
            anchors.fill: parent
            radius: parent.radius
            blur: 22
            offset: Qt.vector2d(0, 5)
            color: Qt.rgba(0, 0, 0, 0.28)
        }
    }
    component Line: Rectangle {
        implicitHeight: 9
        radius: 4.5
        color: Qt.rgba(1, 1, 1, 0.22)
    }

    Component {
        id: musicMockC
        MockCard {
            implicitWidth: 320
            implicitHeight: 140
            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 14
                Rectangle {
                    Layout.preferredWidth: 108
                    Layout.preferredHeight: 108
                    radius: 14
                    gradient: Gradient {
                        GradientStop { position: 0; color: Appearance.colors.colPrimary }
                        GradientStop { position: 1; color: Appearance.colors.colTertiary ?? "#ff6b9a" }
                    }
                    MaterialSymbol { anchors.centerIn: parent; text: "music_note"; iconSize: 44; color: "white"; fill: 1 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { text: MprisController.activePlayer?.trackTitle || "Название трека"; color: "white"; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                    Text { text: MprisController.activePlayer?.trackArtist || "Исполнитель"; color: Qt.rgba(1, 1, 1, 0.6); font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                    Rectangle { Layout.fillWidth: true; implicitHeight: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.18)
                        Rectangle { width: parent.width * 0.4; height: parent.height; radius: 2; color: "white" } }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 16
                        MaterialSymbol { text: "skip_previous"; iconSize: 22; color: "white"; fill: 1 }
                        MaterialSymbol { text: "play_arrow"; iconSize: 28; color: "white"; fill: 1 }
                        MaterialSymbol { text: "skip_next"; iconSize: 22; color: "white"; fill: 1 }
                    }
                }
            }
        }
    }
    Component {
        id: wavesMockC
        Item {
            implicitWidth: 480
            implicitHeight: 170
            Row {
                anchors.centerIn: parent
                spacing: 6
                Repeater {
                    model: 34
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 20 + 110 * Math.abs(Math.sin(index * 0.55) * Math.cos(index * 0.17))
                        radius: 4
                        opacity: 0.35 + 0.65 * Math.sin(Math.PI * index / 33)
                        color: Qt.hsla(0.92 - index * 0.008, 0.75, 0.65, 1)
                    }
                }
            }
        }
    }
    Component {
        id: notesMockC
        MockCard {
            implicitWidth: 300
            implicitHeight: 360
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 14
                RowLayout {
                    MaterialSymbol { text: "edit_note"; iconSize: 24; color: "#c9a7ff" }
                    Text { text: "Заметки"; color: "white"; font.pixelSize: 18; font.weight: Font.DemiBold }
                }
                Repeater {
                    model: 6
                    RowLayout {
                        required property int index
                        spacing: 10
                        Rectangle { width: 16; height: 16; radius: 5; color: index < 2 ? "#c9a7ff" : "transparent"; border.width: 2; border.color: "#c9a7ff" }
                        Line { Layout.preferredWidth: 120 + (index * 37) % 90 }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }
    }
    Component {
        id: hubMockC
        MockCard {
            implicitWidth: 460
            implicitHeight: 420
            GridLayout {
                anchors.fill: parent
                anchors.margins: 18
                columns: 3
                rowSpacing: 12
                columnSpacing: 12
                Repeater {
                    model: ["apps", "bolt", "edit_note", "task_alt", "music_note", "notifications"]
                    Rectangle {
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 16
                        color: Qt.rgba(1, 1, 1, 0.08)
                        MaterialSymbol { anchors.centerIn: parent; text: modelData; iconSize: 40; color: Qt.rgba(1, 1, 1, 0.8) }
                    }
                }
            }
        }
    }
    Component {
        id: genericC
        MockCard {
            implicitWidth: 170
            implicitHeight: 170
            MaterialSymbol { anchors.centerIn: parent; text: root.item?.icon ?? "widgets"; iconSize: 56; color: "white" }
        }
    }
}
