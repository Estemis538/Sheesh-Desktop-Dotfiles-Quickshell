import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    description: "Что занимает место и что можно безопасно удалить"
    property var disks: []
    property var folders: []
    property var cleanups: ({})
    property bool scanning: false
    readonly property string home: Quickshell.env("HOME")

    function fmt(b) { return SystemStats.formatBytes ? SystemStats.formatBytes(b) : (b / 1073741824).toFixed(1) + " ГБ"; }
    function refresh() {
        Sh.run("df -B1 --output=target,used,size,fstype -x tmpfs -x devtmpfs -x efivarfs -x overlay | tail -n +2 | sort -u -k2,2", o => {
            const seen = {};
            page.disks = o.trim().split("\n").map(l => l.trim().split(/\s+/)).filter(p => p.length >= 4 && !p[0].startsWith("/boot") && !seen[p[1] + p[2]] && (seen[p[1] + p[2]] = true))
                .map(p => ({ mount: p[0], used: +p[1], size: +p[2], fs: p[3] }));
        });
        page.scanning = true;
        Sh.run(`cd ~ && du -xsb .local/share/Steam "VirtualBox VMs" Desktop Downloads Documents Pictures Videos Music .cache .config .var .local/share/PrismLauncher .lmstudio .arduino15 .platformio .npm .rustup .cargo .local/lib 2>/dev/null | sort -rn | head -12`, o => {
            page.folders = o.trim().split("\n").filter(l => l).map(l => { const i = l.indexOf("\t"); return { size: +l.slice(0, i), path: l.slice(i + 1) }; });
            page.scanning = false;
        });
        Sh.run(`s(){ du -sb "$@" 2>/dev/null | awk '{t+=$1} END{print t+0}'; }
            echo trash $(s ~/.local/share/Trash)
            echo cache $(s ~/.cache)
            echo pacman $(s /var/cache/pacman/pkg)
            echo shader $(s ~/.local/share/Steam/steamapps/shadercache)
            echo aur $(s ~/.cache/yay ~/.cache/paru)
            echo journal $(journalctl --disk-usage 2>/dev/null | grep -oE '[0-9.]+[KMGT]' | head -1)
            echo orphans $(pacman -Qdtq 2>/dev/null | wc -l)`, o => {
            const r = {};
            o.trim().split("\n").forEach(l => {
                const p = l.split(" ");
                const m = /^([\d.]+)([KMGT]?)$/.exec(p[1] ?? "");
                r[p[0]] = m ? +m[1] * Math.pow(1024, " KMGT".indexOf(m[2] || " ")) : 0;
            });
            page.cleanups = r;
        });
    }
    Component.onCompleted: refresh()
    function clean(cmd, msg, terminal) {
        if (terminal) { Sh.terminal(cmd, "Очистка"); return; }
        Sh.run(cmd, () => { SysApp.toast(msg); page.refresh(); });
    }

    SHeader { text: "Диски"; Layout.topMargin: 0 }
    SGroup {
        Repeater {
            model: page.disks
            SRow {
                required property var modelData
                icon: modelData.mount === "/" ? "hard_drive" : "storage"
                title: modelData.mount === "/" ? "Системный диск" : modelData.mount
                subtitle: page.fmt(modelData.used) + " занято из " + page.fmt(modelData.size) + " · свободно " + page.fmt(modelData.size - modelData.used)
                SBar { implicitWidth: 220; value: modelData.used / modelData.size }
            }
        }
    }

    SHeader { text: "Очистка" }
    SGroup {
        SRow {
            icon: "delete"
            title: "Корзина"
            subtitle: page.fmt(page.cleanups.trash ?? 0)
            SButton { text: "Очистить"; enabled: (page.cleanups.trash ?? 0) > 0; onClicked: SysApp.confirm({ title: "Очистить корзину?", text: "Файлы будут удалены навсегда.", okText: "Очистить", danger: true }, () => page.clean("gio trash --empty || rm -rf ~/.local/share/Trash/files/* ~/.local/share/Trash/info/*", "Корзина очищена")) }
        }
        SRow {
            icon: "inventory_2"
            title: "Кэш пакетов pacman"
            subtitle: page.fmt(page.cleanups.pacman ?? 0) + " — старые версии пакетов. Останется по одной последней"
            SButton { text: "Очистить"; enabled: (page.cleanups.pacman ?? 0) > 0; onClicked: page.clean("sudo paccache -rk1 && sudo paccache -ruk0", "", true) }
        }
        SRow {
            icon: "cached"
            title: "Кэш приложений"
            subtitle: page.fmt(page.cleanups.cache ?? 0) + " в ~/.cache. Программы создадут его заново при необходимости"
            SButton { text: "Очистить"; enabled: (page.cleanups.cache ?? 0) > 0; onClicked: SysApp.confirm({ title: "Очистить ~/.cache?", text: "Запущенные браузеры лучше закрыть. Скачанные модели huggingface не удаляются.", okText: "Очистить" }, () => page.clean("cd ~/.cache && find . -mindepth 1 -maxdepth 1 ! -name huggingface ! -name quickshell ! -name 'zen' ! -name 'mozilla' ! -name 'chromium' -exec rm -rf {} + ; command -v uv >/dev/null && uv cache clean --force >/dev/null 2>&1; true", "Кэш очищен")) }
        }
        SRow {
            icon: "build"
            visible: (page.cleanups.aur ?? 0) > 0
            title: "Сборочные файлы AUR"
            subtitle: page.fmt(page.cleanups.aur ?? 0) + " в кэше yay / paru"
            SButton { text: "Очистить"; onClicked: page.clean("rm -rf ~/.cache/yay ~/.cache/paru", "Готово") }
        }
        SRow {
            icon: "sports_esports"
            visible: (page.cleanups.shader ?? 0) > 0
            title: "Кэш шейдеров Steam"
            subtitle: page.fmt(page.cleanups.shader ?? 0) + ". Steam пересоберёт его при запуске игр"
            SButton { text: "Очистить"; onClicked: page.clean("pgrep -x steam >/dev/null && exit 1; rm -rf ~/.local/share/Steam/steamapps/shadercache/*", "Кэш шейдеров очищен") }
        }
        SRow {
            icon: "receipt_long"
            title: "Системные журналы"
            subtitle: page.fmt(page.cleanups.journal ?? 0) + ". Оставить только последние 2 недели"
            SButton { text: "Сжать"; onClicked: page.clean("sudo journalctl --vacuum-time=2weeks", "", true) }
        }
        SRow {
            icon: "link_off"
            title: "Ненужные пакеты"
            subtitle: (page.cleanups.orphans ?? 0) + " пакетов-сирот, которые больше ничему не нужны"
            SButton { text: "Удалить"; enabled: (page.cleanups.orphans ?? 0) > 0; onClicked: page.clean("pacman -Qdtq; echo; sudo pacman -Rns $(pacman -Qdtq)", "", true) }
        }
    }

    SHeader { text: page.scanning ? "Крупные папки — подсчёт…" : "Крупные папки в домашней папке" }
    SGroup {
        Repeater {
            model: page.folders
            SRow {
                required property var modelData
                icon: "folder"
                title: modelData.path
                clickable: true
                chevronIcon: "open_in_new"
                onClicked: Sh.detached(["xdg-open", page.home + "/" + modelData.path])
                SValue { text: page.fmt(modelData.size) }
                SBar { implicitWidth: 140; value: modelData.size / (page.folders[0]?.size || 1); fill: SysTheme.accent }
            }
        }
    }
    SButton { Layout.topMargin: 8; text: "Обновить"; icon: "refresh"; busy: page.scanning; onClicked: page.refresh() }
}
