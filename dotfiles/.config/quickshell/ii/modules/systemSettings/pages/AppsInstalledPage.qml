import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    property var apps: []
    property bool loading: true
    property string sort: "name"
    readonly property var shown: {
        const q = filter.text.trim().toLowerCase();
        const l = apps.filter(a => q === "" || a.name.toLowerCase().includes(q) || (a.pkg ?? "").toLowerCase().includes(q));
        return sort === "size" ? l.slice().sort((a, b) => b.size - a.size) : l;
    }
    function fmt(b) { return b > 0 ? SystemStats.formatBytes(b) : ""; }
    function refresh() {
        page.loading = true;
        Sh.run(["python3", Quickshell.shellPath("scripts/systemSettings/apps.py")], o => { try { page.apps = JSON.parse(o); } catch (e) {} page.loading = false; });
    }
    Component.onCompleted: refresh()
    function uninstall(a) {
        if (a.source === "flatpak")
            Sh.terminal(`flatpak uninstall ${Sh.q(a.pkg)} && flatpak uninstall --unused -y`, "Удаление " + a.name);
        else if (a.source === "pacman")
            Sh.terminal(`sudo pacman -Rns ${Sh.q(a.pkg)}`, "Удаление " + a.name);
        else
            SysApp.confirm({ title: "Убрать «" + a.name + "» из меню?", text: "Это ярлык в ~/.local/share/applications. Файл ярлыка уйдёт в корзину, сама программа (если она есть) останется на диске.", okText: "Убрать", danger: true },
                () => Sh.run(["gio", "trash", a.path], () => page.refresh()));
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        SField {
            id: filter
            Layout.fillWidth: true
            placeholderText: "Найти приложение"
        }
        SSegment {
            model: [{ value: "name", label: "По имени" }, { value: "size", label: "По размеру" }]
            value: page.sort
            onActivated: v => page.sort = v
        }
    }
    Text {
        Layout.leftMargin: 4
        Layout.topMargin: 6
        text: page.loading ? "Загрузка…" : "Найдено: " + page.shown.length
        color: SysTheme.fgFaint
        font.family: SysTheme.font
        font.pixelSize: 12
    }
    SGroup {
        Layout.topMargin: 4
        visible: page.shown.length > 0
        Repeater {
            model: page.shown
            SRow {
                id: ar
                required property var modelData
                appIcon: modelData.icon || "application-x-executable"
                title: modelData.name
                subtitle: (modelData.source === "flatpak" ? "Flatpak" : modelData.source === "local" ? "Ярлык пользователя" : "Пакет " + modelData.pkg)
                    + (modelData.size > 0 ? " · " + page.fmt(modelData.size) : modelData.sizeText ? " · " + modelData.sizeText : "")
                minHeight: 56
                SButton { icon: "play_arrow"; implicitWidth: 34; onClicked: Sh.detached(["gtk-launch", ar.modelData.id]) }
                SButton {
                    text: ar.modelData.source === "local" ? "Убрать" : "Удалить"
                    onClicked: page.uninstall(ar.modelData)
                }
            }
        }
    }
    SNote { text: "Удаление пакетов открывается в терминале: там видно, что именно будет удалено, и нужен пароль." }
}
