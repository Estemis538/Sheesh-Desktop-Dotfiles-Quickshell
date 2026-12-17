import QtQuick
import QtQuick.Layouts
import qs.modules.systemSettings

SPage {
    id: page
    property var h: ({})
    property int cursorSize: 24
    property string cursorTheme: ""
    property var cursorThemes: []
    readonly property var opts: ["cursor:zoom_factor", "animations:enabled", "misc:disable_hyprland_logo"]
    function refresh() {
        HyprOpt.get(opts, v => page.h = v);
        Sh.run("gsettings get org.gnome.desktop.interface cursor-size; gsettings get org.gnome.desktop.interface cursor-theme", o => {
            const l = o.trim().split("\n");
            page.cursorSize = parseInt(l[0]) || 24;
            page.cursorTheme = (l[1] ?? "").replace(/'/g, "");
        });
        Sh.run("for d in ~/.local/share/icons /usr/share/icons ~/.icons; do for t in \"$d\"/*/; do [ -d \"$t/cursors\" ] && basename \"$t\"; done; done 2>/dev/null | sort -u", o => page.cursorThemes = o.trim().split("\n").filter(x => x && x !== "default"));
    }
    function set(k, v) { const n = Object.assign({}, h); n[k] = v; h = n; HyprOpt.set(k, typeof v === "boolean" ? (v ? "true" : "false") : v); }
    function applyCursor(theme, size) {
        page.cursorTheme = theme; page.cursorSize = size;
        Sh.run(`hyprctl setcursor ${Sh.q(theme)} ${size}; gsettings set org.gnome.desktop.interface cursor-theme ${Sh.q(theme)}; gsettings set org.gnome.desktop.interface cursor-size ${size};
            f=~/.config/hypr/hyprland/execs.lua; grep -q 'hyprctl setcursor' "$f" && sed -i -E 's|hyprctl setcursor [^"]*"|hyprctl setcursor ${theme} ${size}"|' "$f"`);
    }
    Component.onCompleted: refresh()

    SHeader { text: "Зрение"; Layout.topMargin: 0 }
    SGroup {
        SRow {
            icon: "mouse"
            title: "Размер курсора"
            SSegment {
                model: [{ value: 24, label: "Обычный" }, { value: 32, label: "Крупный" }, { value: 48, label: "Очень крупный" }]
                value: page.cursorSize
                onActivated: v => page.applyCursor(page.cursorTheme, v)
            }
        }
        SRow {
            icon: "arrow_selector_tool"
            title: "Стиль курсора"
            SCombo { implicitWidth: 240; model: page.cursorThemes; value: page.cursorTheme; onActivated: v => page.applyCursor(v, page.cursorSize) }
        }
        SRow {
            icon: "zoom_in"
            title: "Экранная лупа"
            subtitle: "Увеличение области вокруг курсора"
            SSlider { from: 1; to: 4; stepSize: 0.1; decimals: 1; suffix: "×"; value: page.h["cursor:zoom_factor"] ?? 1; onReleased: v => page.set("cursor:zoom_factor", v.toFixed(1)) }
        }
        SRow {
            icon: "text_fields"
            title: "Размер текста в приложениях"
            subtitle: "Масштаб шрифтов GTK-приложений"
            SCombo {
                id: tScale
                property real val: 1
                Component.onCompleted: Sh.run("gsettings get org.gnome.desktop.interface text-scaling-factor", o => tScale.val = parseFloat(o) || 1)
                model: [1, 1.1, 1.25, 1.5, 1.75, 2].map(v => ({ value: v, label: Math.round(v * 100) + "%" }))
                value: [1, 1.1, 1.25, 1.5, 1.75, 2].reduce((a, b) => Math.abs(b - tScale.val) < Math.abs(a - tScale.val) ? b : a)
                onActivated: v => { tScale.val = v; Sh.detached(["gsettings", "set", "org.gnome.desktop.interface", "text-scaling-factor", String(v)]); }
            }
        }
        SRow {
            icon: "display_settings"
            title: "Масштаб всего экрана"
            clickable: true
            onClicked: SysApp.open("system/display")
        }
    }

    SHeader { text: "Движение" }
    SGroup {
        SRow {
            icon: "animation"
            title: "Эффекты анимации"
            subtitle: "Выключите, если анимации мешают или укачивают"
            SToggle { checked: page.h["animations:enabled"] === true; onToggled: v => page.set("animations:enabled", v) }
        }
    }

    SHeader { text: "Ввод" }
    SGroup {
        SRow {
            icon: "keyboard"
            title: "Экранная клавиатура"
            SButton { text: "Показать"; onClicked: Sh.detached("qs -c ii ipc call osk toggle") }
        }
        SRow {
            icon: "keyboard_alt"
            title: "Повтор клавиш и раскладки"
            clickable: true
            onClicked: SysApp.open("devices/keyboard")
        }
    }
}
