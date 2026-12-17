import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.systemSettings

SPage {
    id: page
    description: "Программы, которые запускаются при входе в систему"
    property var items: []
    property var allApps: []
    readonly property string script: Quickshell.shellPath("scripts/systemSettings/autostart.py")
    function refresh() { Sh.run(["python3", script, "list"], o => { try { page.items = JSON.parse(o); } catch (e) {} }); }
    function act(cmd, id) { Sh.run(["python3", script, cmd, id], () => page.refresh()); }
    Component.onCompleted: {
        refresh();
        Sh.run(["python3", Quickshell.shellPath("scripts/systemSettings/apps.py")], o => { try { page.allApps = JSON.parse(o); } catch (e) {} });
    }

    SGroup {
        SRow {
            visible: page.items.length === 0
            icon: "rocket_launch"
            title: "Пока ничего не добавлено"
            subtitle: "Добавьте программу ниже — она будет открываться при каждом входе"
        }
        Repeater {
            model: page.items
            SRow {
                id: it
                required property var modelData
                appIcon: modelData.icon || "application-x-executable"
                title: modelData.name
                subtitle: modelData.cmd
                SToggle { checked: it.modelData.enabled; onToggled: v => page.act(v ? "enable" : "disable", it.modelData.id) }
                SButton { icon: "close"; implicitWidth: 34; onClicked: page.act("remove", it.modelData.id) }
            }
        }
        SRow {
            icon: "add"
            title: "Добавить программу"
            SCombo {
                implicitWidth: 280
                searchable: true
                popupWidth: 320
                placeholder: "Выберите…"
                model: page.allApps.filter(a => !page.items.some(i => i.id === a.id)).map(a => ({ value: a.id, label: a.name }))
                onActivated: v => page.act("add", v)
            }
        }
    }
    SNote { text: "Список хранится в ~/.config/hypr/custom/autostart.lua. Системные службы (панель, буфер обмена, hypridle) запускаются отдельно из ~/.config/hypr/hyprland/execs.lua." }
    RowLayout {
        Layout.topMargin: 8
        SButton { text: "Открыть execs.lua"; icon: "edit"; onClicked: Sh.detached(["xdg-open", Quickshell.env("HOME") + "/.config/hypr/hyprland/execs.lua"]) }
        SButton { text: "Службы пользователя"; icon: "settings_applications"; onClicked: SysApp.open("linux/services") }
    }
}
