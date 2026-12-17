import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.systemSettings

SPage {
    id: page
    property bool silent: false
    property int count: 0
    function refresh() {
        Sh.run("qs -c ii ipc call notifications isSilent; qs -c ii ipc call notifications count", o => {
            const l = o.trim().split("\n");
            page.silent = l[0] === "true";
            page.count = parseInt(l[1]) || 0;
        });
    }
    Component.onCompleted: refresh()

    SGroup {
        SRow {
            icon: "do_not_disturb_on"
            title: "Не беспокоить"
            subtitle: "Уведомления приходят без всплывающих окон и звука"
            SToggle {
                checked: page.silent
                onToggled: v => { page.silent = v; Sh.run(["qs", "-c", "ii", "ipc", "call", "notifications", "setSilent", String(v)], () => page.refresh()); }
            }
        }
        SRow {
            icon: "timer"
            title: "Сколько показывать уведомление"
            subtitle: "Время до автоматического скрытия"
            SSlider {
                from: 2; to: 20; stepSize: 1
                value: Config.options.notifications.timeout / 1000
                suffix: " с"
                onReleased: v => Config.options.notifications.timeout = Math.round(v) * 1000
            }
        }
        SRow {
            icon: "clear_all"
            title: "Уведомлений в центре: " + page.count
            subtitle: "Очистить список уведомлений"
            SButton { text: "Очистить"; enabled: page.count > 0; onClicked: Sh.run("qs -c ii ipc call notifications clearAll", () => page.refresh()) }
        }
    }
    SHeader { text: "Экраны" }
    SGroup {
        SRow {
            icon: "desktop_windows"
            title: "Показывать только на одном мониторе"
            subtitle: Config.options.notifications.monitor.enable ? "Монитор: " + (Config.options.notifications.monitor.name || "не выбран") : "На мониторе, где сейчас фокус"
            SToggle { checked: Config.options.notifications.monitor.enable; onToggled: v => Config.options.notifications.monitor.enable = v }
        }
        SRow {
            icon: "tv"
            visible: Config.options.notifications.monitor.enable
            title: "Монитор"
            SCombo {
                id: monCombo
                property var mons: []
                Component.onCompleted: Sh.run("hyprctl monitors -j", o => { try { monCombo.mons = JSON.parse(o).map(m => m.name); } catch (e) {} })
                model: mons
                value: Config.options.notifications.monitor.name
                onActivated: v => Config.options.notifications.monitor.name = v
            }
        }
    }
}
