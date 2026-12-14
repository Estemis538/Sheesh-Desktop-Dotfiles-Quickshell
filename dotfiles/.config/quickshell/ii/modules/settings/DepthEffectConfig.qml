import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.background

ContentPage {
    id: page
    forceWidth: true

    readonly property var cfg: Config.options.background.depthEffect
    readonly property string wallpaperPath: Config.options.background.wallpaperPath
    readonly property bool bgMatches: cfg.backgroundPath === wallpaperPath
    readonly property string shownBackground: cfg.backgroundPath.length > 0 ? cfg.backgroundPath : wallpaperPath

    function fileName(p) { return p ? p.split("/").pop() : ""; }

    // ---------- Presets (logic lives in services/DepthPresets.qml) ----------
    readonly property var presets: DepthPresets.presets
    readonly property var activePresetObj: DepthPresets.activePreset
    // Changes to anything stored in a preset → auto-save into the active preset
    readonly property string snapshot: JSON.stringify([cfg.backgroundPath, cfg.foregroundPath, DepthPresets.currentSettings()])
    onSnapshotChanged: if (cfg.activePreset && !DepthPresets.applying) autoSaveTimer.restart()
    Timer {
        id: autoSaveTimer
        interval: 600
        onTriggered: if (!DepthPresets.applying) DepthPresets.updateActive()
    }

    // ---------- File pickers / helpers ----------
    Process {
        id: picker
        property string target: "" // "background" | "foreground"
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length === 0) return;
                page.cfg.activePreset = "";
                if (picker.target === "background") {
                    page.cfg.backgroundPath = path;
                    applyWallpaperTimer.path = path;
                    applyWallpaperTimer.restart();
                } else {
                    // Tie the subject to the photo it was cut from, so another wallpaper never gets it
                    if (!page.cfg.backgroundPath)
                        page.cfg.backgroundPath = page.wallpaperPath;
                    page.cfg.foregroundPath = path;
                }
                page.cfg.enable = true;
                sizeCheck.recheck();
            }
        }
    }
    function pick(target, title) {
        if (picker.running) return;
        picker.target = target;
        const start = target === "foreground" && cfg.backgroundPath ? cfg.backgroundPath : (cfg.backgroundPath || wallpaperPath);
        picker.command = ["zenity", "--file-selection", "--title=" + title,
            "--filename=" + start.substring(0, start.lastIndexOf("/") + 1),
            "--file-filter=Изображения | *.png *.PNG *.jpg *.jpeg *.JPG *.webp *.avif",
            "--file-filter=Все файлы | *"];
        picker.running = true;
    }
    // Let the config write land before switchwall rewrites the file
    Timer {
        id: applyWallpaperTimer
        property string path: ""
        interval: 700
        onTriggered: Wallpapers.apply(path)
    }

    // Aspect ratio check: the subject must line up with the photo
    Process {
        id: sizeCheck
        property string result: ""
        function recheck() {
            if (!page.cfg.foregroundPath || !page.shownBackground) { result = ""; return; }
            running = false;
            command = ["magick", "identify", "-format", "%w %h\n", page.shownBackground + "[0]", page.cfg.foregroundPath + "[0]"];
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").map(l => l.split(" ").map(Number));
                if (lines.length < 2) { sizeCheck.result = "error"; return; }
                const a = lines[0][0] / lines[0][1], b = lines[1][0] / lines[1][1];
                sizeCheck.result = Math.abs(a - b) < 0.01 ? "ok" : `${lines[0][0]}×${lines[0][1]} / ${lines[1][0]}×${lines[1][1]}`;
            }
        }
    }
    // Re-check whenever either photo changes (also covers the config loading after start)
    readonly property string checkKey: cfg.foregroundPath + "|" + shownBackground
    onCheckKeyChanged: sizeCheck.recheck()
    Component.onCompleted: sizeCheck.recheck()

    // Optional automatic cut-out (if rembg is installed)
    property bool rembgAvailable: false
    Process {
        id: rembgCheck
        command: ["sh", "-c", "command -v rembg"]
        Component.onCompleted: running = true
        onExited: code => page.rembgAvailable = (code === 0)
    }
    Process {
        id: cutout
        property string output: ""
        onExited: code => {
            if (code === 0) {
                if (!page.cfg.backgroundPath)
                    page.cfg.backgroundPath = page.wallpaperPath;
                page.cfg.foregroundPath = output;
                page.cfg.enable = true;
                sizeCheck.recheck();
            }
        }
    }
    function autoCut() {
        const src = cfg.backgroundPath || wallpaperPath;
        const dir = Directories.home.replace("file://", "") + "/Pictures/depth-effect";
        const base = fileName(src).replace(/\.[^.]+$/, "");
        cutout.output = `${dir}/${base}-subject.png`;
        cutout.command = ["sh", "-c", `mkdir -p "$1" && rembg i "$2" "$3"`, "sh", dir, src, cutout.output];
        cutout.running = true;
    }

    // ---------- Preview ----------
    ContentSection {
        icon: "layers"
        title: Translation.tr("Depth Effect")

        ConfigRow {
            uniform: true
            ConfigSwitch {
                buttonIcon: "check"
                text: Translation.tr("Включить")
                checked: page.cfg.enable
                onCheckedChanged: page.cfg.enable = checked
            }
            ConfigSwitch {
                buttonIcon: "open_with"
                text: Translation.tr("Двигать на рабочем столе")
                checked: page.cfg.editMode
                onCheckedChanged: page.cfg.editMode = checked
            }
        }

        // Live preview (scaled-down screen)
        Rectangle {
            id: preview
            Layout.fillWidth: true
            Layout.preferredHeight: width * screenH / screenW
            radius: 18
            color: Appearance.colors.colLayer2
            clip: true
            readonly property real screenW: Quickshell.screens[0]?.width ?? 1920
            readonly property real screenH: Quickshell.screens[0]?.height ?? 1080

            Item {
                id: fakeScreen
                width: preview.screenW
                height: preview.screenH
                scale: preview.width / preview.screenW
                transformOrigin: Item.TopLeft

                Image {
                    id: previewBg
                    anchors.fill: parent
                    source: page.shownBackground ? "file://" + page.shownBackground : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 1600
                }
                DepthClock {
                    id: previewClock
                    wallpaperItem: previewBg
                    x: page.cfg.x * fakeScreen.width - width / 2
                    y: page.cfg.y * fakeScreen.height - height / 2
                    sampleX: x
                    sampleY: y
                }
                Image {
                    anchors.fill: parent
                    source: page.cfg.foregroundPath ? "file://" + page.cfg.foregroundPath : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 1600
                }
                // Drag the clock right in the preview
                MouseArea {
                    x: previewClock.x
                    y: previewClock.y
                    width: previewClock.width
                    height: previewClock.height
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real gx: 0
                    property real gy: 0
                    onPressed: mouse => { gx = mouse.x - width / 2; gy = mouse.y - height / 2; }
                    onPositionChanged: mouse => {
                        if (!pressed) return;
                        const p = mapToItem(fakeScreen, mouse.x - gx, mouse.y - gy);
                        page.cfg.x = Math.round(Math.max(0, Math.min(1, p.x / fakeScreen.width)) * 1000) / 1000;
                        page.cfg.y = Math.round(Math.max(0, Math.min(1, p.y / fakeScreen.height)) * 1000) / 1000;
                    }
                    onWheel: wheel => page.cfg.size = Math.max(40, Math.min(600, page.cfg.size + (wheel.angleDelta.y > 0 ? 8 : -8)))
                }
            }

            StyledText {
                visible: !page.cfg.foregroundPath
                anchors.centerIn: parent
                width: parent.width - 40
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: Translation.tr("Выбери полное фото и главную деталь (PNG с прозрачным фоном)")
                color: "white"
                style: Text.Outline
                styleColor: "#80000000"
            }
        }
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            wrapMode: Text.Wrap
            color: Appearance.colors.colSubtext
            font.pixelSize: Appearance.font.pixelSize.small
            text: Translation.tr("Часы можно тянуть мышкой прямо в превью, колесо — размер.")
        }
    }

    // ---------- Presets ----------
    ContentSection {
        icon: "collections_bookmark"
        title: Translation.tr("Пресеты")

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            wrapMode: Text.Wrap
            color: Appearance.colors.colSubtext
            font.pixelSize: Appearance.font.pixelSize.small
            text: page.presets.length === 0
                ? Translation.tr("Выбери два фото ниже, настрой часы и нажми «Сохранить как пресет». Потом между пресетами можно переключаться одним кликом.")
                : Translation.tr("Клик по карточке — поставить обои с эффектом. Изменения часов сохраняются в выбранный пресет автоматически.")
        }

        Flow {
            Layout.fillWidth: true
            spacing: 10
            visible: page.presets.length > 0

            Repeater {
                model: page.presets
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool active: page.cfg.activePreset === modelData.id
                    width: 200
                    height: 112 + 30
                    radius: 14
                    color: active ? Appearance.colors.colPrimaryContainer : Appearance.colors.colLayer2
                    border.width: active ? 2 : 0
                    border.color: Appearance.colors.colPrimary

                    Rectangle {
                        id: thumb
                        x: 4; y: 4
                        width: parent.width - 8
                        height: 104
                        radius: 11
                        clip: true
                        color: Appearance.colors.colLayer3
                        Image {
                            anchors.fill: parent
                            source: card.modelData.backgroundPath ? "file://" + card.modelData.backgroundPath : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 400
                            asynchronous: true
                        }
                        // Tiny clock hint at the saved position, under the subject
                        Text {
                            readonly property var st: card.modelData.settings ?? {}
                            x: (st.x ?? 0.5) * parent.width - width / 2
                            y: (st.y ?? 0.24) * parent.height - height / 2
                            text: Qt.formatTime(new Date(), "hh:mm")
                            color: "white"
                            font.pixelSize: Math.max(8, (st.size ?? 180) * parent.width / (Quickshell.screens[0]?.width ?? 1920))
                            font.weight: Font.Bold
                            style: Text.Raised
                            styleColor: "#40000000"
                        }
                        Image {
                            anchors.fill: parent
                            source: card.modelData.foregroundPath ? "file://" + card.modelData.foregroundPath : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 400
                            asynchronous: true
                        }
                    }
                    StyledText {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 8
                        anchors.bottomMargin: 7
                        elide: Text.ElideRight
                        text: card.modelData.name
                        font.weight: card.active ? Font.DemiBold : Font.Normal
                        color: card.active ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnLayer2
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: DepthPresets.apply(card.modelData)
                    }
                }
            }
        }

        // Save / rename / delete
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            MaterialTextField {
                id: presetName
                Layout.fillWidth: true
                placeholderText: page.activePresetObj ? Translation.tr("Новое имя пресета") : Translation.tr("Имя нового пресета")
                text: ""
            }
            RippleButtonWithIcon {
                visible: !!page.activePresetObj
                materialIcon: "edit"
                mainText: Translation.tr("Переименовать")
                enabled: presetName.text.trim().length > 0
                onClicked: {
                    DepthPresets.rename(page.cfg.activePreset, presetName.text);
                    presetName.text = "";
                }
            }
            RippleButtonWithIcon {
                materialIcon: "bookmark_add"
                mainText: Translation.tr("Сохранить как пресет")
                enabled: page.cfg.foregroundPath.length > 0
                onClicked: {
                    DepthPresets.save(presetName.text);
                    presetName.text = "";
                }
            }
            RippleButtonWithIcon {
                visible: !!page.activePresetObj
                materialIcon: "delete"
                mainText: Translation.tr("Удалить")
                onClicked: DepthPresets.remove(page.cfg.activePreset)
            }
        }
        StyledText {
            visible: !page.activePresetObj && page.cfg.foregroundPath.length > 0 && page.presets.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: 8
            wrapMode: Text.Wrap
            color: Appearance.colors.colTertiary
            font.pixelSize: Appearance.font.pixelSize.small
            text: Translation.tr("Текущая пара фото ещё не сохранена — нажми «Сохранить как пресет».")
        }
    }

    // ---------- Photos ----------
    ContentSection {
        icon: "image"
        title: Translation.tr("Фото")

        ContentSubsection {
            title: Translation.tr("1. Полное фото (станет обоями)")
            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideMiddle
                    text: page.cfg.backgroundPath ? page.fileName(page.cfg.backgroundPath) : Translation.tr("Текущие обои: ") + page.fileName(page.wallpaperPath)
                    color: Appearance.colors.colOnLayer1
                }
                RippleButtonWithIcon {
                    materialIcon: "image_search"
                    mainText: Translation.tr("Выбрать")
                    onClicked: page.pick("background", "Полное фото")
                }
                RippleButtonWithIcon {
                    visible: page.cfg.backgroundPath.length > 0 && !page.bgMatches
                    materialIcon: "wallpaper"
                    mainText: Translation.tr("Поставить обоями")
                    onClicked: Wallpapers.apply(page.cfg.backgroundPath)
                }
            }
        }

        ContentSubsection {
            title: Translation.tr("2. Главная деталь (вырезанный объект, PNG)")
            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideMiddle
                    text: page.cfg.foregroundPath ? page.fileName(page.cfg.foregroundPath) : Translation.tr("Не выбрана")
                    color: Appearance.colors.colOnLayer1
                }
                RippleButtonWithIcon {
                    materialIcon: "person_pin"
                    mainText: Translation.tr("Выбрать")
                    onClicked: page.pick("foreground", "Главная деталь (PNG с прозрачностью)")
                }
                RippleButtonWithIcon {
                    visible: page.rembgAvailable
                    enabled: !cutout.running
                    materialIcon: "auto_fix_high"
                    mainText: cutout.running ? Translation.tr("Вырезаю…") : Translation.tr("Вырезать авто")
                    onClicked: page.autoCut()
                }
                RippleButtonWithIcon {
                    visible: page.cfg.foregroundPath.length > 0
                    materialIcon: "close"
                    mainText: Translation.tr("Убрать")
                    onClicked: page.cfg.foregroundPath = ""
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.pixelSize.small
            color: {
                if (!page.bgMatches || (sizeCheck.result !== "ok" && sizeCheck.result !== ""))
                    return Appearance.colors.colError;
                return Appearance.colors.colSubtext;
            }
            text: {
                if (!page.bgMatches)
                    return Translation.tr("Сейчас стоят другие обои — эффект скрыт. Нажми «Поставить обоями».");
                if (sizeCheck.result === "ok")
                    return Translation.tr("✓ Фото совпадают по пропорциям — деталь ляжет ровно поверх.");
                if (sizeCheck.result === "error")
                    return Translation.tr("Не удалось прочитать одно из фото.");
                if (sizeCheck.result !== "")
                    return Translation.tr("Пропорции разные (%1) — деталь должна быть того же размера, что и полное фото.").arg(sizeCheck.result);
                return Translation.tr("Деталь — это то же фото, где оставлен только объект, а фон прозрачный (вырежи в remove.bg, GIMP или Photoshop).");
            }
        }
    }

    // ---------- Templates ----------
    ContentSection {
        icon: "dashboard_customize"
        title: Translation.tr("Шаблон")

        ConfigSelectionArray {
            currentValue: page.cfg.layout
            onSelected: v => page.cfg.layout = v
            options: [
                { displayName: Translation.tr("Классика"), icon: "schedule", value: "classic" },
                { displayName: Translation.tr("Столбиком"), icon: "view_agenda", value: "stacked" },
                { displayName: Translation.tr("Минимал"), icon: "remove", value: "minimal" },
                { displayName: Translation.tr("Дата снизу"), icon: "vertical_align_bottom", value: "dateBelow" },
                { displayName: Translation.tr("Журнал"), icon: "newspaper", value: "editorial" }
            ]
        }
    }

    ContentSection {
        icon: "auto_awesome"
        title: Translation.tr("Эффект")

        ConfigSelectionArray {
            currentValue: page.cfg.style
            onSelected: v => page.cfg.style = v
            options: [
                { displayName: Translation.tr("Глянец"), icon: "flare", value: "glossy" },
                { displayName: Translation.tr("Стекло"), icon: "blur_on", value: "glass" },
                { displayName: Translation.tr("Жидкое стекло"), icon: "water_drop", value: "liquid" },
                { displayName: Translation.tr("Сплошной"), icon: "circle", value: "solid" },
                { displayName: Translation.tr("Контур"), icon: "radio_button_unchecked", value: "outline" },
                { displayName: Translation.tr("Градиент"), icon: "gradient", value: "gradient" },
                { displayName: Translation.tr("Неон"), icon: "bolt", value: "neon" }
            ]
        }

        ContentSubsection {
            title: Translation.tr("Цвет")
            ConfigSelectionArray {
                currentValue: page.cfg.colorMode
                onSelected: v => page.cfg.colorMode = v
                options: [
                    { displayName: Translation.tr("Белый"), icon: "light_mode", value: "white" },
                    { displayName: Translation.tr("Тема"), icon: "palette", value: "theme" },
                    { displayName: Translation.tr("Чёрный"), icon: "dark_mode", value: "black" },
                    { displayName: Translation.tr("Свой"), icon: "colorize", value: "custom" }
                ]
            }
            MaterialTextField {
                visible: page.cfg.colorMode === "custom"
                Layout.fillWidth: true
                placeholderText: "#ffffff"
                text: page.cfg.customColor
                onTextChanged: page.cfg.customColor = text
            }
        }

        ContentSubsection {
            visible: page.cfg.style === "gradient" || page.cfg.style === "neon"
            title: Translation.tr("Градиент / цвет неона")
            ConfigSelectionArray {
                currentValue: page.cfg.gradientPreset
                onSelected: v => page.cfg.gradientPreset = v
                options: [
                    { displayName: Translation.tr("Закат"), icon: "wb_twilight", value: "sunset" },
                    { displayName: Translation.tr("Океан"), icon: "water", value: "ocean" },
                    { displayName: Translation.tr("Аврора"), icon: "nights_stay", value: "aurora" },
                    { displayName: Translation.tr("Конфета"), icon: "cake", value: "candy" },
                    { displayName: Translation.tr("Огонь"), icon: "local_fire_department", value: "fire" },
                    { displayName: Translation.tr("Серебро"), icon: "contrast", value: "mono" }
                ]
            }
        }

        ConfigSlider {
            text: Translation.tr("Прозрачность")
            buttonIcon: "opacity"
            value: page.cfg.opacity
            from: 0.2
            to: 1
            onValueChanged: page.cfg.opacity = Math.round(value * 100) / 100
        }
        ConfigRow {
            uniform: true
            ConfigSwitch {
                buttonIcon: "shadow"
                text: Translation.tr("Мягкая тень")
                checked: page.cfg.shadow
                onCheckedChanged: page.cfg.shadow = checked
            }
            ConfigSwitch {
                buttonIcon: "border_style"
                text: Translation.tr("Обводка текста")
                checked: page.cfg.rim
                onCheckedChanged: page.cfg.rim = checked
            }
        }
    }

    // ---------- Font ----------
    ContentSection {
        icon: "font_download"
        title: Translation.tr("Шрифт")

        ConfigSelectionArray {
            currentValue: page.cfg.font
            onSelected: v => page.cfg.font = v
            options: [
                { displayName: Translation.tr("Как iPhone"), icon: "phone_iphone", value: "inter" },
                { displayName: "Oswald", icon: "height", value: "oswald" },
                { displayName: "League Gothic", icon: "height", value: "leaguegothic" },
                { displayName: "Big Shoulders", icon: "height", value: "bigshoulders" },
                { displayName: "Antonio", icon: "height", value: "antonio" },
                { displayName: "Teko", icon: "height", value: "teko" },
                { displayName: "Barlow Black", icon: "height", value: "barlowblack" },
                { displayName: "Saira Black", icon: "height", value: "sairablack" },
                { displayName: "Alumni", icon: "height", value: "alumni" },
                { displayName: "Six Caps", icon: "height", value: "sixcaps" },
                { displayName: "Flex", icon: "text_fields", value: "flex" },
                { displayName: Translation.tr("Округлый"), icon: "rounded_corner", value: "rounded" },
                { displayName: Translation.tr("Узкий"), icon: "compress", value: "condensed" },
                { displayName: Translation.tr("Широкий"), icon: "expand", value: "wide" },
                { displayName: Translation.tr("Курсив"), icon: "format_italic", value: "italic" },
                { displayName: "Outfit", icon: "match_case", value: "outfit" },
                { displayName: "Bebas", icon: "height", value: "bebas" },
                { displayName: "Anton", icon: "format_bold", value: "anton" },
                { displayName: "Playfair", icon: "serif", value: "playfair" },
                { displayName: "DM Serif", icon: "history_edu", value: "dmserif" },
                { displayName: "Unbounded", icon: "fit_width", value: "unbounded" },
                { displayName: "Space", icon: "rocket_launch", value: "spacegrotesk" },
                { displayName: "Orbitron", icon: "memory", value: "orbitron" },
                { displayName: "Righteous", icon: "airwave", value: "righteous" },
                { displayName: "Monoton", icon: "line_weight", value: "monoton" },
                { displayName: "Pacifico", icon: "brush", value: "pacifico" },
                { displayName: "Fira", icon: "title", value: "fira" },
                { displayName: Translation.tr("Сжатый"), icon: "unfold_less", value: "compressed" },
                { displayName: Translation.tr("С засечками"), icon: "format_quote", value: "serif" },
                { displayName: "Cantarell", icon: "text_format", value: "cantarell" }
            ]
        }
        ConfigSlider {
            text: Translation.tr("Толщина")
            buttonIcon: "format_bold"
            usePercentTooltip: false
            value: page.cfg.weight
            from: 100
            to: 900
            stopIndicatorValues: [600]
            onValueChanged: page.cfg.weight = Math.round(value)
        }
        ConfigSlider {
            text: Translation.tr("Межбуквенный")
            buttonIcon: "format_letter_spacing"
            usePercentTooltip: false
            value: page.cfg.letterSpacing
            from: -10
            to: 30
            stopIndicatorValues: [0]
            onValueChanged: page.cfg.letterSpacing = Math.round(value)
        }
    }

    // ---------- Size & position ----------
    ContentSection {
        icon: "open_with"
        title: Translation.tr("Размер и положение")

        ConfigSpinBox {
            icon: "format_size"
            text: Translation.tr("Размер времени (px)")
            value: page.cfg.size
            from: 40
            to: 600
            stepSize: 4
            onValueChanged: page.cfg.size = value
        }
        ConfigSlider {
            text: Translation.tr("Размер даты")
            buttonIcon: "text_fields"
            value: page.cfg.dateScale
            from: 0.06
            to: 0.4
            onValueChanged: page.cfg.dateScale = Math.round(value * 100) / 100
        }
        ConfigSlider {
            text: Translation.tr("Отступ даты")
            buttonIcon: "vertical_distribute"
            usePercentTooltip: false
            value: page.cfg.dateGap
            from: -100
            to: 200
            stopIndicatorValues: [0]
            onValueChanged: page.cfg.dateGap = Math.round(value)
        }
        ConfigSlider {
            visible: page.cfg.layout === "stacked"
            text: Translation.tr("Между строками")
            buttonIcon: "format_line_spacing"
            usePercentTooltip: false
            value: page.cfg.lineGap
            from: -200
            to: 200
            stopIndicatorValues: [0]
            onValueChanged: page.cfg.lineGap = Math.round(value)
        }
        ConfigSlider {
            text: Translation.tr("По горизонтали")
            buttonIcon: "swap_horiz"
            value: page.cfg.x
            from: 0
            to: 1
            stopIndicatorValues: [0.5]
            onValueChanged: page.cfg.x = Math.round(value * 1000) / 1000
        }
        ConfigSlider {
            text: Translation.tr("По вертикали")
            buttonIcon: "swap_vert"
            value: page.cfg.y
            from: 0
            to: 1
            onValueChanged: page.cfg.y = Math.round(value * 1000) / 1000
        }
    }

    ContentSection {
        icon: "schedule"
        title: Translation.tr("Время и дата")

        ConfigRow {
            uniform: true
            ConfigSwitch {
                buttonIcon: "calendar_today"
                text: Translation.tr("Показывать дату")
                checked: page.cfg.showDate
                onCheckedChanged: page.cfg.showDate = checked
            }
            ConfigSwitch {
                buttonIcon: "lock"
                text: Translation.tr("На экране блокировки")
                checked: page.cfg.showWhenLocked
                onCheckedChanged: page.cfg.showWhenLocked = checked
            }
        }
        ConfigRow {
            uniform: true
            ConfigSwitch {
                buttonIcon: "avg_time"
                text: Translation.tr("24-часовой формат")
                checked: page.cfg.use24h
                onCheckedChanged: page.cfg.use24h = checked
            }
            ConfigSwitch {
                buttonIcon: "exposure_zero"
                text: Translation.tr("Ведущий ноль (09:05)")
                checked: page.cfg.leadingZero
                onCheckedChanged: page.cfg.leadingZero = checked
            }
        }
    }
}
