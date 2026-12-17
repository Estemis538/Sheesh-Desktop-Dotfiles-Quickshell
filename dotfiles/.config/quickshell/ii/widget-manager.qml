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
import qs.modules.ii.background.widgets.squareClock
import qs.modules.ii.background.widgets.weatherCard
import qs.modules.ii.background.widgets.photo
import qs.modules.ii.background.widgets.mac

ApplicationWindow {
    id: root
    visible: true
    title: "Виджеты"
    width: 1000
    height: 680
    minimumWidth: 860
    minimumHeight: 560
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.Window

    readonly property color accent: "#0a84ff"
    readonly property color fg: "#f5f5f7"
    readonly property color fgDim: Qt.rgba(1, 1, 1, 0.6)
    readonly property color fgFaint: Qt.rgba(1, 1, 1, 0.38)

    // Page to open: open-widget-manager.sh <page>  (overview, squareClock, clock, weatherCard, ...)
    property string page: {
        const p = Quickshell.env("WIDGET_PAGE") || "";
        return pages.some(x => x.id === p) ? p : "overview";
    }

    readonly property var widgetsCfg: Config.options.background.widgets
    // Sidebar entries. cfg: config entry with "enable" (null = no single toggle)
    readonly property var pages: [
        { id: "overview", title: "Обзор", icon: "dashboard_customize", tint: "#8e8e93", cfg: null },
        { id: "instances", title: "Мои виджеты", icon: "widgets", tint: "#0a84ff", cfg: null },
        { id: "squareClock", title: "Квадратные часы", icon: "schedule", tint: "#ff9f0a", cfg: "squareClock", section: "Часы" },
        { id: "clock", title: "Большие часы", icon: "nest_clock_farsight_analog", tint: "#ff9f0a", cfg: "clock" },
        { id: "weatherCard", title: "Погода", icon: "partly_cloudy_day", tint: "#0a84ff", cfg: "weatherCard", section: "Погода" },
        { id: "weather", title: "Погода (круглая)", icon: "sunny", tint: "#0a84ff", cfg: "weather" },
        { id: "music", title: "Музыка", icon: "music_note", tint: "#ff375f", cfg: "music", section: "Музыка" },
        { id: "musicWaves", title: "Музыкальные волны", icon: "graphic_eq", tint: "#ff375f", cfg: "musicWaves" },
        { id: "photos", title: "Фото", icon: "photo_library", tint: "#30d158", cfg: null, section: "Фото" },
        { id: "obsidianNotes", title: "Заметки Obsidian", icon: "edit_note", tint: "#bf5af2", cfg: "obsidianNotes", section: "Заметки" },
        { id: "desktopHub", title: "Хаб", icon: "dashboard", tint: "#bf5af2", cfg: "desktopHub" },
        { id: "screenTime", title: "Экранное время", icon: "hourglass", tint: "#64d2ff", cfg: "screenTime", section: "Система" },
    ]
    readonly property var currentPage: pages.find(p => p.id === page) ?? pages[0]

    function enterDesktopEdit() {
        Quickshell.execDetached(["qs", "-c", "ii", "ipc", "call", "widgets", "edit"]);
        root.close();
    }

    // Move the frameless window by dragging empty header/sidebar space
    component WindowDragArea: MouseArea {
        acceptedButtons: Qt.LeftButton
        onPressed: root.startSystemMove()
    }

    // ── Background: one solid colour ──
    Rectangle {
        id: bg
        anchors.fill: parent
        radius: 16
        color: "#26262b"
        border.color: Qt.rgba(1, 1, 1, 0.12)
        border.width: 1
        clip: true

        Canvas {
            visible: false
            anchors.fill: parent
            opacity: 0.6
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.fillStyle = "rgba(255,255,255,0.045)";
                for (let y = 3; y < height; y += 6)
                    for (let x = 3 + (Math.floor(y / 6) % 2) * 3; x < width; x += 6)
                        ctx.fillRect(x, y, 1, 1);
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // ── Sidebar ──
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 236
                color: "transparent"
                topLeftRadius: 16
                bottomLeftRadius: 16

                WindowDragArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    anchors.topMargin: 14
                    spacing: 2

                    // window buttons
                    RowLayout {
                        Layout.leftMargin: 6
                        Layout.bottomMargin: 14
                        spacing: 8
                        Rectangle {
                            width: 13; height: 13; radius: 6.5
                            color: closeArea.containsMouse ? "#ff5f57" : Qt.rgba(1, 1, 1, 0.22)
                            Behavior on color { ColorAnimation { duration: 120 } }
                            MaterialSymbol {
                                anchors.centerIn: parent
                                visible: closeArea.containsMouse
                                text: "close"; iconSize: 10; color: "#5a0d0a"
                            }
                            MouseArea {
                                id: closeArea
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                onClicked: root.close()
                            }
                        }
                        Item { Layout.fillWidth: true }
                    }

                    Text {
                        Layout.leftMargin: 8
                        Layout.bottomMargin: 10
                        text: "Виджеты"
                        color: root.fg
                        font.pixelSize: 20
                        font.weight: Font.Bold
                    }

                    ListView {
                        id: navList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 2
                        model: root.pages
                        boundsBehavior: Flickable.StopAtBounds
                        Component.onCompleted: Qt.callLater(() => positionViewAtIndex(Math.max(0, root.pages.findIndex(p => p.id === root.page)), ListView.Contain))
                        delegate: Column {
                            id: navDelegate
                            required property var modelData
                            width: navList.width
                            spacing: 2
                            Text {
                                visible: !!navDelegate.modelData.section
                                leftPadding: 10
                                topPadding: 12
                                bottomPadding: 4
                                text: navDelegate.modelData.section ?? ""
                                color: root.fgFaint
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                id: navItem
                                readonly property bool active: root.page === navDelegate.modelData.id
                                readonly property var entry: navDelegate.modelData.cfg ? root.widgetsCfg[navDelegate.modelData.cfg] : null
                                readonly property bool onDesktop: navDelegate.modelData.id === "photos"
                                    ? DesktopWidgets.photos.some(p => p.enable)
                                    : !!entry?.enable
                                width: parent.width
                                height: 34
                                radius: 8
                                color: active ? Qt.rgba(1, 1, 1, 0.13) : navMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 10
                                    spacing: 10
                                    Rectangle {
                                        width: 22; height: 22; radius: 6
                                        color: navDelegate.modelData.tint
                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            text: navDelegate.modelData.icon
                                            iconSize: 15
                                            fill: 1
                                            color: "white"
                                        }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: navDelegate.modelData.title
                                        color: root.fg
                                        font.pixelSize: 13
                                        elide: Text.ElideRight
                                    }
                                    Rectangle {
                                        visible: navDelegate.modelData.id !== "overview"
                                        width: 7; height: 7; radius: 3.5
                                        color: navItem.onDesktop ? "#30d158" : Qt.rgba(1, 1, 1, 0.16)
                                    }
                                }
                                MouseArea {
                                    id: navMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.page = navDelegate.modelData.id
                                }
                            }
                        }
                    }

                    // Desktop edit mode
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        Layout.topMargin: 8
                        radius: 10
                        color: editBtn.pressed ? "#0060d0" : editBtn.containsMouse ? "#2a95ff" : root.accent
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol { text: "dashboard_customize"; iconSize: 16; color: "white" }
                            Text { text: "Изменить на столе"; color: "white"; font.pixelSize: 13; font.weight: Font.DemiBold }
                        }
                        MouseArea {
                            id: editBtn
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.enterDesktopEdit()
                        }
                    }
                }
            }

            Rectangle { Layout.fillHeight: true; Layout.preferredWidth: 1; color: Qt.rgba(1, 1, 1, 0.08) }

            // ── Content ──
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 64
                    WindowDragArea { anchors.fill: parent }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 26
                        anchors.rightMargin: 22
                        spacing: 12
                        Rectangle {
                            width: 30; height: 30; radius: 8
                            color: root.currentPage.tint
                            MaterialSymbol { anchors.centerIn: parent; text: root.currentPage.icon; iconSize: 19; fill: 1; color: "white" }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.currentPage.title
                            color: root.fg
                            font.pixelSize: 19
                            font.weight: Font.Bold
                        }
                    }
                }

                ScrollView {
                    id: pageScroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: availableWidth
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded

                    ColumnLayout {
                        width: pageScroll.availableWidth
                        spacing: 0
                        Loader {
                            id: pageLoader
                            Layout.fillWidth: true
                            Layout.leftMargin: 24
                            Layout.rightMargin: 24
                            Layout.bottomMargin: 24
                            opacity: 0
                            sourceComponent: {
                                switch (root.page) {
                                case "instances": return instancesPage;
                                case "squareClock": return squareClockPage;
                                case "clock": return clockPage;
                                case "weatherCard": return weatherCardPage;
                                case "weather": return weatherPage;
                                case "music": return musicPage;
                                case "musicWaves": return musicWavesPage;
                                case "photos": return photosPage;
                                case "obsidianNotes": return obsidianPage;
                                case "desktopHub": return hubPage;
                                case "screenTime": return screenTimePage;
                                default: return overviewPage;
                                }
                            }
                            onLoaded: { opacity = 0; fadeIn.restart(); }
                            NumberAnimation { id: fadeIn; target: pageLoader; property: "opacity"; from: 0; to: 1; duration: 180 }
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // PAGES
    // ══════════════════════════════════════════════════════════════
    Component { id: instancesPage; InstancesCard {} }
    Component { id: squareClockPage; SquareClockCard {} }
    Component { id: clockPage; ClockCard {} }
    Component { id: weatherCardPage; WeatherAppleCard {} }
    Component { id: weatherPage; WeatherCard {} }
    Component { id: musicPage; MusicWidgetCard {} }
    Component { id: musicWavesPage; MusicWavesCard {} }
    Component { id: photosPage; PhotosCard {} }
    Component { id: obsidianPage; ObsidianNotesCard {} }
    Component { id: screenTimePage; ScreenTimeCard {} }
    Component {
        id: hubPage
        ColumnLayout {
            spacing: 14
            HubCard { Layout.fillWidth: true }
            HubQuickAppsEditor { Layout.fillWidth: true }
            HubPresetsEditor { Layout.fillWidth: true }
            HubNotesEditor { Layout.fillWidth: true }
            HubTasksEditor { Layout.fillWidth: true }
        }
    }
    Component {
        id: overviewPage
        ColumnLayout {
            spacing: 16
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Включайте виджеты здесь или нажмите «Изменить на столе» — внизу экрана появится галерея, из которой виджеты перетаскиваются прямо на рабочий стол. Правый клик по виджету → «Настроить виджет» открывает его страницу."
                color: root.fgDim
                font.pixelSize: 13
            }
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                rowSpacing: 12
                columnSpacing: 12
                Repeater {
                    model: root.pages.filter(p => p.id !== "overview")
                    delegate: Rectangle {
                        id: ovCard
                        required property var modelData
                        readonly property var entry: modelData.cfg ? root.widgetsCfg[modelData.cfg] : null
                        readonly property bool on: modelData.id === "photos" ? DesktopWidgets.photos.some(p => p.enable) : !!entry?.enable
                        Layout.fillWidth: true
                        Layout.preferredHeight: 92
                        radius: 14
                        color: ovMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.05)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.07)
                        MouseArea {
                            id: ovMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.page = ovCard.modelData.id
                        }
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 6
                            RowLayout {
                                Layout.fillWidth: true
                                Rectangle {
                                    width: 28; height: 28; radius: 8
                                    color: ovCard.modelData.tint
                                    MaterialSymbol { anchors.centerIn: parent; text: ovCard.modelData.icon; iconSize: 17; fill: 1; color: "white" }
                                }
                                Item { Layout.fillWidth: true }
                                SettingToggle {
                                    visible: !!ovCard.entry
                                    isOn: ovCard.on
                                    onToggle: if (ovCard.entry) ovCard.entry.enable = !ovCard.entry.enable
                                }
                            }
                            Text {
                                text: ovCard.modelData.title
                                color: root.fg
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: ovCard.modelData.id === "photos"
                                    ? (DesktopWidgets.photos.filter(p => p.enable).length + " на столе · " + DesktopWidgets.photos.length + " всего")
                                    : (ovCard.on ? "На рабочем столе" : "В галерее")
                                color: ovCard.on ? "#30d158" : root.fgFaint
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }
    }

    // ── a big live preview at the top of a page ──
    component PreviewStage: Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 230
        radius: 16
        color: Qt.rgba(0, 0, 0, 0.18)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.06)
        clip: true
    }

    // ══════════════════════════════════════════════════════════════
    // SQUARE CLOCK
    // ══════════════════════════════════════════════════════════════
    component SquareClockCard: ColumnLayout {
        id: sq
        spacing: 14
        readonly property var c: Config.options.background.widgets.squareClock
        PreviewStage {
            SquareClockFace {
                anchors.centerIn: parent
                size: Math.min(sq.c.size, 190)
                theme: sq.c.theme
                use24h: sq.c.use24h
                secondsTicks: sq.c.secondsTicks
                showDate: sq.c.showDate
                radius: Math.min(sq.c.borderRadius, sq.c.size / 2) * Math.min(sq.c.size, 190) / sq.c.size
            }
        }
        WidgetCard {
            Layout.fillWidth: true
            configEntryName: "squareClock"
            cardIcon: "schedule"
            cardTitle: "На рабочем столе"
            cardEnabled: sq.c.enable
            onToggleEnabled: (v) => sq.c.enable = v
            cardContent2: Component {
                ColumnLayout {
                    width: parent ? parent.width : 0
                    spacing: 12
                    SettingRow {
                        label: "Оформление"; icon: "palette"
                        Repeater {
                            model: [["light", "Светлые"], ["dark", "Тёмные"], ["glass", "Стекло"], ["accent", "Акцент"]]
                            PillButton {
                                required property var modelData
                                text: modelData[1]
                                active: sq.c.theme === modelData[0]
                                onClicked: sq.c.theme = modelData[0]
                            }
                        }
                    }
                    SettingRow {
                        label: "Размер"; icon: "aspect_ratio"
                        SettingSlider { from: 120; to: 300; value: sq.c.size; suffix: "px"; onMoved: (v) => sq.c.size = Math.round(v) }
                    }
                    SettingRow {
                        label: "Скругление"; icon: "rounded_corner"
                        SettingSlider { from: 8; to: 100; value: sq.c.borderRadius; onMoved: (v) => sq.c.borderRadius = Math.round(v) }
                    }
                    SettingRow {
                        label: "24-часовой формат"; icon: "schedule"
                        SettingToggle { isOn: sq.c.use24h; onToggle: sq.c.use24h = !sq.c.use24h }
                    }
                    SettingRow {
                        label: "Секунды по делениям"; icon: "timer"
                        SettingToggle { isOn: sq.c.secondsTicks; onToggle: sq.c.secondsTicks = !sq.c.secondsTicks }
                    }
                    SettingRow {
                        label: "Показывать дату"; icon: "calendar_today"
                        SettingToggle { isOn: sq.c.showDate; onToggle: sq.c.showDate = !sq.c.showDate }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // WEATHER (Apple-style card)
    // ══════════════════════════════════════════════════════════════
    component WeatherAppleCard: ColumnLayout {
        id: wc
        spacing: 14
        readonly property var c: Config.options.background.widgets.weatherCard
        PreviewStage {
            WeatherCardFace {
                anchors.centerIn: parent
                size: wc.c.size
                theme: wc.c.theme
                cityLabel: wc.c.cityLabel
                hours: wc.c.hours
                radius: wc.c.borderRadius
                opacity: wc.c.opacity
            }
        }
        WidgetCard {
            Layout.fillWidth: true
            configEntryName: "weatherCard"
            cardIcon: "partly_cloudy_day"
            cardTitle: "На рабочем столе"
            cardEnabled: wc.c.enable
            onToggleEnabled: (v) => wc.c.enable = v
            cardContent2: Component {
                ColumnLayout {
                    width: parent ? parent.width : 0
                    spacing: 12
                    SettingRow {
                        label: "Размер"; icon: "aspect_ratio"
                        PillButton { text: "Маленькая"; active: wc.c.size === "small"; onClicked: wc.c.size = "small" }
                        PillButton { text: "Широкая с прогнозом"; active: wc.c.size === "wide"; onClicked: wc.c.size = "wide" }
                    }
                    SettingRow {
                        label: "Фон"; icon: "palette"
                        PillButton { text: "Небо (по погоде)"; active: wc.c.theme === "auto"; onClicked: wc.c.theme = "auto" }
                        PillButton { text: "Стекло"; active: wc.c.theme === "glass"; onClicked: wc.c.theme = "glass" }
                        PillButton { text: "Тёмный"; active: wc.c.theme === "dark"; onClicked: wc.c.theme = "dark" }
                    }
                    SettingRow {
                        visible: wc.c.size === "wide"
                        label: "Часов в прогнозе"; icon: "view_week"
                        SettingSlider { from: 3; to: 8; value: wc.c.hours; onMoved: (v) => wc.c.hours = Math.round(v) }
                    }
                    SettingRow {
                        label: "Скругление"; icon: "rounded_corner"
                        SettingSlider { from: 8; to: 60; value: wc.c.borderRadius; onMoved: (v) => wc.c.borderRadius = Math.round(v) }
                    }
                    SettingRow {
                        label: "Прозрачность"; icon: "opacity"
                        SettingSlider { from: 30; to: 100; value: wc.c.opacity * 100; suffix: "%"; onMoved: (v) => wc.c.opacity = v / 100 }
                    }
                    SettingRow {
                        label: "Название города"; icon: "location_on"
                        MiniTextField {
                            Layout.preferredWidth: 200
                            text: wc.c.cityLabel
                            placeholderText: Weather.data?.city || "Автоматически"
                            onCommitted: (t) => wc.c.cityLabel = t
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: "Город для погоды задаётся в настройках панели (Погода → город / GPS). Здесь можно только переименовать подпись."
                        color: root.fgFaint
                        font.pixelSize: 11
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // MUSIC WAVES
    // ══════════════════════════════════════════════════════════════
    component MusicWavesCard: WidgetCard {
        id: mw
        readonly property var c: Config.options.background.widgets.musicWaves
        configEntryName: "musicWaves"
        cardIcon: "graphic_eq"
        cardTitle: "На рабочем столе"
        cardEnabled: c.enable
        onToggleEnabled: (v) => c.enable = v
        cardContent2: Component {
            ColumnLayout {
                width: parent ? parent.width : 0
                spacing: 12
                SettingRow {
                    label: "Цвета"; icon: "palette"
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [["theme", "Тема"], ["sunset", "Закат"], ["ocean", "Океан"], ["neon", "Неон"], ["aurora", "Сияние"], ["fire", "Огонь"], ["candy", "Конфета"], ["mono", "Моно"], ["black", "Чёрный"], ["custom", "Свои"]]
                        PillButton {
                            required property var modelData
                            text: modelData[1]
                            active: mw.c.preset === modelData[0]
                            onClicked: mw.c.preset = modelData[0]
                        }
                    }
                }
                RowLayout {
                    visible: mw.c.preset === "custom"
                    spacing: 8
                    MiniTextField { Layout.preferredWidth: 100; text: mw.c.color1; placeholderText: "#ff7a59"; onCommitted: (t) => mw.c.color1 = t }
                    MiniTextField { Layout.preferredWidth: 100; text: mw.c.color2; placeholderText: "#ff4f8b"; onCommitted: (t) => mw.c.color2 = t }
                    MiniTextField { Layout.preferredWidth: 100; text: mw.c.color3; placeholderText: "#9b5cff"; onCommitted: (t) => mw.c.color3 = t }
                }
                SettingRow {
                    label: "Ширина"; icon: "width"
                    SettingSlider { from: 240; to: 1600; value: mw.c.widgetWidth; suffix: "px"; onMoved: (v) => mw.c.widgetWidth = Math.round(v) }
                }
                SettingRow {
                    label: "Высота"; icon: "height"
                    SettingSlider { from: 80; to: 500; value: mw.c.widgetHeight; suffix: "px"; onMoved: (v) => mw.c.widgetHeight = Math.round(v) }
                }
                SettingRow {
                    label: "Плавное затухание по краям"; icon: "gradient"
                    SettingSlider { from: 0; to: 45; value: mw.c.edgeFade; suffix: "%"; onMoved: (v) => mw.c.edgeFade = Math.round(v) }
                }
                SettingRow {
                    label: "Показывать название трека"; icon: "title"
                    SettingToggle { isOn: mw.c.showTitle; onToggle: mw.c.showTitle = !mw.c.showTitle }
                }
                SettingRow {
                    label: "Только музыка (не видео)"; icon: "music_note"
                    SettingToggle { isOn: mw.c.onlyMusic; onToggle: mw.c.onlyMusic = !mw.c.onlyMusic }
                }
                SettingRow {
                    label: "Не двигать при смене рабочего стола"; icon: "push_pin"
                    SettingToggle { isOn: mw.c.pinned; onToggle: mw.c.pinned = !mw.c.pinned }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // PHOTOS
    // ══════════════════════════════════════════════════════════════
    // ══════════════════════════════════════════════════════════════
    // MY WIDGETS (macOS-like instances)
    // ══════════════════════════════════════════════════════════════
    component InstancesCard: ColumnLayout {
        id: ic
        spacing: 14
        property string focusId: Quickshell.env("WIDGET_FOCUS") || ""
        property string addCategory: "all"
        property bool adding: DesktopWidgets.instances.length === 0
        property Item focusItem: null
        Timer {
            id: focusScroll
            interval: 350
            onTriggered: {
                if (!ic.focusItem) return;
                const flick = pageScroll.contentItem;
                const p = ic.focusItem.mapToItem(flick.contentItem, 0, 0);
                flick.contentY = Math.max(0, Math.min(p.y - 16, flick.contentHeight - flick.height));
            }
        }

        Process {
            id: instPicker
            property string target: ""
            property string key: ""
            stdout: StdioCollector {
                onStreamFinished: {
                    const path = text.trim();
                    if (path.length > 0) DesktopWidgets.updateInstanceOpts(instPicker.target, { [instPicker.key]: path });
                }
            }
        }
        function pick(id, key, kind) {
            if (instPicker.running) return;
            instPicker.target = id;
            instPicker.key = key;
            const args = ["zenity", "--file-selection", "--filename=" + Quickshell.env("HOME") + "/Pictures/"];
            if (kind === "folder") args.push("--directory", "--title=Выберите папку");
            else args.push("--title=Выберите фото", "--file-filter=Изображения | *.png *.PNG *.jpg *.jpeg *.JPG *.JPEG *.webp *.avif *.bmp", "--file-filter=Все файлы | *");
            instPicker.command = args;
            instPicker.running = true;
        }

        // ── add new ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: addCol.implicitHeight + 24
            radius: 14
            color: Qt.rgba(1, 1, 1, 0.05)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.08)
            ColumnLayout {
                id: addCol
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10
                RowLayout {
                    Text { text: "Добавить виджет"; color: root.fg; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Text { visible: !ic.adding; text: DesktopWidgets.instanceTypes.length + " видов"; color: root.fgFaint; font.pixelSize: 12 }
                    Item { Layout.fillWidth: true }
                    PillButton {
                        visible: !ic.adding
                        text: "Показать"
                        icon: "add"
                        onClicked: ic.adding = true
                    }
                    Repeater {
                        model: ic.adding ? DesktopWidgets.categories.filter(c => c.id !== "favorites") : []
                        PillButton {
                            required property var modelData
                            text: modelData.label
                            active: ic.addCategory === modelData.id
                            onClicked: ic.addCategory = modelData.id
                        }
                    }
                }
                Flow {
                    visible: ic.adding
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: DesktopWidgets.instanceTypes.filter(t => ic.addCategory === "all" || t.category === ic.addCategory)
                        Rectangle {
                            id: addBtn
                            required property var modelData
                            width: 150; height: 44
                            radius: 10
                            color: addMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10; anchors.rightMargin: 8
                                spacing: 8
                                MaterialSymbol { text: addBtn.modelData.icon; iconSize: 18; color: root.accent }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text { Layout.fillWidth: true; text: addBtn.modelData.title; color: root.fg; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                    Text { Layout.fillWidth: true; text: addBtn.modelData.subtitle; color: root.fgFaint; font.pixelSize: 10; elide: Text.ElideRight }
                                }
                                MaterialSymbol { text: "add"; iconSize: 16; color: root.fgDim }
                            }
                            MouseArea {
                                id: addMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const n = DesktopWidgets.instances.length;
                                    ic.focusId = DesktopWidgets.addInstance(addBtn.modelData.type, addBtn.modelData.sizes[0], 240 + (n % 8) * 40, 160 + (n % 8) * 40);
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            visible: DesktopWidgets.instances.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 20
            text: "Пока нет виджетов. Добавьте выше или перетащите из галереи на рабочем столе."
            color: root.fgFaint
            font.pixelSize: 13
        }

        ListModel { id: instIds }
        function syncIds() {
            const ids = DesktopWidgets.instances.map(p => p.id);
            for (let i = instIds.count - 1; i >= 0; i--)
                if (ids.indexOf(instIds.get(i).iid) === -1) instIds.remove(i);
            for (const id of ids) {
                let found = false;
                for (let i = 0; i < instIds.count; i++) if (instIds.get(i).iid === id) { found = true; break; }
                if (!found) instIds.append({ iid: id });
            }
        }
        Connections {
            target: DesktopWidgets
            function onInstancesChanged() { ic.syncIds(); }
        }
        Component.onCompleted: syncIds()

        Repeater {
            model: instIds
            delegate: Rectangle {
                id: instRow
                required property string iid
                readonly property var inst: DesktopWidgets.instanceById(iid) ?? ({ id: iid, type: "", size: "small", enable: false, opts: {} })
                readonly property var info: DesktopWidgets.typeInfo(inst.type) ?? ({ title: inst.type, sizes: [], options: [] })
                readonly property var opts: DesktopWidgets.optsFor(inst)
                readonly property bool focused: ic.focusId === iid
                Layout.fillWidth: true
                implicitHeight: rowLayout.implicitHeight + 24
                radius: 14
                color: focused ? Qt.rgba(0.04, 0.52, 1, 0.12) : Qt.rgba(1, 1, 1, 0.05)
                border.width: 1
                border.color: focused ? Qt.rgba(0.04, 0.52, 1, 0.55) : Qt.rgba(1, 1, 1, 0.08)
                Behavior on color { ColorAnimation { duration: 300 } }
                Component.onCompleted: if (focused) { ic.focusItem = instRow; focusScroll.restart(); }
                onFocusedChanged: if (focused) { ic.focusItem = instRow; focusScroll.restart(); }
                RowLayout {
                    id: rowLayout
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 16
                    Item {
                        Layout.preferredWidth: 150
                        Layout.preferredHeight: 150
                        Layout.alignment: Qt.AlignTop
                        Item {
                            anchors.centerIn: parent
                            width: face.implicitWidth
                            height: face.implicitHeight
                            scale: 146 / Math.max(width, height)
                            enabled: false
                            InstanceFace {
                                id: face
                                anchors.fill: parent
                                type: instRow.inst.type
                                size: instRow.inst.size
                                opts: instRow.opts
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        spacing: 9
                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { text: instRow.info.icon ?? "widgets"; iconSize: 18; color: root.accent }
                            Text { Layout.fillWidth: true; text: instRow.info.title; color: root.fg; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { text: instRow.inst.enable ? "На столе" : "В галерее"; color: instRow.inst.enable ? "#30d158" : root.fgFaint; font.pixelSize: 11 }
                            SettingToggle {
                                isOn: instRow.inst.enable
                                onToggle: DesktopWidgets.updateInstance(instRow.iid, { enable: !instRow.inst.enable })
                            }
                        }
                        Flow {
                            visible: (instRow.info.sizes?.length ?? 0) > 1
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: instRow.info.sizes ?? []
                                PillButton {
                                    required property string modelData
                                    text: ({ "small": "Маленький", "medium": "Средний", "large": "Большой" })[modelData] ?? modelData
                                    active: instRow.inst.size === modelData
                                    onClicked: DesktopWidgets.updateInstance(instRow.iid, { size: modelData })
                                }
                            }
                        }
                        Repeater {
                            model: DesktopWidgets.typeOptions(instRow.inst.type)
                            delegate: RowLayout {
                                id: optRow
                                required property var modelData
                                readonly property var val: instRow.opts[modelData.key]
                                Layout.fillWidth: true
                                spacing: 10
                                Text {
                                    Layout.preferredWidth: 150
                                    text: optRow.modelData.label
                                    color: root.fgDim
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                }
                                // choice
                                Flow {
                                    visible: optRow.modelData.kind === "choice"
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Repeater {
                                        model: optRow.modelData.kind === "choice" ? optRow.modelData.choices : []
                                        PillButton {
                                            required property var modelData
                                            text: modelData[1]
                                            active: optRow.val === modelData[0]
                                            onClicked: DesktopWidgets.updateInstanceOpts(instRow.iid, { [optRow.modelData.key]: modelData[0] })
                                        }
                                    }
                                }
                                // text
                                MiniTextField {
                                    visible: optRow.modelData.kind === "text"
                                    Layout.fillWidth: true
                                    text: optRow.modelData.kind === "text" ? String(optRow.val ?? "") : ""
                                    onCommitted: (t) => DesktopWidgets.updateInstanceOpts(instRow.iid, { [optRow.modelData.key]: t })
                                }
                                // toggle
                                Item { visible: optRow.modelData.kind === "toggle"; Layout.fillWidth: true }
                                SettingToggle {
                                    visible: optRow.modelData.kind === "toggle"
                                    isOn: !!optRow.val
                                    onToggle: DesktopWidgets.updateInstanceOpts(instRow.iid, { [optRow.modelData.key]: !optRow.val })
                                }
                                // number
                                SettingSlider {
                                    visible: optRow.modelData.kind === "number"
                                    Layout.fillWidth: true
                                    from: optRow.modelData.from ?? 0
                                    to: optRow.modelData.to ?? 100
                                    value: Number(optRow.val ?? 0)
                                    onMoved: (v) => DesktopWidgets.updateInstanceOpts(instRow.iid, { [optRow.modelData.key]: Math.round(v) })
                                }
                                // file / folder
                                Text {
                                    visible: optRow.modelData.kind === "file" || optRow.modelData.kind === "folder"
                                    Layout.fillWidth: true
                                    text: String(optRow.val || "не выбрано")
                                    color: root.fg
                                    font.pixelSize: 12
                                    elide: Text.ElideMiddle
                                }
                                PillButton {
                                    visible: optRow.modelData.kind === "file" || optRow.modelData.kind === "folder"
                                    text: "Выбрать…"
                                    icon: optRow.modelData.kind === "folder" ? "folder_open" : "image"
                                    onClicked: ic.pick(instRow.iid, optRow.modelData.key, optRow.modelData.kind)
                                }
                            }
                        }
                        WorkspaceSelector {
                            Layout.fillWidth: true
                            widgetId: "w_" + instRow.iid
                        }
                        RowLayout {
                            spacing: 6
                            Item { Layout.fillWidth: true }
                            PillButton { text: "Удалить"; icon: "delete"; onClicked: DesktopWidgets.deleteInstance(instRow.iid) }
                        }
                    }
                }
            }
        }
    }

    component PhotosCard: ColumnLayout {
        id: ph
        spacing: 14

        Process {
            id: photoPicker
            property string target: ""
            stdout: StdioCollector {
                onStreamFinished: {
                    const path = text.trim();
                    if (path.length === 0) return;
                    if (photoPicker.target === "") {
                        const list = DesktopWidgets.photos.slice();
                        const id = Date.now().toString(36);
                        list.push({ id: id, path: path, x: 200 + list.length * 30, y: 200 + list.length * 30, size: "large", radius: 24, enable: true, fit: "crop" });
                        Config.options.background.widgets.photos = list;
                    } else {
                        DesktopWidgets.updatePhoto(photoPicker.target, { path: path });
                    }
                }
            }
        }
        function pick(target) {
            if (photoPicker.running) return;
            photoPicker.target = target;
            photoPicker.command = ["zenity", "--file-selection", "--title=Выберите фото",
                "--filename=" + Quickshell.env("HOME") + "/Pictures/",
                "--file-filter=Изображения | *.png *.PNG *.jpg *.jpeg *.JPG *.JPEG *.webp *.avif *.gif *.bmp",
                "--file-filter=Все файлы | *"];
            photoPicker.running = true;
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Фото-рамки можно ставить сколько угодно. Добавьте новую здесь или перетащите из галереи на рабочем столе (категория «Фото»)."
                color: root.fgDim
                font.pixelSize: 13
            }
            PillButton { text: "Добавить фото"; icon: "add_photo_alternate"; onClicked: ph.pick("") }
        }

        Text {
            visible: DesktopWidgets.photos.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 30
            text: "Пока нет ни одной фото-рамки"
            color: root.fgFaint
            font.pixelSize: 13
        }

        ListModel { id: photoIds }
        function syncIds() {
            const ids = DesktopWidgets.photos.map(p => p.id);
            for (let i = photoIds.count - 1; i >= 0; i--)
                if (ids.indexOf(photoIds.get(i).pid) === -1) photoIds.remove(i);
            for (const id of ids) {
                let found = false;
                for (let i = 0; i < photoIds.count; i++) if (photoIds.get(i).pid === id) { found = true; break; }
                if (!found) photoIds.append({ pid: id });
            }
        }
        Connections {
            target: DesktopWidgets
            function onPhotosChanged() { ph.syncIds(); }
        }
        Component.onCompleted: syncIds()

        Repeater {
            model: photoIds
            delegate: Rectangle {
                id: photoRow
                required property string pid
                readonly property var modelData: DesktopWidgets.photoById(pid) ?? ({ id: pid, path: "", size: "small", radius: 24, fit: "crop", enable: false })
                Layout.fillWidth: true
                implicitHeight: photoRowLayout.implicitHeight + 24
                radius: 14
                color: Qt.rgba(1, 1, 1, 0.05)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.08)
                RowLayout {
                    id: photoRowLayout
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 14
                    Item {
                        Layout.preferredWidth: 120
                        Layout.preferredHeight: 120
                        PhotoFace {
                            anchors.centerIn: parent
                            path: photoRow.modelData.path
                            size: photoRow.modelData.size
                            radius: photoRow.modelData.radius
                            fit: photoRow.modelData.fit
                            readonly property var dd: DesktopWidgets.photoSizes[photoRow.modelData.size] ?? DesktopWidgets.photoSizes.small
                            unit: 110 / Math.max(dd.w, dd.h)
                            placeholderHint: false
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                Layout.fillWidth: true
                                text: photoRow.modelData.path ? photoRow.modelData.path.split("/").pop() : "Фото не выбрано"
                                color: root.fg
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                elide: Text.ElideMiddle
                            }
                            Text { text: photoRow.modelData.enable ? "На столе" : "В галерее"; color: photoRow.modelData.enable ? "#30d158" : root.fgFaint; font.pixelSize: 11 }
                            SettingToggle {
                                isOn: photoRow.modelData.enable
                                onToggle: DesktopWidgets.updatePhoto(photoRow.modelData.id, { enable: !photoRow.modelData.enable })
                            }
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: [["small", "Маленькое"], ["wide", "Широкое"], ["tall", "Вертикальное"], ["large", "Большое"]]
                                PillButton {
                                    required property var modelData
                                    text: modelData[1]
                                    active: photoRow.modelData.size === modelData[0]
                                    onClicked: DesktopWidgets.updatePhoto(photoRow.modelData.id, { size: modelData[0] })
                                }
                            }
                        }
                        RowLayout {
                            spacing: 6
                            PillButton { text: "Заполнить"; active: photoRow.modelData.fit !== "fit"; onClicked: DesktopWidgets.updatePhoto(photoRow.modelData.id, { fit: "crop" }) }
                            PillButton { text: "Вписать"; active: photoRow.modelData.fit === "fit"; onClicked: DesktopWidgets.updatePhoto(photoRow.modelData.id, { fit: "fit" }) }
                            Item { Layout.preferredWidth: 10 }
                            Text { text: "Скругление"; color: root.fgDim; font.pixelSize: 12 }
                            SettingSlider {
                                from: 0; to: 80
                                value: photoRow.modelData.radius
                                onMoved: (v) => DesktopWidgets.updatePhoto(photoRow.modelData.id, { radius: Math.round(v) })
                            }
                        }
                        WorkspaceSelector {
                            Layout.fillWidth: true
                            widgetId: "photo_" + photoRow.pid
                        }
                        RowLayout {
                            spacing: 6
                            PillButton { text: "Выбрать фото…"; icon: "image"; onClicked: ph.pick(photoRow.modelData.id) }
                            PillButton { text: "Удалить"; icon: "delete"; onClicked: DesktopWidgets.deletePhoto(photoRow.modelData.id) }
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
                                    GradientStop { position: 0; color: root.accent }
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
                                    let base = Config.options.background.widgets.music.buttonColor || root.accent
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
                    visible: false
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
                            placeholderText: root.accent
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
                            placeholderText: root.accent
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
                    label: "Стиль"
                    icon: "style"
                    PillButton { text: "Печенье (аналог.)"; active: Config.options.background.widgets.clock.style === "cookie"; onClicked: Config.options.background.widgets.clock.style = "cookie" }
                    PillButton { text: "Цифровые"; active: Config.options.background.widgets.clock.style === "digital"; onClicked: Config.options.background.widgets.clock.style = "digital" }
                }
                SettingRow {
                    label: "Стиль на экране блокировки"
                    icon: "lock"
                    PillButton { text: "Печенье"; active: Config.options.background.widgets.clock.styleLocked === "cookie"; onClicked: Config.options.background.widgets.clock.styleLocked = "cookie" }
                    PillButton { text: "Цифровые"; active: Config.options.background.widgets.clock.styleLocked === "digital"; onClicked: Config.options.background.widgets.clock.styleLocked = "digital" }
                }
                SettingRow {
                    label: "Только на экране блокировки"
                    icon: "visibility"
                    SettingToggle {
                        isOn: Config.options.background.widgets.clock.showOnlyWhenLocked
                        onToggle: Config.options.background.widgets.clock.showOnlyWhenLocked = !Config.options.background.widgets.clock.showOnlyWhenLocked
                    }
                }
                SettingRow {
                    label: "Подпись под часами"
                    icon: "format_quote"
                    SettingToggle {
                        isOn: Config.options.background.widgets.clock.quote.enable
                        onToggle: Config.options.background.widgets.clock.quote.enable = !Config.options.background.widgets.clock.quote.enable
                    }
                }
                MiniTextField {
                    Layout.fillWidth: true
                    visible: Config.options.background.widgets.clock.quote.enable
                    text: Config.options.background.widgets.clock.quote.text
                    placeholderText: "Текст подписи"
                    onCommitted: (t) => Config.options.background.widgets.clock.quote.text = t
                }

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
                    visible: false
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
                    visible: false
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
                            color: notePicker.currentFound ? root.accent : "#ff8080"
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
                    border.color: searchField.activeFocus ? root.accent : Qt.rgba(1, 1, 1, 0.12)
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
                                    color: noteItem.current ? root.accent : Qt.rgba(1, 1, 1, 0.5)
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
                    visible: false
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
                    visible: false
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
                MaterialSymbol { text: "bolt"; iconSize: 18; color: root.accent }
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
                MaterialSymbol { text: "bookmark"; iconSize: 18; color: root.accent }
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
                MaterialSymbol { text: "sticky_note_2"; iconSize: 18; color: root.accent }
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
                        iconColor: noteRow.modelData.pinned ? root.accent : Qt.rgba(1,1,1,0.35)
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
                MaterialSymbol { text: "checklist"; iconSize: 18; color: root.accent }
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
                        iconColor: taskRow.modelData.done ? root.accent : Qt.rgba(1,1,1,0.5)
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
        property bool isCollapsed: false
        signal toggleEnabled(bool value)
        property bool showWorkspaceSelector: configEntryName !== ""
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
                color: "transparent"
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
                            ? Qt.rgba(10/255, 132/255, 255/255, 0.25)
                            : Qt.rgba(1,1,1,0.08)
                        Behavior on color { ColorAnimation { duration: 200 } }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: cardRoot.cardIcon
                            iconSize: 18
                            color: cardRoot.cardEnabled ? root.accent : Qt.rgba(1,1,1,0.45)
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
                        visible: false

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: (configEntry && configEntry.draggable) ? "open_with" : "lock"
                            iconSize: 16
                            color: (configEntry && configEntry.draggable) ? root.accent : Qt.rgba(1,1,1,0.4)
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
                        visible: false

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
                        color: cardRoot.cardEnabled ? root.accent : Qt.rgba(1,1,1,0.15)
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
                    visible: !cardRoot.isCollapsed
                    sourceComponent: cardRoot.cardContent
                    opacity: visible ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }

                // Card content 2 (customization controls)
                Loader {
                    Layout.fillWidth: true
                    visible: cardRoot.cardContent2 !== null && !cardRoot.isCollapsed
                    sourceComponent: cardRoot.cardContent2
                    opacity: visible ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }

                // Workspace selector
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: !cardRoot.isCollapsed && cardRoot.showWorkspaceSelector
                    opacity: visible ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.07) }

                    WorkspaceSelector {
                        Layout.fillWidth: true
                        widgetId: cardRoot.configEntryName
                    }
                }
            }
        }
    }

    // Per-widget workspace picker: "on all workspaces" switch + toggles 1–10 (several at once).
    // widgetId: config name ("clock"), "photo_<id>" or "w_<id>".
    component WorkspaceSelector: ColumnLayout {
        id: wsSel
        property string widgetId: ""
        // re-evaluate when any widget config changes
        readonly property var _dep: [Config.options.background.widgets, DesktopWidgets.photos, DesktopWidgets.instances]
        readonly property bool all: { _dep; return DesktopWidgets.showsOnAllWorkspaces(widgetId); }
        readonly property var list: { _dep; return DesktopWidgets.workspacesOf(widgetId); }
        spacing: 8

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
                color: wsSel.all ? root.accent : Qt.rgba(1,1,1,0.12)
                Behavior on color { ColorAnimation { duration: 200 } }
                Rectangle {
                    width: 14; height: 14; radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    x: wsSel.all ? parent.width - width - 3 : 3
                    color: "white"
                    Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DesktopWidgets.toggleAllWorkspaces(wsSel.widgetId)
                }
            }
        }

        Text {
            visible: !wsSel.all
            text: "Отметьте столы, на которых показывать виджет"
            font.pixelSize: 11
            color: Qt.rgba(1,1,1,0.4)
        }

        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: !wsSel.all
            Repeater {
                model: 10
                delegate: Rectangle {
                    required property int index
                    readonly property int wsNum: index + 1
                    readonly property bool wsActive: wsSel.list.indexOf(wsNum) !== -1
                    width: 34; height: 28; radius: 6
                    color: wsActive ? Qt.rgba(10/255, 132/255, 255/255, 0.3) : Qt.rgba(1,1,1,0.08)
                    border.color: wsActive ? Qt.rgba(10/255, 132/255, 255/255, 0.6) : Qt.rgba(1,1,1,0.12)
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: parent.wsNum.toString()
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: parent.wsActive ? root.accent : Qt.rgba(1,1,1,0.4)
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: DesktopWidgets.toggleWorkspace(wsSel.widgetId, parent.wsNum)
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
                color: wsActive ? Qt.rgba(10/255, 132/255, 255/255, 0.3) : Qt.rgba(1, 1, 1, 0.08)
                border.color: wsActive ? Qt.rgba(10/255, 132/255, 255/255, 0.6) : Qt.rgba(1, 1, 1, 0.12)
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: wsNum.toString()
                    font.pixelSize: 10
                    color: wsActive ? root.accent : Qt.rgba(1, 1, 1, 0.4)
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
        color: active ? Qt.rgba(10/255, 132/255, 255/255, 0.3) : pillMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
        border.color: active ? root.accent : Qt.rgba(1, 1, 1, 0.12)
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
                color: pill.active ? root.accent : Qt.rgba(1, 1, 1, 0.75)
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
        color: isOn ? root.accent : Qt.rgba(1,1,1,0.12)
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
                    color: root.accent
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
                border.color: root.accent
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
