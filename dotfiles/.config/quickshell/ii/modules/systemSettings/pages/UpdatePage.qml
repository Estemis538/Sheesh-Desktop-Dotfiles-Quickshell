import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    property var repo: []
    property var aur: []
    property var flat: []
    property bool checking: false
    property string last: ""
    property string helper: ""
    function check() {
        page.checking = true;
        let done = 0;
        const fin = () => { if (++done === 3) page.checking = false; };
        Sh.run("checkupdates 2>/dev/null", o => { page.repo = o.trim().split("\n").filter(l => l); fin(); });
        Sh.run("command -v yay >/dev/null && yay -Qua 2>/dev/null || (command -v paru >/dev/null && paru -Qua 2>/dev/null)", o => { page.aur = o.trim().split("\n").filter(l => l && !l.includes("[ignored]")); fin(); });
        Sh.run("flatpak remote-ls --updates --app --columns=application,version 2>/dev/null", o => { page.flat = o.trim().split("\n").filter(l => l); fin(); });
    }
    Component.onCompleted: {
        check();
        Sh.run("grep -a 'starting full system upgrade' /var/log/pacman.log | tail -1 | cut -c2-17", o => page.last = o.trim().replace("T", " "));
        Sh.run("command -v yay || command -v paru", o => page.helper = o.trim().split("/").pop());
    }
    readonly property int total: repo.length + aur.length + flat.length

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 96
        radius: SysTheme.radius
        color: SysTheme.card
        border.width: 1
        border.color: SysTheme.border
        RowLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 18
            MaterialSymbol {
                text: page.checking ? "sync" : page.total > 0 ? "update" : "check_circle"
                iconSize: 38
                color: page.total > 0 ? SysTheme.accent : SysTheme.ok
                RotationAnimation on rotation { running: page.checking; from: 0; to: 360; duration: 1200; loops: Animation.Infinite }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Text {
                    text: page.checking ? "Проверка обновлений…" : page.total > 0 ? "Доступно обновлений: " + page.total : "Система обновлена"
                    color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 18; font.weight: Font.DemiBold
                }
                Text { text: "Последнее полное обновление: " + (page.last || "неизвестно"); color: SysTheme.fgDim; font.family: SysTheme.font; font.pixelSize: 12 }
            }
            SButton { text: "Проверить"; icon: "refresh"; busy: page.checking; onClicked: page.check() }
            SButton {
                text: "Обновить всё"
                accent: true
                enabled: page.total > 0
                onClicked: Sh.terminal((page.helper ? page.helper + " -Syu" : "sudo pacman -Syu") + "; flatpak update -y", "Обновление системы")
            }
        }
    }

    SHeader { text: "Пакеты (" + page.repo.length + ")"; visible: page.repo.length > 0 }
    SGroup {
        visible: page.repo.length > 0
        Repeater {
            model: page.repo.slice(0, 40)
            SRow {
                required property string modelData
                readonly property var p: modelData.split(" ")
                title: p[0]
                subtitle: (p[1] ?? "") + "  →  " + (p[3] ?? "")
                minHeight: 46
            }
        }
        SRow { visible: page.repo.length > 40; title: "…и ещё " + (page.repo.length - 40) }
    }
    SHeader { text: "AUR (" + page.aur.length + ")"; visible: page.aur.length > 0 }
    SGroup {
        visible: page.aur.length > 0
        Repeater {
            model: page.aur
            SRow { required property string modelData; readonly property var p: modelData.split(" "); title: p[0]; subtitle: (p[1] ?? "") + "  →  " + (p[3] ?? ""); minHeight: 46 }
        }
    }
    SHeader { text: "Flatpak (" + page.flat.length + ")"; visible: page.flat.length > 0 }
    SGroup {
        visible: page.flat.length > 0
        Repeater {
            model: page.flat
            SRow { required property string modelData; title: modelData.split("\t")[0]; subtitle: modelData.split("\t")[1] ?? ""; minHeight: 46 }
        }
    }

    SHeader { text: "Дополнительно" }
    SGroup {
        SRow {
            icon: "developer_board"
            title: "Обновления прошивок"
            subtitle: "BIOS, SSD, тачпад и другие устройства (fwupd)"
            SButton { text: "Проверить"; onClicked: Sh.terminal("fwupdmgr refresh; fwupdmgr get-updates && fwupdmgr update", "Прошивки") }
        }
        SRow {
            icon: "newspaper"
            title: "Новости Arch Linux"
            subtitle: "Прочитайте перед крупным обновлением"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached(["xdg-open", "https://archlinux.org/news/"])
        }
        SRow {
            icon: "inventory_2"
            title: "Пакеты и очистка"
            clickable: true
            onClicked: SysApp.open("linux/packages")
        }
    }
}
