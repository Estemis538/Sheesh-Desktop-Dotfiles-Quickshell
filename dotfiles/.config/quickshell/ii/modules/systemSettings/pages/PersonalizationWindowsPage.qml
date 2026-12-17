import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.systemSettings

SPage {
    id: page
    description: "Внешний вид окон приложений. Изменения видны сразу"
    property var h: ({})
    readonly property var opts: ["general:gaps_in", "general:gaps_out", "general:border_size", "decoration:rounding",
        "decoration:blur:enabled", "decoration:blur:size", "decoration:blur:passes", "decoration:shadow:enabled", "decoration:shadow:range",
        "animations:enabled", "decoration:dim_inactive", "decoration:dim_strength", "decoration:inactive_opacity", "general:resize_on_border"]
    function refresh() { HyprOpt.get(opts, v => page.h = v); }
    function set(k, v) { const n = Object.assign({}, h); n[k] = v; h = n; HyprOpt.set(k, typeof v === "boolean" ? (v ? "true" : "false") : v); }
    Component.onCompleted: refresh()

    SHeader { text: "Форма"; Layout.topMargin: 0 }
    SGroup {
        SRow {
            icon: "rounded_corner"
            title: "Скругление углов"
            SSlider { from: 0; to: 30; suffix: " px"; value: page.h["decoration:rounding"] ?? 0; onReleased: v => page.set("decoration:rounding", Math.round(v)) }
        }
        SRow {
            icon: "padding"
            title: "Отступ между окнами"
            SSlider { from: 0; to: 30; suffix: " px"; value: page.h["general:gaps_in"] ?? 0; onReleased: v => page.set("general:gaps_in", Math.round(v)) }
        }
        SRow {
            icon: "fit_screen"
            title: "Отступ от краёв экрана"
            SSlider { from: 0; to: 40; suffix: " px"; value: page.h["general:gaps_out"] ?? 0; onReleased: v => page.set("general:gaps_out", Math.round(v)) }
        }
        SRow {
            icon: "border_style"
            title: "Толщина рамки"
            SSlider { from: 0; to: 6; suffix: " px"; value: page.h["general:border_size"] ?? 0; onReleased: v => page.set("general:border_size", Math.round(v)) }
        }
        SRow {
            icon: "drag_pan"
            title: "Менять размер, потянув за край"
            SToggle { checked: page.h["general:resize_on_border"] === true; onToggled: v => page.set("general:resize_on_border", v) }
        }
    }

    SHeader { text: "Эффекты" }
    SGroup {
        SRow {
            icon: "animation"
            title: "Анимации"
            subtitle: "Плавное открытие окон и переключение столов"
            SToggle { checked: page.h["animations:enabled"] === true; onToggled: v => page.set("animations:enabled", v) }
        }
        SRow {
            icon: "blur_on"
            title: "Размытие"
            subtitle: "Размытие под прозрачными окнами и панелями. Выключите, если ноутбук тормозит"
            SToggle { checked: page.h["decoration:blur:enabled"] === true; onToggled: v => page.set("decoration:blur:enabled", v) }
        }
        SRow {
            visible: page.h["decoration:blur:enabled"] === true
            icon: "lens_blur"
            title: "Сила размытия"
            SSlider { from: 1; to: 16; value: page.h["decoration:blur:size"] ?? 5; onReleased: v => page.set("decoration:blur:size", Math.round(v)) }
        }
        SRow {
            visible: page.h["decoration:blur:enabled"] === true
            icon: "layers"
            title: "Качество размытия"
            subtitle: "Больше проходов — красивее, но тяжелее для видеокарты"
            SSlider { from: 1; to: 4; value: page.h["decoration:blur:passes"] ?? 1; onReleased: v => page.set("decoration:blur:passes", Math.round(v)) }
        }
        SRow {
            icon: "ev_shadow"
            title: "Тени окон"
            SToggle { checked: page.h["decoration:shadow:enabled"] === true; onToggled: v => page.set("decoration:shadow:enabled", v) }
        }
        SRow {
            icon: "brightness_low"
            title: "Затемнять неактивные окна"
            SToggle { checked: page.h["decoration:dim_inactive"] === true; onToggled: v => page.set("decoration:dim_inactive", v) }
        }
        SRow {
            visible: page.h["decoration:dim_inactive"] === true
            icon: "gradient"
            title: "Сила затемнения"
            SSlider { from: 0; to: 0.5; stepSize: 0.01; displayFactor: 100; suffix: "%"; value: page.h["decoration:dim_strength"] ?? 0.1; onReleased: v => page.set("decoration:dim_strength", v.toFixed(2)) }
        }
        SRow {
            icon: "opacity"
            title: "Прозрачность неактивных окон"
            SSlider { from: 0.5; to: 1; stepSize: 0.01; displayFactor: 100; suffix: "%"; value: page.h["decoration:inactive_opacity"] ?? 1; onReleased: v => page.set("decoration:inactive_opacity", v.toFixed(2)) }
        }
    }

    RowLayout {
        Layout.topMargin: 10
        SButton {
            text: "Сбросить всё на этой странице"
            icon: "restart_alt"
            onClicked: SysApp.confirm({ title: "Вернуть стандартный вид окон?", text: "Будут убраны изменения, сделанные на этой странице.", okText: "Сбросить" }, () => {
                HyprOpt.resetMany(page.opts);
                resetTimer.start();
            })
        }
    }
    Timer { id: resetTimer; interval: 1200; onTriggered: page.refresh() }
}
