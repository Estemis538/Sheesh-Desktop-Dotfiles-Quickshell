//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// «Параметры» — Windows-like system settings for this Hyprland + Quickshell desktop.
// Launch: ~/.config/quickshell/open-system-settings.sh [page]   (page ids: see SysApp.pages)

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings
import qs.modules.systemSettings.pages
import qs.modules.ii.background.widgets.mac

ApplicationWindow {
    id: win
    visible: true
    title: "Параметры"
    width: 1120
    height: 760
    minimumWidth: 900
    minimumHeight: 560
    color: SysTheme.bg
    onClosing: Qt.quit()

    Component.onCompleted: {
        const p = Quickshell.env("SETTINGS_PAGE") || "";
        if (SysApp.pages[p]) SysApp.page = p;
    }

    readonly property string userName: SystemInfo.username
    readonly property string fullName: userInfo.name
    readonly property string hostName: userInfo.host
    QtObject {
        id: userInfo
        property string name: ""
        property string host: ""
        Component.onCompleted: {
            Sh.run("getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1", out => userInfo.name = out.trim());
            Sh.run("cat /proc/sys/kernel/hostname", out => userInfo.host = out.trim());
        }
    }

    // Keyboard: Alt+Left / Backspace (outside text fields) = back, Ctrl+F = search
    Shortcut { sequences: ["Alt+Left", "Back"]; onActivated: SysApp.back() }
    Shortcut { sequence: "Ctrl+F"; onActivated: searchField.forceActiveFocus() }
    Shortcut { sequence: "Ctrl+W"; onActivated: win.close() }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ───────── Sidebar ─────────
        ColumnLayout {
            Layout.preferredWidth: 272
            Layout.fillHeight: true
            Layout.leftMargin: 12
            Layout.topMargin: 14
            Layout.bottomMargin: 12
            spacing: 2

            // account
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 60
                radius: 10
                color: accMa.containsMouse || SysApp.page === "accounts" ? SysTheme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 12
                    Rectangle {
                        implicitWidth: 42; implicitHeight: 42; radius: 21
                        color: "#34343a"
                        Text {
                            anchors.centerIn: parent
                            visible: avatarImg.status !== Image.Ready
                            text: (win.fullName || win.userName).charAt(0).toUpperCase()
                            color: SysTheme.fg
                            font.family: SysTheme.font
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                        }
                        RoundImage {
                            id: avatarImg
                            anchors.fill: parent
                            radius: 21
                            source: SysApp.avatarPath
                            readonly property int status: ready ? Image.Ready : Image.Null
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text { Layout.fillWidth: true; text: win.fullName || win.userName; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; text: win.hostName ? win.userName + "@" + win.hostName : "Учётная запись"; color: SysTheme.fgDim; font.family: SysTheme.font; font.pixelSize: 12; elide: Text.ElideRight }
                    }
                }
                MouseArea { id: accMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: SysApp.open("accounts") }
            }

            // search
            SField {
                id: searchField
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.bottomMargin: 8
                placeholderText: "Поиск"
                leftPadding: 34
                MaterialSymbol { anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: "search"; iconSize: 17; color: SysTheme.fgFaint }
                Keys.onEscapePressed: text = ""
                Keys.onDownPressed: searchList.forceActiveFocus()
                onAccepted: if (searchList.count > 0) { SysApp.open(searchList.model[0].id); text = ""; }
            }

            // search results
            ListView {
                id: searchList
                visible: searchField.text.trim() !== ""
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 1
                model: {
                    const q = searchField.text.trim().toLowerCase();
                    if (q === "") return [];
                    const out = [];
                    for (const id of Object.keys(SysApp.pages)) {
                        const p = SysApp.pages[id];
                        const hay = (p.title + " " + (p.keywords ?? "")).toLowerCase();
                        if (q.split(/\s+/).every(w => hay.includes(w))) {
                            const cat = SysApp.categories.find(c => c.id === SysApp.categoryOf(id));
                            out.push({ id: id, title: p.title, where: cat && cat.id !== id ? cat.title : "", icon: p.icon ?? cat?.icon ?? "settings", rank: p.title.toLowerCase().startsWith(q) ? 0 : p.title.toLowerCase().includes(q) ? 1 : 2 });
                        }
                    }
                    return out.sort((a, b) => a.rank - b.rank);
                }
                delegate: Rectangle {
                    id: sr
                    required property var modelData
                    width: ListView.view.width
                    height: 44
                    radius: 8
                    color: srMa.containsMouse ? SysTheme.hover : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        spacing: 12
                        MaterialSymbol { text: sr.modelData.icon; iconSize: 19; color: SysTheme.fgDim }
                        ColumnLayout {
                            spacing: 0
                            Text { text: sr.modelData.title; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 13 }
                            Text { visible: sr.modelData.where !== ""; text: sr.modelData.where; color: SysTheme.fgFaint; font.family: SysTheme.font; font.pixelSize: 11 }
                        }
                    }
                    MouseArea { id: srMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { SysApp.open(sr.modelData.id); searchField.text = ""; } }
                }
                Text {
                    visible: searchList.count === 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 20
                    text: "Ничего не найдено"
                    color: SysTheme.fgFaint
                    font.family: SysTheme.font
                    font.pixelSize: 13
                }
            }

            // categories
            ListView {
                id: nav
                visible: !searchList.visible
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 1
                boundsBehavior: Flickable.StopAtBounds
                model: SysApp.categories
                delegate: Item {
                    id: navItem
                    required property var modelData
                    readonly property bool current: SysApp.categoryOf(SysApp.page) === navItem.modelData.id
                    readonly property bool gap: navItem.modelData.gap === true
                    width: ListView.view.width
                    height: 38 + (gap ? 12 : 0)
                    Rectangle {
                        visible: navItem.gap
                        anchors.top: parent.top
                        anchors.topMargin: 6
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        height: 1
                        color: SysTheme.divider
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 38
                        radius: 9
                        color: navItem.current ? SysTheme.selected : navMa.containsMouse ? SysTheme.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            spacing: 12
                            MaterialSymbol { text: navItem.modelData.icon; iconSize: 19; fill: navItem.current ? 1 : 0; color: navItem.current ? navItem.modelData.tint : SysTheme.fgDim }
                            Text { Layout.fillWidth: true; text: navItem.modelData.title; color: navItem.current ? SysTheme.fg : Qt.rgba(0.93, 0.93, 0.95, 0.82); font.family: SysTheme.font; font.pixelSize: 13; font.weight: navItem.current ? Font.Medium : Font.Normal; elide: Text.ElideRight }
                        }
                        MouseArea { id: navMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { SysApp.history = []; SysApp.open(navItem.modelData.id); } }
                    }
                }
            }
        }
        Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: SysTheme.divider }

        // ───────── Page ─────────
        Loader {
            id: pageLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            source: {
                const id = SysApp.page;
                const name = id.split("/").map(s => s.charAt(0).toUpperCase() + s.slice(1)).join("") + "Page.qml";
                return Quickshell.shellPath("modules/systemSettings/pages/" + name);
            }
            onStatusChanged: if (status === Loader.Error) source = Quickshell.shellPath("modules/systemSettings/pages/PlaceholderPage.qml")
            opacity: 0
            onLoaded: { opacity = 0; y = 12; enterAnim.restart(); }
            ParallelAnimation {
                id: enterAnim
                NumberAnimation { target: pageLoader; property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                NumberAnimation { target: pageLoader; property: "y"; from: 12; to: 0; duration: 260; easing.type: Easing.OutCubic }
            }
        }
    }

    // ───────── Dialogs ─────────
    Rectangle {
        id: scrim
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)
        visible: dialog.visible
        MouseArea { anchors.fill: parent }
    }
    Rectangle {
        id: dialog
        visible: false
        property var spec: ({})
        property var cb: null
        property bool isPrompt: false
        anchors.centerIn: parent
        width: 460
        height: dlgCol.implicitHeight + 40
        radius: 14
        color: "#26262a"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)
        function show(spec, cb, prompt) {
            dialog.spec = spec; dialog.cb = cb; dialog.isPrompt = prompt;
            dlgField.text = spec.value ?? "";
            dlgField.echoMode = spec.password ? TextInput.Password : TextInput.Normal;
            dialog.visible = true;
            if (prompt) dlgField.forceActiveFocus();
        }
        function accept() {
            const cb = dialog.cb, val = dlgField.text;
            dialog.visible = false;
            if (cb) cb(dialog.isPrompt ? val : true);
        }
        ColumnLayout {
            id: dlgCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 22
            spacing: 12
            Text { Layout.fillWidth: true; text: dialog.spec.title ?? ""; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 17; font.weight: Font.DemiBold; wrapMode: Text.Wrap }
            Text { Layout.fillWidth: true; visible: (dialog.spec.text ?? "") !== ""; text: dialog.spec.text ?? ""; color: SysTheme.fgDim; font.family: SysTheme.font; font.pixelSize: 13; wrapMode: Text.Wrap }
            SField {
                id: dlgField
                visible: dialog.isPrompt
                Layout.fillWidth: true
                placeholderText: dialog.spec.placeholder ?? ""
                onAccepted: dialog.accept()
                Keys.onEscapePressed: dialog.visible = false
            }
            RowLayout {
                Layout.topMargin: 8
                Layout.fillWidth: true
                spacing: 8
                Item { Layout.fillWidth: true }
                SButton { text: "Отмена"; Layout.preferredWidth: 120; onClicked: dialog.visible = false }
                SButton {
                    text: dialog.spec.okText ?? "ОК"
                    accent: !dialog.spec.danger
                    danger: !!dialog.spec.danger
                    Layout.preferredWidth: 120
                    onClicked: dialog.accept()
                }
            }
        }
    }
    Connections {
        target: SysApp
        function onPromptRequested(spec, cb) { dialog.show(spec, cb, true); }
        function onConfirmRequested(spec, cb) { dialog.show(spec, cb, false); }
        function onToastRequested(text) { toast.text = text; toast.opacity = 1; toastTimer.restart(); }
    }

    // toast
    Rectangle {
        id: toastBox
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        width: toast.implicitWidth + 36
        height: 40
        radius: 20
        color: "#2e2e33"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.1)
        opacity: toast.opacity
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Text {
            id: toast
            anchors.centerIn: parent
            opacity: 0
            color: SysTheme.fg
            font.family: SysTheme.font
            font.pixelSize: 13
        }
        Timer { id: toastTimer; interval: 2600; onTriggered: toast.opacity = 0 }
    }
}
