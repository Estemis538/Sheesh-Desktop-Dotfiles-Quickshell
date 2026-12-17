//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// Desktop shortcut properties window ("Создать ярлык" / "Свойства ярлыка").
// Env: QS_SHORTCUT_ID = edit an existing shortcut, QS_SHORTCUT_KIND = preselect kind.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ApplicationWindow {
    id: root
    visible: true
    title: editing ? "Свойства ярлыка" : "Создать ярлык"

    width: 600
    height: 700
    minimumWidth: 460
    minimumHeight: 560

    readonly property string shortcutId: Quickshell.env("QS_SHORTCUT_ID") || ""
    readonly property bool editing: shortcutId !== ""

    property string kind: {
        const k = Quickshell.env("QS_SHORTCUT_KIND") || "app";
        return DesktopShortcuts.kinds.includes(k) || k === "template" ? k : "app";
    }
    property string target: ""
    property string iconSpec: ""
    property bool nameTouched: false
    property bool prefilled: false

    // Theme colors
    readonly property color cBg: Appearance.colors.colLayer0
    readonly property color cCard: Appearance.colors.colLayer1
    readonly property color cField: Appearance.colors.colLayer2
    readonly property color cText: Appearance.colors.colOnLayer0
    readonly property color cSub: Appearance.colors.colSubtext
    readonly property color cAccent: Appearance.colors.colPrimary
    readonly property color cOnAccent: Appearance.colors.colOnPrimary
    readonly property color cOutline: Appearance.colors.colOutlineVariant
    readonly property string fontFamily: Appearance.font.family.main

    color: cBg

    // Closing the window must end this separate quickshell process (otherwise it lingers).
    onClosing: Qt.quit()

    readonly property var kindDefs: [
        { kind: "app", label: "Приложение", icon: "apps" },
        { kind: "command", label: "Команда", icon: "terminal" },
        { kind: "folder", label: "Папка", icon: "folder" },
        { kind: "file", label: "Файл", icon: "description" },
        { kind: "url", label: "Ссылка", icon: "link" },
        { kind: "template", label: "Шаблоны", icon: "auto_awesome" }
    ]
    readonly property bool isTemplate: kind === "template"

    readonly property string previewUrl: {
        DesktopEntries.applications.values; // re-evaluate once .desktop entries are loaded
        return DesktopShortcuts.iconUrl(iconSpec, kind, target);
    }
    readonly property bool canSave: nameInput.text.trim() !== "" && target.trim() !== ""

    // Prefill once the service has read the JSON file.
    Connections {
        target: DesktopShortcuts
        function onLoadedChanged() { root.prefill(); }
    }
    Component.onCompleted: prefill()

    function prefill() {
        if (prefilled || !DesktopShortcuts.loaded) return;
        prefilled = true;
        if (!editing) return;
        const it = DesktopShortcuts.find(shortcutId);
        if (!it) return;
        kind = it.kind;
        target = it.target;
        iconSpec = it.icon;
        nameInput.text = it.name;
        nameTouched = true;
    }

    function autoName() {
        if (nameTouched || target === "") return;
        nameInput.text = DesktopShortcuts.defaultName(kind, target);
    }

    function save() {
        if (!canSave || !DesktopShortcuts.loaded) return;
        const data = { kind: kind, name: nameInput.text, icon: iconSpec, target: target };
        if (editing) DesktopShortcuts.update(shortcutId, data);
        else DesktopShortcuts.add(data);
        DesktopShortcuts.flush();
        root.close();
    }

    function remove() {
        DesktopShortcuts.removeMany([shortcutId]);
        DesktopShortcuts.flush();
        root.close();
    }

    function localPath(url) {
        const s = url.toString();
        return s.startsWith("file://") ? decodeURIComponent(s.substring(7)) : s;
    }

    // ---------- dialogs ----------
    FileDialog {
        id: iconDialog
        title: "Выберите изображение для иконки"
        currentFolder: StandardPaths.standardLocations(StandardPaths.PicturesLocation)[0]
        nameFilters: ["Изображения (*.png *.svg *.jpg *.jpeg *.webp *.ico *.xpm)", "Все файлы (*)"]
        onAccepted: root.iconSpec = root.localPath(selectedFile)
    }
    FileDialog {
        id: fileDialog
        title: root.kind === "command" ? "Выберите исполняемый файл" : "Выберите файл"
        currentFolder: StandardPaths.standardLocations(StandardPaths.HomeLocation)[0]
        onAccepted: {
            const p = root.localPath(selectedFile);
            root.target = root.kind === "command" ? `"${p}"` : p;
            root.autoName();
        }
    }
    FolderDialog {
        id: folderDialog
        title: "Выберите папку"
        currentFolder: StandardPaths.standardLocations(StandardPaths.HomeLocation)[0]
        onAccepted: {
            root.target = root.localPath(selectedFolder);
            root.autoName();
        }
    }

    // ---------- reusable bits ----------
    component Label_: Text {
        color: root.cSub
        font.family: root.fontFamily
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    component Field: TextField {
        Layout.fillWidth: true
        color: root.cText
        placeholderTextColor: root.cSub
        selectionColor: root.cAccent
        selectedTextColor: root.cOnAccent
        font.family: root.fontFamily
        font.pixelSize: 13
        padding: 10
        background: Rectangle {
            color: root.cField
            radius: 10
            border.width: parent.activeFocus ? 2 : 1
            border.color: parent.activeFocus ? root.cAccent : root.cOutline
        }
    }

    component Btn: Button {
        id: btn
        property bool primary: false
        property bool danger: false
        font.family: root.fontFamily
        font.pixelSize: 13
        padding: 10
        leftPadding: 16
        rightPadding: 16
        opacity: enabled ? 1 : 0.45
        background: Rectangle {
            radius: 10
            color: btn.danger ? (btn.hovered ? Qt.darker(Appearance.m3colors.m3error, 1.1) : Appearance.m3colors.m3error)
                 : btn.primary ? (btn.hovered ? Qt.lighter(root.cAccent, 1.1) : root.cAccent)
                 : (btn.hovered ? Appearance.colors.colLayer2Hover : root.cField)
            border.width: btn.primary || btn.danger ? 0 : 1
            border.color: root.cOutline
        }
        contentItem: Text {
            text: btn.text
            font: btn.font
            color: btn.danger ? Appearance.m3colors.m3onError : btn.primary ? root.cOnAccent : root.cText
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    // ---------- layout ----------
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 14

        // Header with live preview
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Rectangle {
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                radius: 16
                color: root.cCard
                Image {
                    id: previewImg
                    anchors.centerIn: parent
                    width: 44; height: 44
                    visible: root.previewUrl !== "" && status !== Image.Error
                    source: root.previewUrl
                    sourceSize: Qt.size(88, 88)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: !previewImg.visible
                    text: DesktopShortcuts.iconSymbol(root.iconSpec, root.kind)
                    iconSize: 40
                    color: root.cAccent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: root.title
                    color: root.cText
                    font.family: root.fontFamily
                    font.pixelSize: 20
                    font.weight: Font.Bold
                }
                Text {
                    Layout.fillWidth: true
                    text: root.target !== "" ? root.target : "Выберите, на что будет указывать ярлык"
                    color: root.cSub
                    font.family: root.fontFamily
                    font.pixelSize: 12
                    elide: Text.ElideMiddle
                }
            }
        }

        // Kind selector
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: root.editing ? root.kindDefs.filter(d => d.kind !== "template") : root.kindDefs
                delegate: Rectangle {
                    id: kindChip
                    required property var modelData
                    readonly property bool current: root.kind === modelData.kind
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: 12
                    color: current ? root.cAccent : (chipArea.containsMouse ? Appearance.colors.colLayer1Hover : root.cCard)
                    Behavior on color { ColorAnimation { duration: 120 } }
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2
                        MaterialSymbol {
                            Layout.alignment: Qt.AlignHCenter
                            text: kindChip.modelData.icon
                            iconSize: 20
                            color: kindChip.current ? root.cOnAccent : root.cText
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: kindChip.modelData.label
                            font.family: root.fontFamily
                            font.pixelSize: 11
                            color: kindChip.current ? root.cOnAccent : root.cText
                        }
                    }
                    MouseArea {
                        id: chipArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.kind === kindChip.modelData.kind) return;
                            root.kind = kindChip.modelData.kind;
                            root.target = "";
                            if (!root.editing) { root.nameTouched = false; nameInput.text = ""; }
                        }
                    }
                }
            }
        }

        // ---- target: application picker ----
        ColumnLayout {
            visible: root.kind === "app"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            Label_ { text: "Приложение" }
            Field {
                id: appSearch
                placeholderText: "Поиск приложения…"
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: root.cCard
                clip: true

                ListView {
                    id: appList
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}
                    model: {
                        const q = appSearch.text.trim().toLowerCase();
                        return DesktopEntries.applications.values
                            .filter(e => !e.noDisplay && (q === "" || e.name.toLowerCase().includes(q)
                                || (e.genericName ?? "").toLowerCase().includes(q) || e.id.toLowerCase().includes(q)))
                            .sort((a, b) => a.name.localeCompare(b.name));
                    }
                    delegate: Rectangle {
                        id: appRow
                        required property var modelData
                        readonly property bool current: root.target === modelData.id
                        width: ListView.view.width - 8
                        height: 44
                        radius: 8
                        color: current ? Qt.alpha(root.cAccent, 0.25) : (rowArea.containsMouse ? Appearance.colors.colLayer1Hover : "transparent")
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10
                            Image {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                source: Quickshell.iconPath(appRow.modelData.icon, "application-x-executable")
                                sourceSize: Qt.size(56, 56)
                                asynchronous: true
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    Layout.fillWidth: true
                                    text: appRow.modelData.name
                                    color: root.cText
                                    font.family: root.fontFamily
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    text: appRow.modelData.genericName ?? ""
                                    color: root.cSub
                                    font.family: root.fontFamily
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        MouseArea {
                            id: rowArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.target = appRow.modelData.id;
                                root.autoName();
                            }
                            onDoubleClicked: {
                                root.target = appRow.modelData.id;
                                root.autoName();
                                root.save();
                            }
                        }
                    }
                }
            }
        }

        // ---- templates: one click puts them on the desktop ----
        ColumnLayout {
            visible: root.isTemplate
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8
            Label_ { text: "Нажмите на шаблон, чтобы добавить его на рабочий стол" }
            Repeater {
                model: DesktopShortcuts.templates
                delegate: Rectangle {
                    id: tpl
                    required property var modelData
                    readonly property bool active: modelData.kind === "trash" && DesktopShortcuts.showTrash && DesktopShortcuts.trashStyle === modelData.style
                    Layout.fillWidth: true
                    Layout.preferredHeight: 84
                    radius: 14
                    color: tplArea.containsMouse ? Appearance.colors.colLayer1Hover : root.cCard
                    border.width: tpl.active ? 2 : 0
                    border.color: root.cAccent
                    Behavior on color { ColorAnimation { duration: 120 } }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 14
                        Item {
                            Layout.preferredWidth: 56
                            Layout.preferredHeight: 56
                            // hover shows the "file over the bin" look
                            Image {
                                anchors.fill: parent
                                visible: tpl.modelData.icon !== ""
                                source: tpl.modelData.icon === "" ? "" : "file://" + (tplArea.containsMouse && tpl.modelData.iconHover ? tpl.modelData.iconHover : tpl.modelData.icon)
                                fillMode: Image.PreserveAspectFit
                                sourceSize: Qt.size(112, 112)
                                smooth: true
                                mipmap: true
                            }
                            Image {
                                anchors.fill: parent
                                visible: tpl.modelData.icon === ""
                                source: tpl.modelData.icon === "" ? (Quickshell.iconPath("folder-trash", true) || Quickshell.iconPath("user-trash", true)) : ""
                                fillMode: Image.PreserveAspectFit
                                sourceSize: Qt.size(112, 112)
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: tpl.modelData.title
                                color: root.cText
                                font.family: root.fontFamily
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                            Text {
                                Layout.fillWidth: true
                                text: tpl.modelData.subtitle
                                color: root.cSub
                                font.family: root.fontFamily
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                        }
                        Text {
                            text: tpl.active ? "На столе" : "Добавить"
                            color: tpl.active ? root.cSub : root.cAccent
                            font.family: root.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                    MouseArea {
                        id: tplArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!DesktopShortcuts.loaded) return;
                            DesktopShortcuts.addTemplate(tpl.modelData);
                            DesktopShortcuts.flush();
                            root.close();
                        }
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Корзина на рабочем столе может быть только одна: выбор шаблона меняет её вид."
                color: root.cSub
                font.family: root.fontFamily
                font.pixelSize: 11
            }
            Item { Layout.fillHeight: true }
        }

        // ---- target: command / folder / file / url ----
        ColumnLayout {
            visible: root.kind !== "app" && !root.isTemplate
            Layout.fillWidth: true
            spacing: 6

            Label_ {
                text: ({ command: "Команда", folder: "Путь к папке", file: "Путь к файлу", url: "Адрес" })[root.kind] ?? ""
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Field {
                    id: targetInput
                    text: root.target
                    onTextEdited: { root.target = text; root.autoName(); }
                    placeholderText: ({
                        command: "firefox --private-window, kitty -e btop…",
                        folder: "~/Документы",
                        file: "~/Документы/отчёт.pdf",
                        url: "https://…"
                    })[root.kind] ?? ""
                }
                Btn {
                    visible: root.kind !== "url"
                    text: "Обзор…"
                    onClicked: root.kind === "folder" ? folderDialog.open() : fileDialog.open()
                }
            }
        }

        Item { visible: root.kind !== "app" && !root.isTemplate; Layout.fillHeight: true }

        // Name
        ColumnLayout {
            visible: !root.isTemplate
            Layout.fillWidth: true
            spacing: 6
            Label_ { text: "Название" }
            Field {
                id: nameInput
                placeholderText: "Как подписать ярлык на рабочем столе"
                onTextEdited: root.nameTouched = text !== ""
                onAccepted: root.save()
            }
        }

        // Icon
        ColumnLayout {
            visible: !root.isTemplate
            Layout.fillWidth: true
            spacing: 6
            Label_ { text: "Иконка (необязательно)" }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Field {
                    text: root.iconSpec
                    onTextEdited: root.iconSpec = text
                    placeholderText: root.kind === "app" ? "Как у приложения" : "Имя иконки темы, путь или symbol:имя"
                }
                Btn { text: "Выбрать…"; primary: true; onClicked: iconPicker.open() }
                Btn { text: "Файл…"; onClicked: iconDialog.open() }
                Btn { text: "Сброс"; enabled: root.iconSpec !== ""; onClicked: root.iconSpec = "" }
            }
        }

        // Actions
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Btn {
                visible: root.editing
                danger: true
                text: "Удалить"
                onClicked: root.remove()
            }
            Item { Layout.fillWidth: true }
            Btn { text: "Отмена"; onClicked: root.close() }
            Btn {
                visible: !root.isTemplate
                primary: true
                text: root.editing ? "Сохранить" : "Создать"
                enabled: root.canSave && DesktopShortcuts.loaded
                onClicked: root.save()
            }
        }
    }

    Shortcut { sequence: "Escape"; onActivated: iconPicker.opened ? iconPicker.close() : root.close() }

    // ================= Icon browser =================
    // Lists every installed icon theme (and /usr/share/pixmaps) via scripts/icons/list-icons.py.
    // Picking from the current theme stores the icon *name* (follows future theme changes);
    // picking from another theme stores the file path (keeps exactly that look).
    Popup {
        id: iconPicker
        parent: Overlay.overlay
        x: 0; y: 0
        width: root.width
        height: root.height
        modal: true
        focus: true
        padding: 16
        closePolicy: Popup.CloseOnEscape

        property var themes: []
        property int themeIndex: 0
        property var icons: []           // [[name, context, path], ...]
        property string category: "apps"
        property string selectedName: ""
        property string selectedPath: ""
        property string selectedTheme: ""   // theme id the selected icon comes from
        readonly property bool allThemes: theme?.id === "__all__"
        readonly property string currentThemeId: themes.find(t => t.current)?.id ?? ""
        function select(e) {
            selectedName = e[0];
            selectedPath = e[2];
            selectedTheme = e[3] ?? theme?.id ?? "";
        }
        readonly property var theme: themes[themeIndex] ?? null
        readonly property var categories: [
            { id: "all", label: "Все" },
            { id: "apps", label: "Приложения" },
            { id: "places", label: "Папки" },
            { id: "devices", label: "Устройства" },
            { id: "mimetypes", label: "Файлы" },
            { id: "actions", label: "Действия" },
            { id: "status", label: "Статусы" },
            { id: "other", label: "Другое" }
        ]
        readonly property var filtered: {
            const q = iconSearch.text.trim().toLowerCase();
            const cat = category;
            const out = [];
            for (const e of icons) {
                if (cat !== "all" && e[1] !== cat && !(cat === "other" && ["categories", "emblems", "emotes", "other"].includes(e[1]))) continue;
                if (q !== "" && !e[0].toLowerCase().includes(q)) continue;
                out.push(e);
            }
            return out;
        }

        function pick() {
            if (selectedName === "") return;
            // Icon from the current theme: store its name (follows theme changes); otherwise the file.
            root.iconSpec = (selectedTheme !== "" && selectedTheme === currentThemeId) ? selectedName : selectedPath;
            close();
        }
        function loadTheme() {
            if (!theme) return;
            icons = [];
            selectedName = "";
            iconListProc.running = false;
            iconListProc.command = ["python3", Quickshell.shellPath("scripts/icons/list-icons.py"),
                theme.id === "__all__" ? "--all" : theme.id];
            iconListProc.running = true;
        }
        function setTheme(index) {
            if (index === themeIndex && icons.length > 0) return;
            themeIndex = index;
            loadTheme();
        }
        onOpened: {
            iconSearch.forceActiveFocus();
            if (themes.length === 0) themeListProc.running = true;
        }

        Process {
            id: themeListProc
            command: ["python3", Quickshell.shellPath("scripts/icons/list-icons.py"), "--themes"]
            stdout: StdioCollector {
                onStreamFinished: {
                    let list = [];
                    try { list = JSON.parse(text); } catch (e) { list = []; }
                    // "All themes" first; the current theme stays the default selection.
                    iconPicker.themes = [{ id: "__all__", name: "Все темы", current: false }].concat(list);
                    iconPicker.setTheme(list.length > 0 ? 1 : 0);
                }
            }
        }
        Process {
            id: iconListProc
            stdout: StdioCollector {
                onStreamFinished: {
                    try { iconPicker.icons = JSON.parse(text); } catch (e) { iconPicker.icons = []; }
                }
            }
        }

        background: Rectangle { color: Qt.alpha(root.cBg, 1) }

        contentItem: ColumnLayout {
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                MaterialSymbol { text: "imagesmode"; iconSize: 24; color: root.cAccent }
                Text {
                    Layout.fillWidth: true
                    text: "Выбор иконки"
                    color: root.cText
                    font.family: root.fontFamily
                    font.pixelSize: 18
                    font.weight: Font.Bold
                }
                Btn { text: "Закрыть"; onClicked: iconPicker.close() }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ComboBox {
                    id: themeCombo
                    Layout.preferredWidth: 220
                    model: iconPicker.themes.map(t => t.current ? t.name + "  (текущая)" : t.name)
                    currentIndex: iconPicker.themeIndex
                    onActivated: index => iconPicker.setTheme(index)
                    font.family: root.fontFamily
                    font.pixelSize: 13
                    background: Rectangle {
                        radius: 10
                        color: root.cField
                        border.width: 1
                        border.color: root.cOutline
                    }
                    contentItem: Text {
                        leftPadding: 10
                        text: themeCombo.displayText
                        font: themeCombo.font
                        color: root.cText
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                    }
                    popup.background: Rectangle { color: root.cCard; radius: 10; border.color: root.cOutline }
                    delegate: ItemDelegate {
                        id: themeItem
                        required property var modelData
                        required property int index
                        width: themeCombo.width
                        highlighted: themeCombo.highlightedIndex === index
                        contentItem: Text {
                            text: themeItem.modelData
                            color: root.cText
                            font.family: root.fontFamily
                            font.pixelSize: 13
                            elide: Text.ElideRight
                        }
                        background: Rectangle { color: themeItem.highlighted ? Appearance.colors.colLayer1Hover : "transparent" }
                    }
                }
                Field {
                    id: iconSearch
                    placeholderText: "Поиск по имени: firefox, folder, music…"
                    onAccepted: if (iconPicker.filtered.length > 0) {
                        iconPicker.select(iconPicker.filtered[0]);
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: iconPicker.categories
                    delegate: Rectangle {
                        id: catChip
                        required property var modelData
                        readonly property bool current: iconPicker.category === modelData.id
                        width: catText.implicitWidth + 24
                        height: 30
                        radius: 15
                        color: current ? root.cAccent : (catArea.containsMouse ? Appearance.colors.colLayer1Hover : root.cCard)
                        Text {
                            id: catText
                            anchors.centerIn: parent
                            text: catChip.modelData.label
                            color: catChip.current ? root.cOnAccent : root.cText
                            font.family: root.fontFamily
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: catArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: iconPicker.category = catChip.modelData.id
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: root.cCard
                clip: true

                GridView {
                    id: iconGrid
                    anchors.fill: parent
                    anchors.margins: 6
                    cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 92)))
                    cellHeight: iconPicker.allThemes ? 104 : 92
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}
                    model: iconPicker.filtered
                    cacheBuffer: 400
                    delegate: Item {
                        id: cell
                        required property var modelData
                        readonly property bool current: iconPicker.selectedPath === modelData[2]
                        width: iconGrid.cellWidth
                        height: iconGrid.cellHeight
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 3
                            radius: 10
                            color: cell.current ? Qt.alpha(root.cAccent, 0.3) : (cellArea.containsMouse ? Appearance.colors.colLayer1Hover : "transparent")
                            border.width: cell.current ? 2 : 0
                            border.color: root.cAccent
                        }
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 10
                            width: 44
                            height: 44
                            source: "file://" + cell.modelData[2]
                            sourceSize: Qt.size(88, 88)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            cache: false
                        }
                        Column {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 6
                            Text {
                                width: parent.width
                                text: cell.modelData[0]
                                color: root.cSub
                                font.family: root.fontFamily
                                font.pixelSize: 10
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideMiddle
                            }
                            // In "All themes" mode also show which theme the icon is from
                            Text {
                                width: parent.width
                                visible: iconPicker.allThemes
                                text: cell.modelData[3] ?? ""
                                color: root.cAccent
                                opacity: 0.8
                                font.family: root.fontFamily
                                font.pixelSize: 9
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                        }
                        MouseArea {
                            id: cellArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                iconPicker.select(cell.modelData);
                            }
                            onDoubleClicked: {
                                iconPicker.select(cell.modelData);
                                iconPicker.pick();
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: iconListProc.running || themeListProc.running || iconPicker.filtered.length === 0
                    text: (iconListProc.running || themeListProc.running) ? "Загрузка иконок…" : "Ничего не найдено"
                    color: root.cSub
                    font.family: root.fontFamily
                    font.pixelSize: 14
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    Layout.fillWidth: true
                    text: iconPicker.selectedName !== ""
                        ? iconPicker.selectedName + (iconPicker.selectedTheme ? "  (" + iconPicker.selectedTheme + ")" : "") + "   ·   " + iconPicker.filtered.length + " иконок"
                        : iconPicker.filtered.length + " иконок · клик — выбрать, двойной клик — применить"
                    color: root.cSub
                    font.family: root.fontFamily
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
                Btn { text: "Отмена"; onClicked: iconPicker.close() }
                Btn {
                    primary: true
                    text: "Выбрать"
                    enabled: iconPicker.selectedName !== ""
                    onClicked: iconPicker.pick()
                }
            }
        }
    }
}
