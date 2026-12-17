import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.systemSettings

SPage {
    id: page
    property var s: ({})
    property var biggest: []
    function refresh() {
        Sh.run(`echo "total $(pacman -Qq | wc -l)"; echo "explicit $(pacman -Qeq | wc -l)"; echo "foreign $(pacman -Qmq | wc -l)"; echo "orphans $(pacman -Qdtq | wc -l)";
            echo "flatpak $(flatpak list --app 2>/dev/null | wc -l)"; echo "cache $(du -sb /var/cache/pacman/pkg 2>/dev/null | cut -f1)"; echo "mirror $(grep -m1 '^Server' /etc/pacman.d/mirrorlist | cut -d/ -f3)"`, o => {
            const r = {};
            o.trim().split("\n").forEach(l => { const i = l.indexOf(" "); r[l.slice(0, i)] = l.slice(i + 1); });
            page.s = r;
        });
        Sh.run("expac -H M '%m\\t%n' $(pacman -Qeq) | sort -h -r | head -15", o => page.biggest = o.trim().split("\n").filter(l => l).map(l => l.split("\t")));
    }
    Component.onCompleted: refresh()

    SGroup {
        SRow { icon: "inventory_2"; title: "Установлено пакетов"; subtitle: (page.s.explicit ?? "…") + " установлено вами, остальное — зависимости"; SValue { text: page.s.total ?? "" } }
        SRow { icon: "deployed_code"; title: "Из AUR и вручную"; SValue { text: page.s.foreign ?? "" } }
        SRow { icon: "apps"; title: "Flatpak-приложений"; SValue { text: page.s.flatpak ?? "" } }
        SRow { icon: "dns"; title: "Зеркало"; subtitle: page.s.mirror ?? ""; SButton { text: "Подобрать быстрые"; onClicked: Sh.terminal("command -v cachyos-rate-mirrors >/dev/null && sudo cachyos-rate-mirrors || (command -v reflector >/dev/null && sudo reflector --latest 20 --sort rate --save /etc/pacman.d/mirrorlist) || echo 'Нет reflector / cachyos-rate-mirrors'", "Зеркала") } }
    }

    SHeader { text: "Очистка" }
    SGroup {
        SRow {
            icon: "link_off"
            title: "Пакеты-сироты"
            subtitle: (page.s.orphans ?? "0") + " пакетов больше ничему не нужны"
            SButton { text: "Показать и удалить"; enabled: +(page.s.orphans ?? 0) > 0; onClicked: Sh.terminal("pacman -Qdt; echo; sudo pacman -Rns $(pacman -Qdtq)", "Сироты") }
        }
        SRow {
            icon: "cached"
            title: "Кэш пакетов"
            subtitle: SystemStats.formatBytes(+(page.s.cache ?? 0))
            SButton { text: "Очистить"; onClicked: Sh.terminal("sudo paccache -rk1 && sudo paccache -ruk0", "Кэш pacman") }
        }
        SRow {
            icon: "apps"
            title: "Неиспользуемые среды Flatpak"
            SButton { text: "Удалить"; onClicked: Sh.terminal("flatpak uninstall --unused", "Flatpak") }
        }
        SRow {
            icon: "build"
            title: "Проверить пакеты на повреждения"
            subtitle: "pacman -Qkk: изменённые и пропавшие файлы"
            SButton { text: "Проверить"; onClicked: Sh.terminal("sudo pacman -Qkk 2>&1 | grep -v ' 0 altered files' | grep -E 'warning|altered|missing' | head -100", "Проверка пакетов") }
        }
    }

    SHeader { text: "Самые большие из установленных вами" }
    SGroup {
        Repeater {
            model: page.biggest
            SRow {
                required property var modelData
                title: modelData[1]
                minHeight: 44
                SValue { text: modelData[0].replace("MiB", " МБ").replace("GiB", " ГБ").replace("KiB", " КБ") }
            }
        }
    }
}
