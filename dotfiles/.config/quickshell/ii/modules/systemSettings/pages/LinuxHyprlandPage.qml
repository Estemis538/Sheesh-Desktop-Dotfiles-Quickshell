import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.systemSettings

SPage {
    id: page
    property string version: ""
    property var errors: []
    property var plugins: []
    property int overrides: 0
    readonly property string hyprDir: Quickshell.env("HOME") + "/.config/hypr"
    function refresh() {
        Sh.run("hyprctl version -j", o => { try { const j = JSON.parse(o); page.version = j.tag + " (" + (j.commit ?? "").slice(0, 7) + ")"; } catch (e) {} });
        Sh.run("hyprctl configerrors", o => page.errors = o.trim().split("\n").filter(l => l.trim()));
        Sh.run("hyprctl plugin list 2>/dev/null | grep -E '^Plugin' | sed 's/Plugin //; s/ by .*//'", o => page.plugins = o.trim().split("\n").filter(l => l && !l.includes("no plugins")));
        Sh.run("grep -c '^hl.config' ~/.config/hypr/hyprland/shellOverrides/main.lua", o => page.overrides = parseInt(o) || 0);
    }
    Component.onCompleted: refresh()

    SGroup {
        SRow { icon: "water_drop"; title: "Hyprland"; subtitle: page.version; selectableText: true }
        SRow {
            icon: page.errors.length > 0 ? "error" : "check_circle"
            iconColor: page.errors.length > 0 ? SysTheme.danger : SysTheme.ok
            title: page.errors.length > 0 ? "Ошибки в конфиге: " + page.errors.length : "Ошибок в конфиге нет"
            subtitle: page.errors.slice(0, 5).join("\n")
            selectableText: true
        }
        SRow { icon: "extension"; title: "Плагины"; subtitle: page.plugins.length > 0 ? page.plugins.join(", ") : "Нет загруженных плагинов" }
        SRow {
            icon: "tune"
            title: "Изменения из «Параметров»"
            subtitle: page.overrides + " настроек хранятся в shellOverrides/main.lua"
            SButton {
                text: "Сбросить все"
                enabled: page.overrides > 0
                onClicked: SysApp.confirm({ title: "Сбросить все изменения Hyprland?", text: "Отступы, скругления, мышь, клавиатура и другие настройки из «Параметров» вернутся к значениям из ваших конфигов.", okText: "Сбросить", danger: true },
                    () => Sh.run("f=~/.config/hypr/hyprland/shellOverrides/main.lua; cp \"$f\" \"$f.bak-settings\"; sed -i '/^hl.config/d' \"$f\"", () => { SysApp.toast("Сброшено, копия: main.lua.bak-settings"); page.refresh(); }))
            }
        }
    }
    RowLayout {
        Layout.topMargin: 8
        spacing: 8
        SButton { text: "Перечитать конфиг"; icon: "refresh"; onClicked: Sh.run("hyprctl reload", () => { SysApp.toast("Конфиг перечитан"); page.refresh(); }) }
        SButton { text: "Перезапустить оболочку"; icon: "restart_alt"; onClicked: Sh.detached("qs kill -c ii; sleep 0.5; setsid -f qs -c ii >/dev/null 2>&1") }
    }

    SHeader { text: "Файлы конфигурации" }
    SGroup {
        Repeater {
            model: [
                ["custom/general.lua", "Свои общие настройки", "settings"],
                ["custom/keybinds.lua", "Свои сочетания клавиш", "keyboard"],
                ["custom/rules.lua", "Правила окон", "rule"],
                ["custom/execs.lua", "Автозапуск команд", "rocket_launch"],
                ["hyprland/general.lua", "Основные настройки (мониторы и др.)", "description"],
                ["hypridle.conf", "Сон и блокировка", "bedtime"],
            ]
            SRow {
                required property var modelData
                icon: modelData[2]
                title: modelData[1]
                subtitle: "~/.config/hypr/" + modelData[0]
                clickable: true
                chevronIcon: "open_in_new"
                onClicked: Sh.detached(["xdg-open", page.hyprDir + "/" + modelData[0]])
            }
        }
    }
    SNote { text: "Файлы в папке hyprland/ могут перезаписываться при обновлении dots — свои правки лучше держать в custom/." }
}
