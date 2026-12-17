import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.systemSettings

SPage {
    id: page
    property var h: ({})
    readonly property var opts: ["general:layout", "input:follow_mouse", "misc:focus_on_activate", "binds:workspace_back_and_forth", "dwindle:preserve_split", "cursor:hide_on_key_press", "cursor:inactive_timeout"]
    function refresh() { HyprOpt.get(opts, v => page.h = v); }
    function set(k, v) { const n = Object.assign({}, h); n[k] = v; h = n; HyprOpt.set(k, typeof v === "boolean" ? (v ? "true" : "false") : v); }
    Component.onCompleted: refresh()

    SHeader { text: "Окна"; Layout.topMargin: 0 }
    SGroup {
        SRow {
            icon: "dashboard"
            title: "Расположение окон"
            subtitle: page.h["general:layout"] === "master" ? "Одно главное окно и стопка остальных" : "Каждое новое окно делит место пополам"
            SSegment {
                model: [{ value: "dwindle", label: "Деление" }, { value: "master", label: "Главное окно" }]
                value: page.h["general:layout"]
                onActivated: v => page.set("general:layout", v)
            }
        }
        SRow {
            icon: "mouse"
            title: "Фокус следует за мышью"
            subtitle: "Окно становится активным, когда на него наводишь курсор"
            SToggle { checked: (page.h["input:follow_mouse"] ?? 1) === 1; onToggled: v => page.set("input:follow_mouse", v ? 1 : 0) }
        }
        SRow {
            icon: "open_in_new"
            title: "Переключаться на окно, которое просит внимания"
            subtitle: "Например, когда ссылка открывается в уже запущенном браузере"
            SToggle { checked: page.h["misc:focus_on_activate"] === true; onToggled: v => page.set("misc:focus_on_activate", v) }
        }
        SRow {
            icon: "splitscreen"
            title: "Сохранять направление деления"
            subtitle: "Деление окна не меняется при изменении размера"
            visible: page.h["general:layout"] !== "master"
            SToggle { checked: page.h["dwindle:preserve_split"] === true; onToggled: v => page.set("dwindle:preserve_split", v) }
        }
    }

    SHeader { text: "Рабочие столы" }
    SGroup {
        SRow {
            icon: "swap_horiz"
            title: "Повторное нажатие возвращает назад"
            subtitle: "Super + номер текущего стола переключает на предыдущий"
            SToggle { checked: !!page.h["binds:workspace_back_and_forth"]; onToggled: v => page.set("binds:workspace_back_and_forth", v) }
        }
        SRow {
            icon: "grid_view"
            title: "Рабочих столов на панели"
            SSlider { from: 1; to: 20; value: Config.options.bar.workspaces.shown; onReleased: v => Config.options.bar.workspaces.shown = Math.round(v) }
        }
        SRow {
            icon: "overview"
            title: "Обзор"
            subtitle: "Показ всех рабочих столов по Super"
            SToggle { checked: Config.options.overview.enable; onToggled: v => Config.options.overview.enable = v }
        }
        SRow {
            visible: Config.options.overview.enable
            icon: "table_rows"
            title: "Строк в обзоре"
            SSlider { from: 1; to: 4; value: Config.options.overview.rows; onReleased: v => Config.options.overview.rows = Math.round(v) }
        }
        SRow {
            visible: Config.options.overview.enable
            icon: "view_column"
            title: "Столбцов в обзоре"
            SSlider { from: 1; to: 8; value: Config.options.overview.columns; onReleased: v => Config.options.overview.columns = Math.round(v) }
        }
    }

    SHeader { text: "Курсор" }
    SGroup {
        SRow {
            icon: "keyboard"
            title: "Прятать курсор при наборе текста"
            SToggle { checked: page.h["cursor:hide_on_key_press"] === true; onToggled: v => page.set("cursor:hide_on_key_press", v) }
        }
        SRow {
            icon: "visibility_off"
            title: "Прятать неподвижный курсор"
            subtitle: (page.h["cursor:inactive_timeout"] ?? 0) > 0 ? "Через " + Math.round(page.h["cursor:inactive_timeout"]) + " с" : "Никогда"
            SCombo {
                model: [{ value: 0, label: "Никогда" }, { value: 3, label: "3 с" }, { value: 5, label: "5 с" }, { value: 10, label: "10 с" }, { value: 30, label: "30 с" }]
                value: Math.round(page.h["cursor:inactive_timeout"] ?? 0)
                onActivated: v => page.set("cursor:inactive_timeout", v)
            }
        }
    }
}
