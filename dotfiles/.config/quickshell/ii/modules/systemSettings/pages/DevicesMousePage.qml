import QtQuick
import QtQuick.Layouts
import qs.modules.systemSettings

SPage {
    id: page
    property var h: ({})
    readonly property var opts: ["input:sensitivity", "input:accel_profile", "input:natural_scroll", "input:scroll_factor", "input:left_handed",
        "input:touchpad:natural_scroll", "input:touchpad:tap-to-click", "input:touchpad:disable_while_typing", "input:touchpad:scroll_factor",
        "input:touchpad:clickfinger_behavior", "input:touchpad:drag_lock", "input:touchpad:middle_button_emulation"]
    property bool hasTouchpad: false
    function refresh() {
        HyprOpt.get(opts, v => page.h = v);
        Sh.run("hyprctl devices -j", o => { try { page.hasTouchpad = JSON.parse(o).mice.some(m => m.name.includes("touchpad")); } catch (e) {} });
    }
    function set(k, v) { const n = Object.assign({}, h); n[k] = v; h = n; HyprOpt.set(k, typeof v === "boolean" ? (v ? "true" : "false") : v); }
    Component.onCompleted: refresh()

    SHeader { text: "Мышь"; Layout.topMargin: 0 }
    SGroup {
        SRow {
            icon: "speed"
            title: "Скорость указателя"
            SSlider {
                from: -1; to: 1; stepSize: 0.05; decimals: 0; displayFactor: 100
                value: page.h["input:sensitivity"] ?? 0
                onReleased: v => page.set("input:sensitivity", v.toFixed(2))
            }
        }
        SRow {
            icon: "trending_up"
            title: "Повышенная точность указателя"
            subtitle: "Ускорение: чем быстрее движение, тем дальше уходит курсор. Для игр лучше выключить"
            SToggle { checked: page.h["input:accel_profile"] !== "flat"; onToggled: v => page.set("input:accel_profile", v ? "adaptive" : "flat") }
        }
        SRow {
            icon: "swap_vert"
            title: "Обратная прокрутка колёсиком"
            SToggle { checked: page.h["input:natural_scroll"] === true; onToggled: v => page.set("input:natural_scroll", v) }
        }
        SRow {
            icon: "unfold_more"
            title: "Скорость прокрутки"
            SSlider { from: 0.2; to: 3; stepSize: 0.1; decimals: 1; suffix: "×"; value: page.h["input:scroll_factor"] ?? 1; onReleased: v => page.set("input:scroll_factor", v.toFixed(1)) }
        }
        SRow {
            icon: "back_hand"
            title: "Основная кнопка — правая"
            subtitle: "Для левшей"
            SToggle { checked: page.h["input:left_handed"] === true; onToggled: v => page.set("input:left_handed", v) }
        }
    }

    SHeader { text: "Тачпад"; visible: page.hasTouchpad }
    SGroup {
        visible: page.hasTouchpad
        SRow {
            icon: "touch_app"
            title: "Касание для нажатия"
            SToggle { checked: page.h["input:touchpad:tap-to-click"] === true; onToggled: v => page.set("input:touchpad:tap-to-click", v) }
        }
        SRow {
            icon: "swipe_vertical"
            title: "Естественная прокрутка"
            subtitle: "Содержимое двигается вслед за пальцами"
            SToggle { checked: page.h["input:touchpad:natural_scroll"] === true; onToggled: v => page.set("input:touchpad:natural_scroll", v) }
        }
        SRow {
            icon: "unfold_more"
            title: "Скорость прокрутки"
            SSlider { from: 0.1; to: 2; stepSize: 0.05; decimals: 2; suffix: "×"; value: page.h["input:touchpad:scroll_factor"] ?? 1; onReleased: v => page.set("input:touchpad:scroll_factor", v.toFixed(2)) }
        }
        SRow {
            icon: "keyboard_hide"
            title: "Отключать при наборе текста"
            SToggle { checked: page.h["input:touchpad:disable_while_typing"] === true; onToggled: v => page.set("input:touchpad:disable_while_typing", v) }
        }
        SRow {
            icon: "ads_click"
            title: "Правый клик двумя пальцами"
            subtitle: "Вместо нажатия в правом нижнем углу"
            SToggle { checked: page.h["input:touchpad:clickfinger_behavior"] === true; onToggled: v => page.set("input:touchpad:clickfinger_behavior", v) }
        }
        SRow {
            icon: "drag_pan"
            title: "Перетаскивание с фиксацией"
            subtitle: "Можно отпустить палец во время перетаскивания"
            SToggle { checked: page.h["input:touchpad:drag_lock"] === true || page.h["input:touchpad:drag_lock"] === 1; onToggled: v => page.set("input:touchpad:drag_lock", v ? 1 : 0) }
        }
    }
}
