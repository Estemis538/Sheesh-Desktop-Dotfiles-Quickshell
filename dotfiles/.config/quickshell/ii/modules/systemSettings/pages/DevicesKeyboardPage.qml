import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    property var h: ({})
    readonly property var opts: ["input:kb_layout", "input:kb_variant", "input:kb_options", "input:repeat_rate", "input:repeat_delay", "input:numlock_by_default"]
    readonly property var layouts: String(h["input:kb_layout"] ?? "").split(",").filter(x => x)
    readonly property var kbOpts: String(h["input:kb_options"] ?? "").split(",").filter(x => x)
    readonly property string switchOpt: kbOpts.find(o => o.startsWith("grp:")) ?? ""
    readonly property var names: ({
        us: "Английская (США)", ru: "Русская", kz: "Казахская", ua: "Украинская", by: "Белорусская", gb: "Английская (Великобритания)",
        de: "Немецкая", fr: "Французская", es: "Испанская", it: "Итальянская", pl: "Польская", tr: "Турецкая", uz: "Узбекская",
        kg: "Киргизская", az: "Азербайджанская", ge: "Грузинская", am: "Армянская", cn: "Китайская", jp: "Японская", kr: "Корейская",
        ara: "Арабская", il: "Иврит", gr: "Греческая", cz: "Чешская", pt: "Португальская", br: "Португальская (Бразилия)"
    })
    function refresh() { HyprOpt.get(opts, v => page.h = v); }
    function setLayouts(list) {
        const n = Object.assign({}, h); n["input:kb_layout"] = list.join(","); h = n;
        // variants must have one slot per layout
        HyprOpt.setMany({ "input:kb_layout": list.join(","), "input:kb_variant": list.map(() => "").join(",") });
    }
    function setSwitch(opt) {
        const rest = kbOpts.filter(o => !o.startsWith("grp:"));
        if (opt) rest.push(opt);
        const n = Object.assign({}, h); n["input:kb_options"] = rest.join(","); h = n;
        HyprOpt.set("input:kb_options", rest.join(","));
    }
    function set(k, v) { const n = Object.assign({}, h); n[k] = v; h = n; HyprOpt.set(k, typeof v === "boolean" ? (v ? "true" : "false") : v); }
    Component.onCompleted: refresh()

    SHeader { text: "Раскладки"; Layout.topMargin: 0 }
    SGroup {
        Repeater {
            model: page.layouts
            SRow {
                id: lr
                required property string modelData
                required property int index
                icon: "language"
                title: page.names[modelData] ?? modelData.toUpperCase()
                subtitle: lr.index === 0 ? "Основная" : ""
                SButton { visible: lr.index > 0; icon: "arrow_upward"; implicitWidth: 34; onClicked: { const l = page.layouts.slice(); l.splice(lr.index, 1); l.splice(lr.index - 1, 0, lr.modelData); page.setLayouts(l); } }
                SButton { enabled: page.layouts.length > 1; icon: "close"; implicitWidth: 34; onClicked: page.setLayouts(page.layouts.filter((x, i) => i !== lr.index)) }
            }
        }
        SRow {
            icon: "add"
            title: "Добавить раскладку"
            SCombo {
                implicitWidth: 260
                searchable: true
                placeholder: "Выберите язык…"
                model: Object.keys(page.names).filter(k => !page.layouts.includes(k)).map(k => ({ value: k, label: page.names[k] })).sort((a, b) => a.label.localeCompare(b.label))
                onActivated: v => page.setLayouts(page.layouts.concat([v]))
            }
        }
    }
    SGroup {
        Layout.topMargin: 8
        SRow {
            icon: "keyboard_command_key"
            title: "Переключение раскладки"
            SCombo {
                implicitWidth: 220
                model: [
                    { value: "grp:alt_shift_toggle", label: "Alt + Shift" }, { value: "grp:ctrl_shift_toggle", label: "Ctrl + Shift" },
                    { value: "grp:win_space_toggle", label: "Super + Пробел" }, { value: "grp:caps_toggle", label: "Caps Lock" },
                    { value: "grp:alt_space_toggle", label: "Alt + Пробел" }, { value: "", label: "Не назначено" }
                ]
                value: page.switchOpt
                onActivated: v => page.setSwitch(v)
            }
        }
        SRow {
            icon: "keyboard_capslock"
            title: "Caps Lock как ещё один Ctrl"
            SToggle {
                checked: page.kbOpts.includes("ctrl:nocaps")
                onToggled: v => {
                    const rest = page.kbOpts.filter(o => o !== "ctrl:nocaps");
                    if (v) rest.push("ctrl:nocaps");
                    const n = Object.assign({}, page.h); n["input:kb_options"] = rest.join(","); page.h = n;
                    HyprOpt.set("input:kb_options", rest.join(","));
                }
            }
        }
        SRow {
            icon: "pin"
            title: "Num Lock включён при запуске"
            SToggle { checked: page.h["input:numlock_by_default"] === true; onToggled: v => page.set("input:numlock_by_default", v) }
        }
    }

    SHeader { text: "Повтор клавиш" }
    SGroup {
        SRow {
            icon: "hourglass_top"
            title: "Задержка перед повтором"
            subtitle: "Сколько держать клавишу, прежде чем символ начнёт повторяться"
            SSlider { from: 150; to: 800; stepSize: 10; suffix: " мс"; value: page.h["input:repeat_delay"] ?? 600; onReleased: v => page.set("input:repeat_delay", Math.round(v)) }
        }
        SRow {
            icon: "fast_forward"
            title: "Скорость повтора"
            subtitle: "Символов в секунду"
            SSlider { from: 10; to: 80; value: page.h["input:repeat_rate"] ?? 25; onReleased: v => page.set("input:repeat_rate", Math.round(v)) }
        }
    }
    SField {
        Layout.fillWidth: true
        Layout.topMargin: 10
        placeholderText: "Проверьте здесь: зажмите любую клавишу"
    }

    SHeader { text: "Сочетания клавиш" }
    SGroup {
        SRow {
            icon: "keyboard"
            title: "Редактор сочетаний клавиш"
            subtitle: "Горячие клавиши Hyprland"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached("qs -p ~/.config/quickshell/ii/shortcut-editor.qml")
        }
    }
}
