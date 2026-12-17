import QtQuick
import QtQuick.Layouts
import qs.modules.systemSettings

SPage {
    id: page
    property var h: ({})
    property bool hasGamemode: false
    property bool hasMangohud: false
    property bool hasGamescope: false
    readonly property var opts: ["animations:enabled", "general:allow_tearing", "misc:vrr", "decoration:blur:enabled", "misc:render_unfocused_fps", "cursor:no_hardware_cursors"]
    readonly property bool gameMode: h["animations:enabled"] === false && h["decoration:blur:enabled"] === false
    function refresh() { HyprOpt.get(opts, v => page.h = v); }
    function set(k, v) { const n = Object.assign({}, h); n[k] = v; h = n; HyprOpt.set(k, typeof v === "boolean" ? (v ? "true" : "false") : v); }
    Component.onCompleted: {
        refresh();
        Sh.run("command -v gamemoderun >/dev/null && echo g; command -v mangohud >/dev/null && echo m; command -v gamescope >/dev/null && echo s", o => {
            page.hasGamemode = o.includes("g"); page.hasMangohud = o.includes("m"); page.hasGamescope = o.includes("s");
        });
    }
    Connections { target: HyprOpt; function onChanged() { page.refresh(); } }

    SGroup {
        SRow {
            icon: "sports_esports"
            iconColor: page.gameMode ? SysTheme.ok : SysTheme.fgDim
            title: "Игровой режим"
            subtitle: "Выключает анимации, размытие, тени и отступы — больше FPS и меньше задержка"
            SToggle {
                checked: page.gameMode
                onToggled: v => {
                    const keys = ["animations:enabled", "decoration:shadow:enabled", "decoration:blur:enabled", "general:gaps_in", "general:gaps_out", "general:border_size", "decoration:rounding", "general:allow_tearing"];
                    if (v) HyprOpt.setMany({ "animations:enabled": 0, "decoration:shadow:enabled": 0, "decoration:blur:enabled": 0, "general:gaps_in": 0, "general:gaps_out": 0, "general:border_size": 1, "decoration:rounding": 0, "general:allow_tearing": 1 });
                    else HyprOpt.resetMany(keys);
                }
            }
        }
    }

    SHeader { text: "Экран" }
    SGroup {
        SRow {
            icon: "speed"
            title: "Переменная частота обновления (VRR)"
            subtitle: "Убирает разрывы и подтормаживания, если монитор поддерживает FreeSync / G-Sync"
            SCombo {
                implicitWidth: 230
                model: [{ value: 0, label: "Выключено" }, { value: 2, label: "Только в полноэкранных играх" }, { value: 1, label: "Всегда" }]
                value: page.h["misc:vrr"] ?? 0
                onActivated: v => page.set("misc:vrr", v)
            }
        }
        SRow {
            icon: "bolt"
            title: "Разрешить разрывы изображения (tearing)"
            subtitle: "Меньше задержка ввода в играх, которые этого просят"
            SToggle { checked: page.h["general:allow_tearing"] === true; onToggled: v => page.set("general:allow_tearing", v) }
        }
    }

    SHeader { text: "Инструменты" }
    SGroup {
        SRow {
            icon: "memory"
            title: "GameMode"
            subtitle: page.hasGamemode ? "Установлен. В Steam: параметры запуска «gamemoderun %command%»" : "Не установлен — оптимизирует процессор и планировщик во время игры"
            SButton { visible: !page.hasGamemode; text: "Установить"; onClicked: Sh.terminal("sudo pacman -S --needed gamemode lib32-gamemode", "Установка GameMode") }
        }
        SRow {
            icon: "monitoring"
            title: "MangoHud"
            subtitle: page.hasMangohud ? "Установлен. Показ FPS: «mangohud %command%»" : "Не установлен — счётчик FPS и нагрузки поверх игры"
            SButton { visible: !page.hasMangohud; text: "Установить"; onClicked: Sh.terminal("sudo pacman -S --needed mangohud lib32-mangohud", "Установка MangoHud") }
        }
        SRow {
            icon: "crop_free"
            title: "Gamescope"
            subtitle: page.hasGamescope ? "Установлен. Отдельный композитор для игр: «gamescope -f -- %command%»" : "Не установлен"
        }
        SRow {
            icon: "stadia_controller"
            title: "Steam"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached("steam")
        }
    }
}
