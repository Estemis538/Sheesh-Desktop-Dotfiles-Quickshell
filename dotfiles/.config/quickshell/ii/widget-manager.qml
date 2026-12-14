//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions as CF

ApplicationWindow {
    id: root
    visible: true
    title: "Менеджер виджетов"
    width: 780
    height: 560
    minimumWidth: 780
    minimumHeight: 560
    maximumWidth: 780
    maximumHeight: 560
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.Window

    // ── Drag support ──────────────────────────────────────────────
    property real dragStartX: 0
    property real dragStartY: 0
    MouseArea {
        id: dragArea
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        property real startX: 0
        property real startY: 0
        onPressed: (e) => { startX = e.x; startY = e.y }
        onPositionChanged: (e) => {
            if (pressed) {
                root.x += e.x - startX
                root.y += e.y - startY
            }
        }
    }

    // ── Category model ────────────────────────────────────────────
    property int activeCategory: 0
    readonly property var categories: [
        { icon: "grid_view",        label: "Общее"    },
        { icon: "music_note",       label: "Музыка"   },
        { icon: "schedule",         label: "Время"    },
        { icon: "partly_cloudy_day",label: "Погода"   },
        { icon: "edit_note",        label: "Obsidian" },
        { icon: "memory",           label: "Настройки"},
        { icon: "apps",             label: "Приложение"},
        { icon: "dashboard",        label: "Hub"},
    ]

    // ── Background ────────────────────────────────────────────────
    Rectangle {
        id: bg
        anchors.fill: parent
        radius: 16
        color: "transparent"
        clip: true

        // Deep dark gradient
        Rectangle {
            anchors.fill: parent
            radius: 16
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#12111f" }
                GradientStop { position: 0.5; color: "#0d1229" }
                GradientStop { position: 1.0; color: "#0a0c1a" }
            }
        }

        // Subtle neon glow accent top-left
        Rectangle {
            x: -60; y: -60
            width: 260; height: 260
            radius: 130
            color: "#3a1c6e"
            opacity: 0.35
            layer.enabled: true
            layer.effect: GaussianBlur { radius: 60; samples: 121 }
        }
        Rectangle {
            x: root.width - 180; y: root.height - 160
            width: 220; height: 220
            radius: 110
            color: "#1a3a6e"
            opacity: 0.3
            layer.enabled: true
            layer.effect: GaussianBlur { radius: 60; samples: 121 }
        }

        // Border
        Rectangle {
            anchors.fill: parent
            radius: 16
            color: "transparent"
            border.color: Qt.rgba(1, 1, 1, 0.08)
            border.width: 1
        }

        // ── Layout ────────────────────────────────────────────────
        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Header
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 16
                Layout.topMargin: 14
                Layout.bottomMargin: 10
                spacing: 10

                MaterialSymbol {
                    text: "widgets"
                    iconSize: 22
                    color: "#a78bfa"
                }
                Text {
                    text: "Менеджер виджетов"
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    color: "white"
                    Layout.fillWidth: true
                }
                // Close button
                Rectangle {
                    width: 28; height: 28; radius: 14
                    color: closeHover.containsMouse ? Qt.rgba(1,1,1,0.15) : "transparent"
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "close"
                        iconSize: 16
                        color: Qt.rgba(1,1,1,0.5)
                    }
                    MouseArea {
                        id: closeHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }
            }

            // Category tabs
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                color: Qt.rgba(1, 1, 1, 0.03)
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width; height: 1
                    color: Qt.rgba(1, 1, 1, 0.07)
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    spacing: 0
                    Repeater {
                        model: root.categories
                        delegate: Item {
                            required property var modelData
                            required property int index
                            width: tabContent.implicitWidth + 24
                            height: parent.height
                            property bool active: root.activeCategory === index

                            Rectangle {
                                anchors.fill: parent
                                color: active ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                                radius: 6
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }
                            // Active indicator bar
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: active ? tabContent.implicitWidth + 8 : 0
                                height: 2
                                radius: 1
                                color: "#a78bfa"
                                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                            }

                            Row {
                                id: tabContent
                                anchors.centerIn: parent
                                spacing: 5
                                MaterialSymbol {
                                    text: modelData.icon
                                    iconSize: 15
                                    color: active ? "#a78bfa" : Qt.rgba(1,1,1,0.5)
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: modelData.label
                                    font.pixelSize: 13
                                    color: active ? "white" : Qt.rgba(1,1,1,0.5)
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: root.activeCategory = index
                                cursorShape: Qt.PointingHandCursor
                            }
                        }
                    }
                }
            }

            // Content area
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                // Общее / Музыка (categories 0 and 1 both show music widget)
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 16
                    contentWidth: availableWidth
                    visible: root.activeCategory === 0 || root.activeCategory === 1
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                    ColumnLayout {
                        width: parent.width
                        spacing: 14

                        // ── Music Widget Card ─────────────────────────────
                        MusicWidgetCard { Layout.fillWidth: true }

                        // ── Clock Widget Card (Общее only) ────────────────
                        ClockCard {
                            Layout.fillWidth: true
                            visible: root.activeCategory === 0
                        }

                        // ── Weather Widget Card (Общее only) ──────────────
                        WeatherCard {
                            Layout.fillWidth: true
                            visible: root.activeCategory === 0
                        }

                        // ── Obsidian Widget Card (Общее only) ────────────
                        ObsidianNotesCard {
                            Layout.fillWidth: true
                            visible: root.activeCategory === 0
                        }

                        // ── Screen Time Widget Card (Общее only) ─────────
                        ScreenTimeCard {
                            Layout.fillWidth: true
                            visible: root.activeCategory === 0
                        }
                    }
                }

                // Время
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 16
                    contentWidth: availableWidth
                    visible: root.activeCategory === 2
                    ColumnLayout {
                        width: parent.width
                        spacing: 14
                        ClockCard { Layout.fillWidth: true }
                        ScreenTimeCard { Layout.fillWidth: true }
                    }
                }

                // Погода
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 16
                    contentWidth: availableWidth
                    visible: root.activeCategory === 3
                    ColumnLayout {
                        width: parent.width
                        spacing: 14
                        WeatherCard { Layout.fillWidth: true }
                    }
                }

                // Obsidian Notes
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 16
                    contentWidth: availableWidth
                    visible: root.activeCategory === 4
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ColumnLayout {
                        width: parent.width
                        spacing: 14
                        ObsidianNotesCard { Layout.fillWidth: true }
                    }
                }

                // Hub
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 16
                    contentWidth: availableWidth
                    visible: root.activeCategory === 6
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                    ColumnLayout {
                        width: parent.width
                        spacing: 14

                        HubCard { Layout.fillWidth: true }
                        HubQuickAppsEditor { Layout.fillWidth: true }
                        HubPresetsEditor { Layout.fillWidth: true }
                        HubNotesEditor { Layout.fillWidth: true }
                        HubTasksEditor { Layout.fillWidth: true }
                    }
                }

                // Настройки / Приложение — placeholder
                Item {
                    anchors.centerIn: parent
                    visible: root.activeCategory === 5
                    Column {
                        anchors.centerIn: parent
                        spacing: 12
                        MaterialSymbol {
                            text: root.activeCategory === 4 ? "construction" : "apps"
                            iconSize: 52
                            color: Qt.rgba(1,1,1,0.2)
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        Text {
                            text: "Скоро появятся виджеты"
                            font.pixelSize: 15
                            color: Qt.rgba(1,1,1,0.3)
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // MUSIC WIDGET CARD
    // ══════════════════════════════════════════════════════════════
    component MusicWidgetCard: WidgetCard {
        configEntryName: "music"
        cardIcon: "music_note"
        cardTitle: "Музыкальный виджет"
        cardEnabled: Config.options.background.widgets.music.enable
        onToggleEnabled: (v) => Config.options.background.widgets.music.enable = v
        allWorkspaces: Config.options.background.widgets.music.allWorkspaces
        onToggleAllWorkspaces: (v) => Config.options.background.widgets.music.allWorkspaces = v

        cardContent: Component {
            Item {
                width: parent ? parent.width : 0
                height: musicPlayerLayout.implicitHeight + 8

            // No player placeholder
            Text {
                visible: !MprisController?.activePlayer
                text: "Нет активного медиаплеера"
                color: Qt.rgba(1,1,1,0.35)
                font.pixelSize: 13
                anchors.centerIn: parent
            }

            RowLayout {
                id: musicPlayerLayout
                visible: MprisController?.activePlayer != null
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 14

                // Album art with glassmorphism
                Item {
                    width: 90; height: 90

                    Rectangle {
                        id: previewAlbumArt
                        anchors.fill: parent
                        radius: Config.options.background.widgets.music.albumArtRadius
                        color: Qt.rgba(1,1,1,0.08)
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: previewAlbumArt.width
                                height: previewAlbumArt.height
                                radius: previewAlbumArt.radius
                            }
                        }

                        Image {
                            anchors.fill: parent
                            source: MprisController?.activePlayer?.trackArtUrl ?? ""
                            fillMode: Image.PreserveAspectCrop
                            visible: status === Image.Ready
                        }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "album"
                            iconSize: 36
                            color: Qt.rgba(1,1,1,0.3)
                            visible: (MprisController?.activePlayer?.trackArtUrl ?? "") === "" ||
                                     !(parent.children[0].status === Image.Ready)
                        }
                    }

                    layer.enabled: true
                    layer.effect: DropShadow {
                        color: "#80000000"
                        radius: 10
                        samples: 21
                    }
                }

                // Right side: info + controls
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    // Title
                    Text {
                        Layout.fillWidth: true
                        text: MprisController?.activeTrack?.title ?? "Нет трека"
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: "white"
                        elide: Text.ElideRight
                    }
                    // Artist
                    Text {
                        Layout.fillWidth: true
                        text: MprisController?.activeTrack?.artist ?? ""
                        font.pixelSize: 11
                        color: Qt.rgba(1,1,1,0.55)
                        elide: Text.ElideRight
                    }

                    // Seek bar
                    Item {
                        Layout.fillWidth: true
                        height: 20

                        property real position: MprisController?.activePlayer?.position ?? 0
                        property real duration: MprisController?.activePlayer?.length ?? 1
                        property real progress: duration > 0 ? Math.min(1, position / duration) : 0

                        // Time labels
                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: seekBg.verticalCenter
                            text: formatTime(parent.position)
                            font.pixelSize: 10
                            color: Qt.rgba(1,1,1,0.4)
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: seekBg.verticalCenter
                            text: formatTime(parent.duration)
                            font.pixelSize: 10
                            color: Qt.rgba(1,1,1,0.4)
                        }

                        Rectangle {
                            id: seekBg
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 30
                            anchors.rightMargin: 30
                            anchors.verticalCenter: parent.verticalCenter
                            height: 4
                            radius: 2
                            color: Qt.rgba(1,1,1,0.15)

                            Rectangle {
                                width: parent.width * parent.parent.parent.progress
                                height: parent.height
                                radius: parent.radius
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: "#a78bfa" }
                                    GradientStop { position: 1; color: "#60a5fa" }
                                }
                                Behavior on width { NumberAnimation { duration: 500 } }
                            }

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: (e) => {
                                    let frac = Math.max(0, Math.min(1, e.x / seekBg.width))
                                    let dur = MprisController?.activePlayer?.length ?? 0
                                    if (dur > 0 && MprisController?.activePlayer?.positionSupported)
                                        MprisController.activePlayer.position = frac * dur
                                }
                            }
                        }
                    }

                    // Controls
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Item { Layout.fillWidth: true }

                        Repeater {
                            model: [
                                { icon: "skip_previous", action: function() { MprisController.previous() }, enabled: MprisController?.canGoPrevious ?? false },
                                { icon: (MprisController?.isPlaying ? "pause" : "play_arrow"), action: function() { MprisController.togglePlaying() }, enabled: MprisController?.canTogglePlaying ?? false, big: true },
                                { icon: "skip_next", action: function() { MprisController.next() }, enabled: MprisController?.canGoNext ?? false },
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: modelData.big ? 38 : 30
                                height: width
                                radius: width / 2
                                color: {
                                    if (hovered) return Qt.rgba(1,1,1,0.15)
                                    if (!modelData.big) return "transparent"
                                    let base = Config.options.background.widgets.music.buttonColor || "#a78bfa"
                                    let c = Qt.color(base)
                                    return Qt.rgba(c.r, c.g, c.b, 0.25)
                                }
                                opacity: modelData.enabled ? 1 : 0.35
                                property bool hovered: false

                                Behavior on color { ColorAnimation { duration: 120 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    iconSize: modelData.big ? 22 : 18
                                    color: "white"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    hoverEnabled: true
                                    onEntered: parent.hovered = true
                                    onExited: parent.hovered = false
                                    onClicked: if (modelData.enabled) modelData.action()
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }
                }
            }
        }
        }

        // ── Music Widget Customization Section ──
        cardContent2: Component {
            ColumnLayout {
                width: parent ? parent.width : 0
                spacing: 10

                // Coordinate position X / Y
                SettingRow {
                    label: "Координаты (X / Y)"
                    icon: "grid_3x3"
                    RowLayout {
                        spacing: 8
                        Text { text: "X:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.music.x
                            onInputChanged: (val) => Config.options.background.widgets.music.x = val
                        }
                        Text { text: "Y:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.music.y
                            onInputChanged: (val) => Config.options.background.widgets.music.y = val
                        }
                    }
                }

                // Draggable toggle
                SettingRow {
                    label: "Перетаскивание"
                    icon: "open_with"
                    SettingToggle {
                        isOn: Config.options.background.widgets.music.draggable
                        onToggle: Config.options.background.widgets.music.draggable = !Config.options.background.widgets.music.draggable
                    }
                }

                // Show background
                SettingRow {
                    label: "Показывать фон"
                    icon: "texture"
                    SettingToggle {
                        isOn: Config.options.background.widgets.music.showBackground
                        onToggle: Config.options.background.widgets.music.showBackground = !Config.options.background.widgets.music.showBackground
                    }
                }

                SettingRow {
                    label: "Живая музыка"
                    icon: "auto_awesome"
                    SettingToggle {
                        isOn: Config.options.background.widgets.music.liveMusic
                        onToggle: Config.options.background.widgets.music.liveMusic = !Config.options.background.widgets.music.liveMusic
                    }
                }

                // Opacity
                SettingRow {
                    label: "Прозрачность фона"
                    icon: "opacity"
                    SettingSlider {
                        from: 0; to: 100
                        value: Math.round(Config.options.background.widgets.music.opacity * 100)
                        onMoved: (v) => Config.options.background.widgets.music.opacity = v / 100
                        suffix: "%"
                    }
                }

                // Blur
                SettingRow {
                    label: "Размытие (Blur)"
                    icon: "blur_on"
                    SettingSlider {
                        from: 0; to: 60
                        value: Config.options.background.widgets.music.blurRadius
                        onMoved: (v) => Config.options.background.widgets.music.blurRadius = Math.round(v)
                        suffix: "px"
                    }
                }

                // Width
                SettingRow {
                    label: "Ширина"
                    icon: "width"
                    SettingSlider {
                        from: 200; to: 600
                        value: Config.options.background.widgets.music.widgetWidth
                        onMoved: (v) => Config.options.background.widgets.music.widgetWidth = Math.round(v)
                        suffix: "px"
                    }
                }

                // Height
                SettingRow {
                    label: "Высота"
                    icon: "height"
                    SettingSlider {
                        from: 100; to: 400
                        value: Config.options.background.widgets.music.widgetHeight
                        onMoved: (v) => Config.options.background.widgets.music.widgetHeight = Math.round(v)
                        suffix: "px"
                    }
                }

                // Border radius
                SettingRow {
                    label: "Скругление углов"
                    icon: "rounded_corner"
                    SettingSlider {
                        from: 0; to: 50
                        value: Config.options.background.widgets.music.borderRadius
                        onMoved: (v) => Config.options.background.widgets.music.borderRadius = Math.round(v)
                        suffix: "px"
                    }
                }

                SettingRow {
                    label: "Скругление обложки"
                    icon: "album"
                    SettingSlider {
                        from: 0; to: 30
                        value: Config.options.background.widgets.music.albumArtRadius
                        onMoved: (v) => Config.options.background.widgets.music.albumArtRadius = Math.round(v)
                        suffix: "px"
                    }
                }

                // Custom Color
                SettingRow {
                    label: "Цвет фона (Hex)"
                    icon: "palette"
                    Rectangle {
                        width: 130; height: 28; radius: 6
                        color: Qt.rgba(1,1,1,0.08)
                        border.color: Qt.rgba(1,1,1,0.12); border.width: 1
                        TextField {
                            anchors.fill: parent
                            anchors.leftMargin: 8; anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            text: Config.options.background.widgets.music.customColor || ""
                            font.pixelSize: 12; color: "white"
                            placeholderText: "#a78bfa"
                            placeholderTextColor: Qt.rgba(1,1,1,0.3)
                            background: null
                            onTextChanged: Config.options.background.widgets.music.customColor = text
                        }
                    }
                }

                SettingRow {
                    label: "Цвет кнопки Play/Pause (Hex)"
                    icon: "palette"
                    Rectangle {
                        width: 130; height: 28; radius: 6
                        color: Qt.rgba(1,1,1,0.08)
                        border.color: Qt.rgba(1,1,1,0.12); border.width: 1
                        TextField {
                            anchors.fill: parent
                            anchors.leftMargin: 8; anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            text: Config.options.background.widgets.music.buttonColor || ""
                            font.pixelSize: 12; color: "white"
                            placeholderText: "#a78bfa"
                            placeholderTextColor: Qt.rgba(1,1,1,0.3)
                            background: null
                            onTextChanged: Config.options.background.widgets.music.buttonColor = text
                        }
                    }
                }
            }
        }

        function formatTime(us) {
            if (!us || us <= 0) return "0:00"
            let s = Math.floor(us / 1000000)
            let m = Math.floor(s / 60)
            s = s % 60
            return m + ":" + String(s).padStart(2, "0")
        }
    }

    // ══════════════════════════════════════════════════════════════
    // CLOCK CARD
    // ══════════════════════════════════════════════════════════════
    component ClockCard: WidgetCard {
        configEntryName: "clock"
        cardIcon: "schedule"
        cardTitle: "Часы на рабочем столе"
        cardEnabled: Config.options.background.widgets.clock.enable
        onToggleEnabled: (v) => Config.options.background.widgets.clock.enable = v

        cardContent: Component {
            RowLayout {
                width: parent ? parent.width : 0
                spacing: 12

            Text {
                text: "Цвет текста (Hex):"
                font.pixelSize: 13
                color: Qt.rgba(1,1,1,0.7)
            }
            Rectangle {
                width: 160; height: 32; radius: 8
                color: Qt.rgba(1,1,1,0.08)
                border.color: Qt.rgba(1,1,1,0.12)
                border.width: 1
                TextField {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    text: Config.options.background.widgets.clock.customColor || ""
                    font.pixelSize: 13
                    color: "white"
                    placeholderText: "#FFFFFF"
                    placeholderTextColor: Qt.rgba(1, 1, 1, 0.4)
                    background: null
                    onTextChanged: Config.options.background.widgets.clock.customColor = text
                }
            }
            Item { Layout.fillWidth: true }
        }
        }

        cardContent2: Component {
            ColumnLayout {
                width: parent ? parent.width : 0
                spacing: 10

                SettingRow {
                    label: "Координаты (X / Y)"
                    icon: "grid_3x3"
                    RowLayout {
                        spacing: 8
                        Text { text: "X:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.clock.x
                            onInputChanged: (val) => Config.options.background.widgets.clock.x = val
                        }
                        Text { text: "Y:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.clock.y
                            onInputChanged: (val) => Config.options.background.widgets.clock.y = val
                        }
                    }
                }

                SettingRow {
                    label: "Перетаскивание"
                    icon: "open_with"
                    SettingToggle {
                        isOn: Config.options.background.widgets.clock.draggable
                        onToggle: Config.options.background.widgets.clock.draggable = !Config.options.background.widgets.clock.draggable
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // WEATHER CARD
    // ══════════════════════════════════════════════════════════════
    component WeatherCard: WidgetCard {
        configEntryName: "weather"
        cardIcon: "partly_cloudy_day"
        cardTitle: "Погода на рабочем столе"
        cardEnabled: Config.options.background.widgets.weather.enable
        onToggleEnabled: (v) => Config.options.background.widgets.weather.enable = v

        cardContent: Component {
            RowLayout {
                width: parent ? parent.width : 0
                spacing: 12

            Text {
                text: "Цвет фона (Hex):"
                font.pixelSize: 13
                color: Qt.rgba(1,1,1,0.7)
            }
            Rectangle {
                width: 160; height: 32; radius: 8
                color: Qt.rgba(1,1,1,0.08)
                border.color: Qt.rgba(1,1,1,0.12)
                border.width: 1
                TextField {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    text: Config.options.background.widgets.weather.customColor || ""
                    font.pixelSize: 13
                    color: "white"
                    placeholderText: "#FFFFFF"
                    placeholderTextColor: Qt.rgba(1, 1, 1, 0.4)
                    background: null
                    onTextChanged: Config.options.background.widgets.weather.customColor = text
                }
            }
            Item { Layout.fillWidth: true }
        }
        }

        cardContent2: Component {
            ColumnLayout {
                width: parent ? parent.width : 0
                spacing: 10

                SettingRow {
                    label: "Координаты (X / Y)"
                    icon: "grid_3x3"
                    RowLayout {
                        spacing: 8
                        Text { text: "X:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.weather.x
                            onInputChanged: (val) => Config.options.background.widgets.weather.x = val
                        }
                        Text { text: "Y:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.weather.y
                            onInputChanged: (val) => Config.options.background.widgets.weather.y = val
                        }
                    }
                }

                SettingRow {
                    label: "Перетаскивание"
                    icon: "open_with"
                    SettingToggle {
                        isOn: Config.options.background.widgets.weather.draggable
                        onToggle: Config.options.background.widgets.weather.draggable = !Config.options.background.widgets.weather.draggable
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // SCREEN TIME CARD
    // ══════════════════════════════════════════════════════════════
    component ScreenTimeCard: WidgetCard {
        configEntryName: "screenTime"
        cardIcon: "hourglass_top"
        cardTitle: "Экранное время"
        cardEnabled: Config.options.background.widgets.screenTime.enable
        onToggleEnabled: (v) => Config.options.background.widgets.screenTime.enable = v
        allWorkspaces: Config.options.background.widgets.screenTime.allWorkspaces
        onToggleAllWorkspaces: (v) => Config.options.background.widgets.screenTime.allWorkspaces = v

        cardContent: Component {
            ColumnLayout {
                width: parent ? parent.width : 0
                spacing: 10

                SettingRow {
                    label: "Сегодня: " + ScreenTime.formatDuration(ScreenTime.dayTotal(ScreenTime.daysAgoKey(0)))
                    icon: "timer"
                    Rectangle {
                        width: resetText.implicitWidth + 20; height: 28; radius: 8
                        color: resetMouse.containsMouse ? Qt.rgba(1, 0.4, 0.4, 0.25) : Qt.rgba(1,1,1,0.08)
                        Text {
                            id: resetText
                            anchors.centerIn: parent
                            text: "Сбросить сегодня"
                            font.pixelSize: 12
                            color: "white"
                        }
                        MouseArea {
                            id: resetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ScreenTime.resetToday()
                        }
                    }
                }
                SettingRow {
                    label: "Сколько приложений показывать"
                    icon: "format_list_numbered"
                    SettingSlider {
                        from: 3; to: 15
                        value: Config.options.background.widgets.screenTime.topCount
                        onMoved: (v) => Config.options.background.widgets.screenTime.topCount = Math.round(v)
                    }
                }
                SettingRow {
                    label: "Прозрачность фона"
                    icon: "opacity"
                    SettingSlider {
                        from: 0; to: 100
                        value: Math.round(Config.options.background.widgets.screenTime.opacity * 100)
                        onMoved: (v) => Config.options.background.widgets.screenTime.opacity = v / 100
                        suffix: "%"
                    }
                }
            }
        }

        cardContent2: Component {
            ColumnLayout {
                width: parent ? parent.width : 0
                spacing: 10

                SettingRow {
                    label: "Размер (Ш / В)"
                    icon: "aspect_ratio"
                    RowLayout {
                        spacing: 8
                        SettingNumberInput {
                            value: Config.options.background.widgets.screenTime.widgetWidth
                            onInputChanged: (val) => Config.options.background.widgets.screenTime.widgetWidth = val
                        }
                        SettingNumberInput {
                            value: Config.options.background.widgets.screenTime.widgetHeight
                            onInputChanged: (val) => Config.options.background.widgets.screenTime.widgetHeight = val
                        }
                    }
                }
                SettingRow {
                    label: "Координаты (X / Y)"
                    icon: "grid_3x3"
                    RowLayout {
                        spacing: 8
                        SettingNumberInput {
                            value: Config.options.background.widgets.screenTime.x
                            onInputChanged: (val) => Config.options.background.widgets.screenTime.x = val
                        }
                        SettingNumberInput {
                            value: Config.options.background.widgets.screenTime.y
                            onInputChanged: (val) => Config.options.background.widgets.screenTime.y = val
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // OBSIDIAN NOTES CARD
    // ══════════════════════════════════════════════════════════════
    component ObsidianNotesCard: WidgetCard {
        configEntryName: "obsidianNotes"
        cardIcon: "edit_note"
        cardTitle: "Заметки Obsidian на рабочем столе"
        cardEnabled: Config.options.background.widgets.obsidianNotes.enable
        onToggleEnabled: (v) => Config.options.background.widgets.obsidianNotes.enable = v

        cardContent: Component {
            ColumnLayout {
                id: notePicker
                width: parent ? parent.width : 0
                spacing: 10

                readonly property var cfgO: Config.options.background.widgets.obsidianNotes
                // A note path pasted into the vault field still works: cut it down to its folder
                readonly property string vault: {
                    let v = (cfgO.vaultPath || "").trim().replace(/\/+$/, "");
                    if (v.toLowerCase().endsWith(".md"))
                        v = v.substring(0, v.lastIndexOf("/"));
                    return v;
                }
                property var vaults: []
                property var notes: []
                property string filter: ""
                readonly property var shownNotes: {
                    const f = filter.trim().toLowerCase();
                    return f ? notes.filter(n => n.toLowerCase().includes(f)) : notes;
                }
                readonly property bool currentFound: notes.indexOf(cfgO.defaultNote) !== -1

                function rescan() {
                    notesProc.running = false;
                    notesProc.running = true;
                }
                onVaultChanged: rescan()
                Component.onCompleted: {
                    vaultsProc.running = true;
                    rescan();
                }

                Process {
                    id: vaultsProc
                    command: ["python3", "-c", "import json,os\np=os.path.expanduser('~/.config/obsidian/obsidian.json')\nd=json.load(open(p)) if os.path.exists(p) else {}\nprint('\\n'.join(v.get('path','') for v in d.get('vaults',{}).values()))"]
                    stdout: StdioCollector {
                        onStreamFinished: {
                            notePicker.vaults = this.text.split("\n").filter(s => s.length > 0);
                            // No vault configured yet: take the one Obsidian knows about
                            if (!notePicker.vault && notePicker.vaults.length > 0)
                                Config.options.background.widgets.obsidianNotes.vaultPath = notePicker.vaults[0];
                        }
                    }
                }
                Process {
                    id: notesProc
                    command: ["bash", "-c", 'cd "$1" 2>/dev/null && find . -name "*.md" -not -path "./.obsidian/*" -not -path "./.trash/*" -printf "%T@ %P\\n" | sort -rn | cut -d" " -f2-', "_", notePicker.vault]
                    stdout: StdioCollector {
                        onStreamFinished: notePicker.notes = this.text.split("\n").filter(s => s.length > 0)
                    }
                }
                Process {
                    id: browseProc
                    command: ["zenity", "--file-selection", "--directory", "--title=Выбери папку Obsidian Vault", "--filename=" + notePicker.vault + "/"]
                    stdout: StdioCollector {
                        onStreamFinished: {
                            const p = this.text.trim();
                            if (p.length > 0)
                                Config.options.background.widgets.obsidianNotes.vaultPath = p;
                        }
                    }
                }

                // ── Vault ──
                SettingRow {
                    label: "Хранилище (Vault)"
                    icon: "folder"
                    PillButton {
                        text: "Обзор…"
                        icon: "folder_open"
                        onClicked: browseProc.running = true
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        // Vaults known to Obsidian + the configured one
                        model: {
                            const list = notePicker.vaults.slice();
                            if (notePicker.vault && list.indexOf(notePicker.vault) === -1)
                                list.unshift(notePicker.vault);
                            return list;
                        }
                        delegate: PillButton {
                            required property string modelData
                            text: modelData.substring(modelData.lastIndexOf("/") + 1)
                            icon: modelData === notePicker.vault ? "check" : "inventory_2"
                            active: modelData === notePicker.vault
                            onClicked: Config.options.background.widgets.obsidianNotes.vaultPath = modelData
                        }
                    }
                }

                // ── Current note ──
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: 8
                    color: notePicker.currentFound ? Qt.rgba(0.65, 0.55, 0.98, 0.14) : Qt.rgba(1, 0.4, 0.4, 0.12)
                    border.color: notePicker.currentFound ? Qt.rgba(0.65, 0.55, 0.98, 0.35) : Qt.rgba(1, 0.4, 0.4, 0.3)
                    border.width: 1
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8
                        MaterialSymbol {
                            text: notePicker.currentFound ? "task_alt" : "error"
                            iconSize: 18
                            color: notePicker.currentFound ? "#a78bfa" : "#ff8080"
                        }
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideMiddle
                            font.pixelSize: 12
                            color: "white"
                            text: notePicker.currentFound ? "Показывается: " + notePicker.cfgO.defaultNote.replace(/(\.md)+$/i, "") : "Заметка не выбрана или не найдена — выбери из списка ниже"
                        }
                    }
                }

                // ── Search ──
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: 8
                    color: Qt.rgba(1, 1, 1, 0.08)
                    border.color: searchField.activeFocus ? "#a78bfa" : Qt.rgba(1, 1, 1, 0.12)
                    border.width: 1
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 4
                        spacing: 6
                        MaterialSymbol {
                            text: "search"
                            iconSize: 16
                            color: Qt.rgba(1, 1, 1, 0.5)
                        }
                        TextField {
                            id: searchField
                            Layout.fillWidth: true
                            verticalAlignment: TextInput.AlignVCenter
                            font.pixelSize: 12
                            color: "white"
                            placeholderText: "Поиск заметки… (" + notePicker.notes.length + ")"
                            placeholderTextColor: Qt.rgba(1, 1, 1, 0.35)
                            background: null
                            onTextChanged: notePicker.filter = text
                        }
                        PillButton {
                            icon: "refresh"
                            text: ""
                            onClicked: notePicker.rescan()
                        }
                    }
                }

                // ── Note list ──
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 230
                    radius: 10
                    color: Qt.rgba(0, 0, 0, 0.15)
                    border.color: Qt.rgba(1, 1, 1, 0.08)
                    border.width: 1
                    clip: true

                    ListView {
                        id: noteList
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 2
                        clip: true
                        model: notePicker.shownNotes
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: Rectangle {
                            id: noteItem
                            required property string modelData
                            readonly property bool current: modelData === notePicker.cfgO.defaultNote
                            width: noteList.width
                            height: 38
                            radius: 7
                            color: current ? Qt.rgba(0.65, 0.55, 0.98, 0.25) : noteMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.07) : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10
                                MaterialSymbol {
                                    text: noteItem.current ? "check_circle" : "description"
                                    iconSize: 17
                                    color: noteItem.current ? "#a78bfa" : Qt.rgba(1, 1, 1, 0.5)
                                }
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    font.pixelSize: 12
                                    font.bold: noteItem.current
                                    color: "white"
                                    text: noteItem.modelData.substring(noteItem.modelData.lastIndexOf("/") + 1).replace(/(\.md)+$/i, "")
                                }
                                Text {
                                    visible: noteItem.modelData.includes("/")
                                    Layout.maximumWidth: 160
                                    elide: Text.ElideMiddle
                                    font.pixelSize: 10
                                    color: Qt.rgba(1, 1, 1, 0.4)
                                    text: "📁 " + noteItem.modelData.substring(0, noteItem.modelData.lastIndexOf("/"))
                                }
                            }
                            MouseArea {
                                id: noteMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Config.options.background.widgets.obsidianNotes.vaultPath = notePicker.vault;
                                    Config.options.background.widgets.obsidianNotes.defaultNote = noteItem.modelData;
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: noteList.count === 0
                            font.pixelSize: 12
                            color: Qt.rgba(1, 1, 1, 0.45)
                            horizontalAlignment: Text.AlignHCenter
                            text: notePicker.notes.length === 0 ? "В этой папке нет заметок .md\nВыбери другое хранилище через «Обзор…»" : "Ничего не найдено"
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    font.pixelSize: 10
                    color: Qt.rgba(1, 1, 1, 0.4)
                    text: "Подсказка: заметку можно сменить и прямо на рабочем столе — нажми на её название в виджете."
                }
            }
        }

        cardContent2: Component {
            ColumnLayout {
                width: parent ? parent.width : 0
                spacing: 10

                SettingRow {
                    label: "Координаты (X / Y)"
                    icon: "grid_3x3"
                    RowLayout {
                        spacing: 8
                        Text { text: "X:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.obsidianNotes.x
                            onInputChanged: (val) => Config.options.background.widgets.obsidianNotes.x = val
                        }
                        Text { text: "Y:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.obsidianNotes.y
                            onInputChanged: (val) => Config.options.background.widgets.obsidianNotes.y = val
                        }
                    }
                }

                SettingRow {
                    label: "Ширина"
                    icon: "straighten"
                    SettingSlider {
                        from: 200; to: 800
                        value: Config.options.background.widgets.obsidianNotes.widgetWidth || 340
                        onMoved: (v) => Config.options.background.widgets.obsidianNotes.widgetWidth = Math.round(v)
                        suffix: "px"
                    }
                }

                SettingRow {
                    label: "Высота"
                    icon: "height"
                    SettingSlider {
                        from: 200; to: 900
                        value: Config.options.background.widgets.obsidianNotes.widgetHeight || 420
                        onMoved: (v) => Config.options.background.widgets.obsidianNotes.widgetHeight = Math.round(v)
                        suffix: "px"
                    }
                }

                SettingRow {
                    label: "Прозрачность"
                    icon: "opacity"
                    SettingSlider {
                        from: 0.1; to: 1.0
                        value: Config.options.background.widgets.obsidianNotes.opacity || 0.85
                        onMoved: (v) => Config.options.background.widgets.obsidianNotes.opacity = Number(v.toFixed(2))
                    }
                }

                SettingRow {
                    label: "Скругление углов"
                    icon: "rounded_corner"
                    SettingSlider {
                        from: 0; to: 40
                        value: Config.options.background.widgets.obsidianNotes.borderRadius || 16
                        onMoved: (v) => Config.options.background.widgets.obsidianNotes.borderRadius = Math.round(v)
                        suffix: "px"
                    }
                }

                SettingRow {
                    label: "Перетаскивание"
                    icon: "open_with"
                    SettingToggle {
                        isOn: Config.options.background.widgets.obsidianNotes.draggable
                        onToggle: Config.options.background.widgets.obsidianNotes.draggable = !Config.options.background.widgets.obsidianNotes.draggable
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // DESKTOP HUB CARD (general settings + section toggles)
    // ══════════════════════════════════════════════════════════════
    component HubCard: WidgetCard {
        configEntryName: "desktopHub"
        cardIcon: "dashboard"
        cardTitle: "Desktop Hub"
        cardEnabled: Config.options.background.widgets.desktopHub.enable
        onToggleEnabled: (v) => Config.options.background.widgets.desktopHub.enable = v
        allWorkspaces: Config.options.background.widgets.desktopHub.allWorkspaces
        onToggleAllWorkspaces: (v) => Config.options.background.widgets.desktopHub.allWorkspaces = v

        cardContent: Component {
            RowLayout {
                width: parent ? parent.width : 0
                spacing: 12
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: DesktopHub.quickApps.length + " apps · "
                        + DesktopHub.presets.length + " presets · "
                        + DesktopHub.notes.length + " notes · "
                        + Todo.list.filter(t => !t.done).length + " tasks"
                    font.pixelSize: 12
                    color: Qt.rgba(1,1,1,0.55)
                }
            }
        }

        cardContent2: Component {
            ColumnLayout {
                width: parent ? parent.width : 0
                spacing: 10

                SettingRow {
                    label: "Координаты (X / Y)"
                    icon: "grid_3x3"
                    RowLayout {
                        spacing: 8
                        Text { text: "X:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.desktopHub.x
                            onInputChanged: (val) => Config.options.background.widgets.desktopHub.x = val
                        }
                        Text { text: "Y:"; font.pixelSize: 11; color: Qt.rgba(1,1,1,0.5) }
                        SettingNumberInput {
                            value: Config.options.background.widgets.desktopHub.y
                            onInputChanged: (val) => Config.options.background.widgets.desktopHub.y = val
                        }
                    }
                }

                SettingRow {
                    label: "Перетаскивание"
                    icon: "open_with"
                    SettingToggle {
                        isOn: Config.options.background.widgets.desktopHub.draggable
                        onToggle: Config.options.background.widgets.desktopHub.draggable = !Config.options.background.widgets.desktopHub.draggable
                    }
                }

                SettingRow {
                    label: "Ширина (% от экрана)"
                    icon: "width"
                    SettingSlider {
                        from: 15; to: 60
                        value: Config.options.background.widgets.desktopHub.widgetWidthPercent
                        onMoved: (v) => Config.options.background.widgets.desktopHub.widgetWidthPercent = Math.round(v)
                        suffix: "%"
                    }
                }

                SettingRow {
                    label: "Высота"
                    icon: "height"
                    SettingSlider {
                        from: 400; to: 700
                        value: Config.options.background.widgets.desktopHub.widgetHeight
                        onMoved: (v) => Config.options.background.widgets.desktopHub.widgetHeight = Math.round(v)
                        suffix: "px"
                    }
                }

                SettingRow {
                    label: "Прозрачность фона"
                    icon: "opacity"
                    SettingSlider {
                        from: 0; to: 100
                        value: Math.round(Config.options.background.widgets.desktopHub.opacity * 100)
                        onMoved: (v) => Config.options.background.widgets.desktopHub.opacity = v / 100
                        suffix: "%"
                    }
                }

                SettingRow {
                    label: "Скругление углов"
                    icon: "rounded_corner"
                    SettingSlider {
                        from: 0; to: 40
                        value: Config.options.background.widgets.desktopHub.borderRadius
                        onMoved: (v) => Config.options.background.widgets.desktopHub.borderRadius = Math.round(v)
                        suffix: "px"
                    }
                }

                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(1,1,1,0.07) }

                SettingRow {
                    label: "Быстрый запуск"
                    icon: "bolt"
                    SettingToggle {
                        isOn: Config.options.background.widgets.desktopHub.sections.quickApps
                        onToggle: Config.options.background.widgets.desktopHub.sections.quickApps = !Config.options.background.widgets.desktopHub.sections.quickApps
                    }
                }
                SettingRow {
                    label: "Пресеты рабочих столов"
                    icon: "bookmark"
                    SettingToggle {
                        isOn: Config.options.background.widgets.desktopHub.sections.presets
                        onToggle: Config.options.background.widgets.desktopHub.sections.presets = !Config.options.background.widgets.desktopHub.sections.presets
                    }
                }
                SettingRow {
                    label: "Заметки"
                    icon: "sticky_note_2"
                    SettingToggle {
                        isOn: Config.options.background.widgets.desktopHub.sections.notes
                        onToggle: Config.options.background.widgets.desktopHub.sections.notes = !Config.options.background.widgets.desktopHub.sections.notes
                    }
                }
                SettingRow {
                    label: "Задачи"
                    icon: "checklist"
                    SettingToggle {
                        isOn: Config.options.background.widgets.desktopHub.sections.tasks
                        onToggle: Config.options.background.widgets.desktopHub.sections.tasks = !Config.options.background.widgets.desktopHub.sections.tasks
                    }
                }
                SettingRow {
                    label: "Текущая музыка"
                    icon: "music_note"
                    SettingToggle {
                        isOn: Config.options.background.widgets.desktopHub.sections.music
                        onToggle: Config.options.background.widgets.desktopHub.sections.music = !Config.options.background.widgets.desktopHub.sections.music
                    }
                }
                SettingRow {
                    label: "Уведомления"
                    icon: "notifications"
                    SettingToggle {
                        isOn: Config.options.background.widgets.desktopHub.sections.notifications
                        onToggle: Config.options.background.widgets.desktopHub.sections.notifications = !Config.options.background.widgets.desktopHub.sections.notifications
                    }
                }

                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(1,1,1,0.07) }

                SettingRow {
                    label: "Обложка альбома"
                    icon: "album"
                    SettingToggle {
                        isOn: Config.options.background.widgets.desktopHub.music.showAlbumCover
                        onToggle: Config.options.background.widgets.desktopHub.music.showAlbumCover = !Config.options.background.widgets.desktopHub.music.showAlbumCover
                    }
                }
                SettingRow {
                    label: "Скрывать, если музыка не играет"
                    icon: "visibility_off"
                    SettingToggle {
                        isOn: Config.options.background.widgets.desktopHub.music.hideWhenIdle
                        onToggle: Config.options.background.widgets.desktopHub.music.hideWhenIdle = !Config.options.background.widgets.desktopHub.music.hideWhenIdle
                    }
                }
                SettingRow {
                    label: "Предпочитаемый плеер (identity, пусто = авто)"
                    icon: "queue_music"
                    Rectangle {
                        width: 150; height: 28; radius: 6
                        color: Qt.rgba(1,1,1,0.08)
                        border.color: Qt.rgba(1,1,1,0.12); border.width: 1
                        TextField {
                            anchors.fill: parent
                            anchors.leftMargin: 8; anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            text: Config.options.background.widgets.desktopHub.music.preferredPlayer
                            font.pixelSize: 12; color: "white"
                            placeholderText: "auto"
                            placeholderTextColor: Qt.rgba(1,1,1,0.3)
                            background: null
                            onEditingFinished: Config.options.background.widgets.desktopHub.music.preferredPlayer = text
                        }
                    }
                }
                SettingRow {
                    label: "Кол-во уведомлений"
                    icon: "notifications"
                    SettingSlider {
                        from: 1; to: 10
                        value: Config.options.background.widgets.desktopHub.notifications.count
                        onMoved: (v) => Config.options.background.widgets.desktopHub.notifications.count = Math.round(v)
                    }
                }
                SettingRow {
                    label: "Кол-во задач"
                    icon: "checklist"
                    SettingSlider {
                        from: 1; to: 15
                        value: Config.options.background.widgets.desktopHub.tasks.count
                        onMoved: (v) => Config.options.background.widgets.desktopHub.tasks.count = Math.round(v)
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // DESKTOP HUB — QUICK APPS EDITOR
    // ══════════════════════════════════════════════════════════════
    component HubQuickAppsEditor: Rectangle {
        id: editorRoot
        implicitHeight: contentCol.implicitHeight + 24
        radius: 14
        color: Qt.rgba(1, 1, 1, 0.05)
        border.color: Qt.rgba(1, 1, 1, 0.10); border.width: 1

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                MaterialSymbol { text: "bolt"; iconSize: 18; color: "#a78bfa" }
                Text { text: "Quick Apps"; font.pixelSize: 14; font.weight: Font.DemiBold; color: "white"; Layout.fillWidth: true }
            }

            Repeater {
                model: DesktopHub.quickApps
                delegate: RowLayout {
                    id: appRow
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: 6

                    IconImage {
                        source: Quickshell.iconPath(appRow.modelData.icon, "application-x-executable")
                        implicitSize: 22
                    }
                    MiniTextField {
                        Layout.preferredWidth: 110
                        text: appRow.modelData.name
                        placeholderText: "Название"
                        onCommitted: (t) => DesktopHub.updateQuickApp(appRow.index, { name: t })
                    }
                    MiniTextField {
                        Layout.fillWidth: true
                        text: appRow.modelData.command
                        placeholderText: "Команда"
                        onCommitted: (t) => DesktopHub.updateQuickApp(appRow.index, { command: t })
                    }
                    RowIconButton { icon: "arrow_upward"; visible: appRow.index > 0; onClicked: DesktopHub.reorderQuickApp(appRow.index, appRow.index - 1) }
                    RowIconButton { icon: "arrow_downward"; visible: appRow.index < DesktopHub.quickApps.length - 1; onClicked: DesktopHub.reorderQuickApp(appRow.index, appRow.index + 1) }
                    RowIconButton { icon: "delete"; iconColor: Qt.rgba(1, 0.4, 0.4, 0.8); onClicked: DesktopHub.removeQuickApp(appRow.index) }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(1,1,1,0.07); visible: DesktopHub.quickApps.length > 0 }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                AppPicker {
                    Layout.fillWidth: true
                    placeholderText: "Найти установленное приложение..."
                    onAppPicked: (entry, command) => DesktopHub.addQuickApp({ name: entry.name, icon: entry.icon, command: command })
                }
                DialogButton {
                    buttonText: "+ Вручную"
                    onClicked: DesktopHub.addQuickApp({ name: "New App", icon: "application-x-executable", command: "" })
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // DESKTOP HUB — WORKSPACE PRESETS EDITOR
    // ══════════════════════════════════════════════════════════════
    component HubPresetsEditor: Rectangle {
        id: editorRoot
        implicitHeight: contentCol.implicitHeight + 24
        radius: 14
        color: Qt.rgba(1, 1, 1, 0.05)
        border.color: Qt.rgba(1, 1, 1, 0.10); border.width: 1

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                MaterialSymbol { text: "bookmark"; iconSize: 18; color: "#a78bfa" }
                Text { text: "Workspace Presets"; font.pixelSize: 14; font.weight: Font.DemiBold; color: "white"; Layout.fillWidth: true }
            }

            Repeater {
                model: DesktopHub.presets
                delegate: ColumnLayout {
                    id: presetBlock
                    required property var modelData
                    required property int index
                    property bool expanded: false
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: presetHeaderRow.implicitHeight + 12
                        radius: 8
                        color: Qt.rgba(1,1,1,0.04)

                        RowLayout {
                            id: presetHeaderRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: 6
                            spacing: 6

                            IconImage { source: Quickshell.iconPath(presetBlock.modelData.icon, "folder"); implicitSize: 20 }
                            MiniTextField {
                                Layout.preferredWidth: 100
                                text: presetBlock.modelData.name
                                placeholderText: "Название"
                                onCommitted: (t) => DesktopHub.updatePreset(presetBlock.index, { name: t })
                            }
                            MiniTextField {
                                Layout.preferredWidth: 90
                                text: presetBlock.modelData.icon
                                placeholderText: "Иконка"
                                onCommitted: (t) => DesktopHub.updatePreset(presetBlock.index, { icon: t })
                            }
                            Item { Layout.fillWidth: true }
                            RowIconButton {
                                icon: presetBlock.expanded ? "expand_less" : "expand_more"
                                onClicked: presetBlock.expanded = !presetBlock.expanded
                            }
                            RowIconButton { icon: "arrow_upward"; visible: presetBlock.index > 0; onClicked: DesktopHub.reorderPreset(presetBlock.index, presetBlock.index - 1) }
                            RowIconButton { icon: "arrow_downward"; visible: presetBlock.index < DesktopHub.presets.length - 1; onClicked: DesktopHub.reorderPreset(presetBlock.index, presetBlock.index + 1) }
                            RowIconButton { icon: "delete"; iconColor: Qt.rgba(1, 0.4, 0.4, 0.8); onClicked: DesktopHub.removePreset(presetBlock.index) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 20
                        spacing: 6
                        visible: presetBlock.expanded

                        Repeater {
                            model: presetBlock.modelData.apps || []
                            delegate: RowLayout {
                                id: appEntryRow
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                spacing: 6

                                MiniTextField {
                                    Layout.fillWidth: true
                                    text: appEntryRow.modelData.command
                                    placeholderText: "Команда"
                                    onCommitted: (t) => DesktopHub.updatePresetApp(presetBlock.index, appEntryRow.index, { command: t })
                                }
                                Text { text: "WS:"; font.pixelSize: 10; color: Qt.rgba(1,1,1,0.5) }
                                WorkspacePicker {
                                    value: appEntryRow.modelData.workspace
                                    onPicked: (n) => DesktopHub.updatePresetApp(presetBlock.index, appEntryRow.index, { workspace: n })
                                }
                                RowIconButton { icon: "delete"; iconColor: Qt.rgba(1, 0.4, 0.4, 0.8); onClicked: DesktopHub.removePresetApp(presetBlock.index, appEntryRow.index) }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            AppPicker {
                                Layout.fillWidth: true
                                placeholderText: "Найти приложение для пресета..."
                                onAppPicked: (entry, command) => DesktopHub.addPresetApp(presetBlock.index, { command: command, workspace: 1 })
                            }
                            DialogButton {
                                buttonText: "+ Вручную"
                                onClicked: DesktopHub.addPresetApp(presetBlock.index, { command: "", workspace: 1 })
                            }
                        }
                    }
                }
            }

            DialogButton {
                buttonText: "+ Новый пресет"
                onClicked: DesktopHub.addPreset({ name: "New Preset", icon: "folder", apps: [] })
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // DESKTOP HUB — NOTES EDITOR
    // ══════════════════════════════════════════════════════════════
    component HubNotesEditor: Rectangle {
        id: editorRoot
        implicitHeight: contentCol.implicitHeight + 24
        radius: 14
        color: Qt.rgba(1, 1, 1, 0.05)
        border.color: Qt.rgba(1, 1, 1, 0.10); border.width: 1

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                MaterialSymbol { text: "sticky_note_2"; iconSize: 18; color: "#a78bfa" }
                Text { text: "Notes"; font.pixelSize: 14; font.weight: Font.DemiBold; color: "white"; Layout.fillWidth: true }
            }

            Repeater {
                model: DesktopHub.notes
                delegate: RowLayout {
                    id: noteRow
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: 6

                    RowIconButton {
                        icon: "push_pin"
                        iconColor: noteRow.modelData.pinned ? "#a78bfa" : Qt.rgba(1,1,1,0.35)
                        onClicked: DesktopHub.toggleNotePinned(noteRow.index)
                    }
                    MiniTextField {
                        Layout.fillWidth: true
                        text: noteRow.modelData.text
                        placeholderText: "Текст заметки"
                        onCommitted: (t) => DesktopHub.updateNote(noteRow.index, { text: t })
                    }
                    RowIconButton { icon: "arrow_upward"; visible: noteRow.index > 0; onClicked: DesktopHub.reorderNote(noteRow.index, noteRow.index - 1) }
                    RowIconButton { icon: "arrow_downward"; visible: noteRow.index < DesktopHub.notes.length - 1; onClicked: DesktopHub.reorderNote(noteRow.index, noteRow.index + 1) }
                    RowIconButton { icon: "delete"; iconColor: Qt.rgba(1, 0.4, 0.4, 0.8); onClicked: DesktopHub.removeNote(noteRow.index) }
                }
            }

            DialogButton {
                buttonText: "+ Добавить заметку"
                onClicked: DesktopHub.addNote({ text: "", pinned: false })
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // DESKTOP HUB — TASKS EDITOR (thin UI over the existing Todo service)
    // ══════════════════════════════════════════════════════════════
    component HubTasksEditor: Rectangle {
        id: editorRoot
        implicitHeight: contentCol.implicitHeight + 24
        radius: 14
        color: Qt.rgba(1, 1, 1, 0.05)
        border.color: Qt.rgba(1, 1, 1, 0.10); border.width: 1

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                MaterialSymbol { text: "checklist"; iconSize: 18; color: "#a78bfa" }
                Text { text: "Tasks"; font.pixelSize: 14; font.weight: Font.DemiBold; color: "white"; Layout.fillWidth: true }
            }

            Repeater {
                model: Todo.list
                delegate: RowLayout {
                    id: taskRow
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: 6

                    RowIconButton {
                        icon: taskRow.modelData.done ? "check_box" : "check_box_outline_blank"
                        iconColor: taskRow.modelData.done ? "#a78bfa" : Qt.rgba(1,1,1,0.5)
                        onClicked: taskRow.modelData.done ? Todo.markUnfinished(taskRow.index) : Todo.markDone(taskRow.index)
                    }
                    MiniTextField {
                        Layout.fillWidth: true
                        text: taskRow.modelData.content
                        placeholderText: "Задача"
                        onCommitted: (t) => Todo.editItem(taskRow.index, t)
                    }
                    RowIconButton { icon: "arrow_upward"; visible: taskRow.index > 0; onClicked: Todo.reorder(taskRow.index, taskRow.index - 1) }
                    RowIconButton { icon: "arrow_downward"; visible: taskRow.index < Todo.list.length - 1; onClicked: Todo.reorder(taskRow.index, taskRow.index + 1) }
                    RowIconButton { icon: "delete"; iconColor: Qt.rgba(1, 0.4, 0.4, 0.8); onClicked: Todo.deleteItem(taskRow.index) }
                }
            }

            DialogButton {
                buttonText: "+ Добавить задачу"
                onClicked: Todo.addTask("")
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // BASE WIDGET CARD COMPONENT
    // ══════════════════════════════════════════════════════════════
    component WidgetCard: Item {
        id: cardRoot
        implicitHeight: cardInner.implicitHeight + 24
        property string cardIcon: "widgets"
        property string cardTitle: "Виджет"
        property bool cardEnabled: false
        property bool isCollapsed: true
        signal toggleEnabled(bool value)
        property bool allWorkspaces: true
        signal toggleAllWorkspaces(bool value)
        property bool showWorkspaceSelector: true // Hub has no per-workspace visibility, unlike Music
        property Component cardContent: null
        property Component cardContent2: null
        property string configEntryName: ""
        readonly property var configEntry: configEntryName ? Config.options.background.widgets[configEntryName] : null

        // Glassmorphism card
        Rectangle {
            id: cardInner
            anchors.fill: parent
            radius: 14
            color: Qt.rgba(1, 1, 1, 0.05)
            border.color: Qt.rgba(1, 1, 1, 0.10)
            border.width: 1
            implicitHeight: cardLayout.implicitHeight + 24

            // Purple accent on enabled
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 2
                radius: 1
                color: cardRoot.cardEnabled ? "#a78bfa" : "transparent"
                Behavior on color { ColorAnimation { duration: 250 } }
            }

            ColumnLayout {
                id: cardLayout
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 14
                spacing: 12

                // Card header row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        width: 32; height: 32; radius: 8
                        color: cardRoot.cardEnabled
                            ? Qt.rgba(167/255, 139/255, 250/255, 0.25)
                            : Qt.rgba(1,1,1,0.08)
                        Behavior on color { ColorAnimation { duration: 200 } }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: cardRoot.cardIcon
                            iconSize: 18
                            color: cardRoot.cardEnabled ? "#a78bfa" : Qt.rgba(1,1,1,0.45)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                    }

                    Text {
                        text: cardRoot.cardTitle
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: "white"
                        Layout.fillWidth: true
                    }

                    // Draggable Lock/Unlock Button
                    Rectangle {
                        width: 28; height: 28; radius: 6
                        color: dragHover.containsMouse ? Qt.rgba(1,1,1,0.08) : "transparent"
                        visible: cardRoot.cardEnabled && configEntry && configEntry.draggable !== undefined

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: (configEntry && configEntry.draggable) ? "open_with" : "lock"
                            iconSize: 16
                            color: (configEntry && configEntry.draggable) ? "#a78bfa" : Qt.rgba(1,1,1,0.4)
                        }

                        MouseArea {
                            id: dragHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (configEntry) {
                                    configEntry.draggable = !configEntry.draggable;
                                }
                            }
                        }
                    }

                    // Collapse/Expand Button
                    Rectangle {
                        width: 28; height: 28; radius: 6
                        color: collapseHover.containsMouse ? Qt.rgba(1,1,1,0.08) : "transparent"
                        visible: cardRoot.cardEnabled

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: cardRoot.isCollapsed ? "expand_more" : "expand_less"
                            iconSize: 20
                            color: Qt.rgba(1,1,1,0.6)
                        }

                        MouseArea {
                            id: collapseHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: cardRoot.isCollapsed = !cardRoot.isCollapsed
                        }
                    }

                    // Toggle switch
                    Rectangle {
                        id: toggleSwitch
                        width: 44; height: 24; radius: 12
                        color: cardRoot.cardEnabled ? "#a78bfa" : Qt.rgba(1,1,1,0.15)
                        Behavior on color { ColorAnimation { duration: 200 } }

                        Rectangle {
                            width: 18; height: 18; radius: 9
                            anchors.verticalCenter: parent.verticalCenter
                            x: cardRoot.cardEnabled ? parent.width - width - 3 : 3
                            color: "white"
                            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        }
                        MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: cardRoot.toggleEnabled(!cardRoot.cardEnabled)
                                }              }
                }

                // Card content (injected by subcomponent)
                Loader {
                    Layout.fillWidth: true
                    visible: cardRoot.cardEnabled && !cardRoot.isCollapsed
                    sourceComponent: cardRoot.cardContent
                    opacity: visible ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }

                // Card content 2 (customization controls)
                Loader {
                    Layout.fillWidth: true
                    visible: cardRoot.cardEnabled && cardRoot.cardContent2 !== null && !cardRoot.isCollapsed
                    sourceComponent: cardRoot.cardContent2
                    opacity: visible ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }

                // Workspace selector
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: cardRoot.cardEnabled && !cardRoot.isCollapsed && cardRoot.showWorkspaceSelector
                    opacity: visible ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.07) }

                    // All workspaces toggle
                    RowLayout {
                        Layout.fillWidth: true
                        MaterialSymbol { text: "language"; iconSize: 14; color: Qt.rgba(1,1,1,0.45) }
                        Text {
                            text: "На всех рабочих столах"
                            font.pixelSize: 12
                            color: Qt.rgba(1,1,1,0.65)
                            Layout.fillWidth: true
                        }
                        Rectangle {
                            width: 36; height: 20; radius: 10
                            color: cardRoot.allWorkspaces ? "#a78bfa" : Qt.rgba(1,1,1,0.12)
                            Behavior on color { ColorAnimation { duration: 200 } }
                            Rectangle {
                                width: 14; height: 14; radius: 7
                                anchors.verticalCenter: parent.verticalCenter
                                x: cardRoot.allWorkspaces ? parent.width - width - 3 : 3
                                color: "white"
                                Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                            }
                            MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: cardRoot.toggleAllWorkspaces(!cardRoot.allWorkspaces)
                                }                      }
                    }

                    // Workspace buttons 1-10
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: !cardRoot.allWorkspaces

                        Repeater {
                            model: 10
                            delegate: Rectangle {
                                required property int index
                                property int wsNum: index + 1
                                property bool wsActive: {
                                    let ws = (cardRoot.configEntry && cardRoot.configEntry.workspaces) || ""
                                    let arr = ws.split(",").map(s => parseInt(s.trim())).filter(n => !isNaN(n))
                                    return arr.indexOf(wsNum) !== -1
                                }
                                width: 34; height: 28; radius: 6
                                color: wsActive
                                    ? Qt.rgba(167/255, 139/255, 250/255, 0.3)
                                    : Qt.rgba(1,1,1,0.08)
                                border.color: wsActive
                                    ? Qt.rgba(167/255, 139/255, 250/255, 0.6)
                                    : Qt.rgba(1,1,1,0.12)
                                border.width: 1
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Behavior on border.color { ColorAnimation { duration: 150 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: wsNum.toString()
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: wsActive ? "#a78bfa" : Qt.rgba(1,1,1,0.4)
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        let ws = (cardRoot.configEntry && cardRoot.configEntry.workspaces) || ""
                                        let arr = ws.split(",").map(s => parseInt(s.trim())).filter(n => !isNaN(n))
                                        let idx = arr.indexOf(wsNum)
                                        if (idx !== -1) arr.splice(idx, 1)
                                        else arr.push(wsNum)
                                        if (cardRoot.configEntry) cardRoot.configEntry.workspaces = arr.join(",")
                                    }
                                }
                            }
            }
        }
    }
    }
    }
    }

    // ══════════════════════════════════════════════════════════════
    // DESKTOP HUB — SHARED LIST-EDITOR HELPERS
    // ══════════════════════════════════════════════════════════════

    // Compact text field used by every Hub list editor row. Commits on blur
    // / Enter (not per keystroke) so editing a row doesn't fight the
    // Repeater rebuild that DesktopHub's array reassignment triggers.
    component MiniTextField: Rectangle {
        id: fieldRoot
        implicitHeight: 26
        radius: 6
        color: Qt.rgba(1, 1, 1, 0.08)
        border.color: Qt.rgba(1, 1, 1, 0.12); border.width: 1
        property alias text: field.text
        property alias placeholderText: field.placeholderText
        signal committed(string text)

        TextField {
            id: field
            anchors.fill: parent
            anchors.leftMargin: 8; anchors.rightMargin: 8
            verticalAlignment: TextInput.AlignVCenter
            font.pixelSize: 12
            color: "white"
            placeholderTextColor: Qt.rgba(1, 1, 1, 0.3)
            background: null
            onEditingFinished: fieldRoot.committed(text)
        }
    }

    // Small icon-only button for row actions (reorder/delete/expand).
    component RowIconButton: Rectangle {
        id: btnRoot
        property string icon: ""
        property color iconColor: Qt.rgba(1, 1, 1, 0.6)
        signal clicked()
        width: 24; height: 24; radius: 6
        color: hoverArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"

        MaterialSymbol {
            anchors.centerIn: parent
            text: btnRoot.icon
            iconSize: 15
            color: btnRoot.iconColor
        }
        MouseArea {
            id: hoverArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btnRoot.clicked()
        }
    }

    // Single-workspace picker (1-10), reusing the same grid look as the
    // existing "workspace buttons" block in WidgetCard, but for one int
    // value instead of a CSV multi-select set.
    component WorkspacePicker: Flow {
        id: pickerRoot
        spacing: 4
        property int value: 1
        signal picked(int n)

        Repeater {
            model: 10
            delegate: Rectangle {
                required property int index
                property int wsNum: index + 1
                property bool wsActive: pickerRoot.value === wsNum
                width: 22; height: 20; radius: 5
                color: wsActive ? Qt.rgba(167/255, 139/255, 250/255, 0.3) : Qt.rgba(1, 1, 1, 0.08)
                border.color: wsActive ? Qt.rgba(167/255, 139/255, 250/255, 0.6) : Qt.rgba(1, 1, 1, 0.12)
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: wsNum.toString()
                    font.pixelSize: 10
                    color: wsActive ? "#a78bfa" : Qt.rgba(1, 1, 1, 0.4)
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pickerRoot.picked(wsNum)
                }
            }
        }
    }

    // Search-as-you-type picker over installed apps (AppSearch.fuzzyQuery),
    // used to fill in a quick app / preset entry's name+icon+command.
    // Results render inline (not as a floating popup) so they can never be
    // clipped or occluded by the cards below in the settings ScrollView.
    component AppPicker: ColumnLayout {
        id: pickerRoot
        spacing: 4
        property string placeholderText: "Search app..."
        signal appPicked(var entry, string command)

        readonly property var results: searchField.text.length > 0 ? AppSearch.fuzzyQuery(searchField.text).slice(0, 5) : []

        MiniTextField {
            id: searchField
            Layout.fillWidth: true
            placeholderText: pickerRoot.placeholderText
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            visible: pickerRoot.results.length > 0

            Repeater {
                model: pickerRoot.results
                delegate: Rectangle {
                    id: resultDelegate
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 26
                    radius: 6
                    color: resultHover.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.03)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 6
                        IconImage {
                            source: Quickshell.iconPath(resultDelegate.modelData.icon, "application-x-executable")
                            implicitSize: 16
                        }
                        Text {
                            Layout.fillWidth: true
                            text: resultDelegate.modelData.name
                            color: "white"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: resultHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const entry = resultDelegate.modelData;
                            const command = entry.command.map(a => "'" + CF.StringUtils.shellSingleQuoteEscape(a) + "'").join(" ");
                            pickerRoot.appPicked(entry, command);
                            searchField.text = "";
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // SETTING HELPERS
    // ══════════════════════════════════════════════════════════════
    component SettingRow: RowLayout {
        id: rowRoot
        Layout.fillWidth: true
        spacing: 10
        property string label: ""
        property string icon: ""
        
        MaterialSymbol {
            text: rowRoot.icon
            iconSize: 16
            color: Qt.rgba(1,1,1,0.5)
        }
        Text {
            text: rowRoot.label
            font.pixelSize: 12
            color: Qt.rgba(1,1,1,0.85)
            Layout.fillWidth: true
        }
    }

    component PillButton: Rectangle {
        id: pill
        property string text: ""
        property string icon: ""
        property bool active: false
        signal clicked
        implicitHeight: 28
        implicitWidth: pillRow.implicitWidth + 20
        radius: 14
        color: active ? Qt.rgba(0.65, 0.55, 0.98, 0.28) : pillMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
        border.color: active ? "#a78bfa" : Qt.rgba(1, 1, 1, 0.12)
        border.width: 1
        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 5
            MaterialSymbol {
                visible: pill.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: pill.icon
                iconSize: 15
                color: pill.active ? "#a78bfa" : Qt.rgba(1, 1, 1, 0.75)
            }
            Text {
                visible: pill.text !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: pill.text
                font.pixelSize: 11
                color: "white"
            }
        }
        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    component SettingToggle: Rectangle {
        id: toggleRoot
        width: 32; height: 18; radius: 9
        color: isOn ? "#a78bfa" : Qt.rgba(1,1,1,0.12)
        property bool isOn: false
        signal toggle()
        
        Behavior on color { ColorAnimation { duration: 150 } }
        
        Rectangle {
            width: 12; height: 12; radius: 6
            anchors.verticalCenter: parent.verticalCenter
            x: toggleRoot.isOn ? parent.width - width - 3 : 3
            color: "white"
            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: toggleRoot.toggle()
        }
    }

    component SettingSlider: RowLayout {
        id: sliderRoot
        spacing: 8
        property real from: 0
        property real to: 100
        property real value: 0
        signal moved(real val)
        property string suffix: ""
        
        Slider {
            id: internalSlider
            from: sliderRoot.from
            to: sliderRoot.to
            value: sliderRoot.value
            Layout.preferredWidth: 120
            Layout.preferredHeight: 18
            onMoved: sliderRoot.moved(value)
            
            background: Rectangle {
                x: internalSlider.leftPadding
                y: internalSlider.topPadding + internalSlider.availableHeight / 2 - height / 2
                implicitWidth: 120
                implicitHeight: 4
                width: internalSlider.availableWidth
                height: implicitHeight
                radius: 2
                color: Qt.rgba(1,1,1,0.15)
                
                Rectangle {
                    width: internalSlider.visualPosition * parent.width
                    height: parent.height
                    color: "#a78bfa"
                    radius: 2
                }
            }
            
            handle: Rectangle {
                x: internalSlider.leftPadding + internalSlider.visualPosition * (internalSlider.availableWidth - width)
                y: internalSlider.topPadding + internalSlider.availableHeight / 2 - height / 2
                implicitWidth: 12
                implicitHeight: 12
                radius: 6
                color: "white"
                border.color: "#a78bfa"
                border.width: 1
            }
        }
        
        Text {
            text: Math.round(sliderRoot.value) + sliderRoot.suffix
            font.pixelSize: 11
            color: Qt.rgba(1,1,1,0.6)
            Layout.preferredWidth: 35
            horizontalAlignment: Text.AlignRight
        }
    }

    component SettingNumberInput: Rectangle {
        id: numInputRoot
        width: 60; height: 26; radius: 6
        color: Qt.rgba(1,1,1,0.08)
        border.color: Qt.rgba(1,1,1,0.12); border.width: 1
        property int value: 0
        signal inputChanged(int val)

        TextField {
            anchors.fill: parent
            anchors.leftMargin: 6; anchors.rightMargin: 6
            verticalAlignment: TextInput.AlignVCenter
            horizontalAlignment: TextInput.AlignHCenter
            text: numInputRoot.value.toString()
            font.pixelSize: 12; color: "white"
            background: null
            validator: IntValidator { bottom: 0; top: 9999 }
            onTextEdited: {
                let val = parseInt(text)
                if (!isNaN(val)) {
                    numInputRoot.inputChanged(val)
                }
            }
        }
    }
}
