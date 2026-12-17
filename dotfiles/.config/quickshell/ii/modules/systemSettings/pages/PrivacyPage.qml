import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.modules.common
import qs.modules.systemSettings

SPage {
    id: page
    property string firewall: ""   // ufw | firewalld | ""
    property bool fwActive: false
    property bool sshActive: false
    property int recentCount: 0
    function refresh() {
        Sh.run("command -v ufw >/dev/null && echo ufw || (command -v firewall-cmd >/dev/null && echo firewalld)", o => {
            page.firewall = o.trim();
            if (page.firewall) Sh.run(["systemctl", "is-active", page.firewall], o2 => page.fwActive = o2.trim() === "active");
        });
        Sh.run("systemctl is-active sshd", o => page.sshActive = o.trim() === "active");
        Sh.run("grep -c '<bookmark ' ~/.local/share/recently-used.xbel 2>/dev/null || echo 0", o => page.recentCount = parseInt(o) || 0);
    }
    Component.onCompleted: refresh()
    // apps currently using mic / camera / screen
    readonly property var micApps: Pipewire.linkGroups.values.filter(l => l.source?.type === PwNodeType.AudioSource && l.target?.type === PwNodeType.AudioInStream).map(l => l.target.properties["application.name"] ?? l.target.name)
    readonly property var screenApps: Pipewire.linkGroups.values.filter(l => l.source?.type === PwNodeType.VideoSource).map(l => l.target?.properties["application.name"] ?? l.target?.name ?? "")
    property var camApps: []
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: Sh.run("for d in /dev/video*; do fuser \"$d\" 2>/dev/null; done | tr ' ' '\\n' | grep -E '^[0-9]+' | sort -u | xargs -r -I{} cat /proc/{}/comm 2>/dev/null | sort -u", o => page.camApps = o.trim().split("\n").filter(x => x))
    }

    SHeader { text: "Сейчас используют"; Layout.topMargin: 0 }
    SGroup {
        SRow {
            icon: page.micApps.length > 0 ? "mic" : "mic_none"
            iconColor: page.micApps.length > 0 ? SysTheme.warn : SysTheme.fgDim
            title: "Микрофон"
            subtitle: page.micApps.length > 0 ? [...new Set(page.micApps)].join(", ") : "Никто"
        }
        SRow {
            icon: "videocam"
            iconColor: page.camApps.length > 0 ? SysTheme.warn : SysTheme.fgDim
            title: "Камера"
            subtitle: page.camApps.length > 0 ? page.camApps.join(", ") : "Никто"
        }
        SRow {
            icon: "screen_share"
            iconColor: page.screenApps.length > 0 ? SysTheme.warn : SysTheme.fgDim
            title: "Запись экрана"
            subtitle: page.screenApps.length > 0 ? [...new Set(page.screenApps)].join(", ") : "Никто"
        }
    }

    SHeader { text: "Защита" }
    SGroup {
        SRow {
            icon: "security"
            iconColor: page.fwActive ? SysTheme.ok : SysTheme.fgDim
            title: "Брандмауэр" + (page.firewall ? " (" + page.firewall + ")" : "")
            subtitle: !page.firewall ? "Не установлен" : page.fwActive ? "Включён — входящие подключения блокируются" : "Выключен"
            SButton { visible: !page.firewall; text: "Установить ufw"; onClicked: Sh.terminal("sudo pacman -S --needed ufw && sudo ufw default deny incoming && sudo ufw enable && sudo systemctl enable --now ufw", "Брандмауэр") }
            SToggle {
                visible: page.firewall !== ""
                checked: page.fwActive
                onToggled: v => Sh.terminal(page.firewall === "ufw"
                    ? (v ? "sudo systemctl enable --now ufw && sudo ufw enable && sudo ufw status" : "sudo ufw disable && sudo systemctl disable --now ufw")
                    : (v ? "sudo systemctl enable --now firewalld" : "sudo systemctl disable --now firewalld"), "Брандмауэр")
            }
        }
        SRow {
            icon: "terminal"
            title: "Удалённый вход по SSH"
            subtitle: page.sshActive ? "Включён — к компьютеру можно подключиться по сети" : "Выключен"
            SToggle { checked: page.sshActive; onToggled: v => Sh.run(["systemctl", v ? "enable" : "disable", "--now", "sshd"], () => page.refresh()) }
        }
        SRow {
            icon: "key"
            title: "Пароли и ключи"
            subtitle: "Связка ключей GNOME (Seahorse)"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached("seahorse || kwalletmanager5 || kwalletmanager")
        }
        SRow {
            icon: "apps"
            title: "Разрешения Flatpak-приложений"
            subtitle: "Доступ к файлам, сети, устройствам"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached("flatpak run com.github.tchx84.Flatseal")
        }
    }

    SHeader { text: "История" }
    SGroup {
        SRow {
            icon: "history"
            title: "Недавние файлы"
            subtitle: page.recentCount + " записей в списке недавних документов"
            SButton { text: "Очистить"; enabled: page.recentCount > 0; onClicked: Sh.run("printf '<?xml version=\"1.0\" encoding=\"UTF-8\"?>\\n<xbel version=\"1.0\"></xbel>\\n' > ~/.local/share/recently-used.xbel", () => { SysApp.toast("Очищено"); page.refresh(); }) }
        }
        SRow {
            icon: "content_paste"
            title: "Буфер обмена"
            clickable: true
            onClicked: SysApp.open("system/clipboard")
        }
        SRow {
            icon: "monitoring"
            title: "Учёт экранного времени"
            subtitle: "Обнулить статистику за сегодня"
            SButton { text: "Обнулить"; onClicked: Sh.run("qs -c ii ipc call screentime resetToday", () => SysApp.toast("Готово")) }
        }
    }
}
