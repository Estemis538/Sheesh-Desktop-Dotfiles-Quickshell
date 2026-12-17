import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    property var monitors: []
    property int brightness: -1
    property int nightTemp: 6000
    readonly property string luaPath: Quickshell.env("HOME") + "/.config/hypr/hyprland/general.lua"
    function refresh() {
        Sh.run("hyprctl monitors -j", o => { try { page.monitors = JSON.parse(o); } catch (e) {} });
        Sh.run("brightnessctl -m 2>/dev/null | head -1", o => {
            const p = o.trim().split(",");
            if (p.length >= 4) page.brightness = parseInt(p[3]);
        });
        Sh.run("hyprctl hyprsunset temperature 2>/dev/null", o => { const t = parseInt(o); if (!isNaN(t)) page.nightTemp = t; });
    }
    Component.onCompleted: refresh()

    // pending change that is reverted unless confirmed (like Windows)
    property var revert: null
    property int revertLeft: 0
    Timer {
        id: revertTimer
        interval: 1000
        repeat: true
        onTriggered: {
            page.revertLeft--;
            if (page.revertLeft <= 0) { stop(); page.applyMonitor(page.revert.name, page.revert.vals, false); page.revert = null; SysApp.toast("Изменения отменены"); }
        }
    }
    function applyMonitor(name, vals, askToKeep) {
        const m = monitors.find(x => x.name === name);
        if (askToKeep && m) {
            revert = { name: name, vals: {
                mode: m.width + "x" + m.height + "@" + Math.round(m.refreshRate),
                scale: String(m.scale), transform: String(m.transform) } };
            revertLeft = 15;
            revertTimer.restart();
        }
        const args = Object.keys(vals).map(k => k + "=" + vals[k]);
        Sh.run(["python3", Quickshell.shellPath("scripts/systemSettings/monitor.py"), luaPath, name].concat(args), () => {
            Sh.run("hyprctl reload >/dev/null; sleep 0.6", () => page.refresh());
        });
    }

    Rectangle {
        visible: page.revert !== null
        Layout.fillWidth: true
        Layout.bottomMargin: 10
        implicitHeight: 64
        radius: SysTheme.radius
        color: Qt.rgba(0.04, 0.52, 1, 0.16)
        border.width: 1
        border.color: Qt.rgba(0.04, 0.52, 1, 0.5)
        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            Text { Layout.fillWidth: true; text: "Сохранить эти параметры экрана? Возврат через " + page.revertLeft + " с"; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 14 }
            SButton { text: "Сохранить"; accent: true; onClicked: { revertTimer.stop(); page.revert = null; } }
            SButton { text: "Отменить"; onClicked: { revertTimer.stop(); page.applyMonitor(page.revert.name, page.revert.vals, false); page.revert = null; } }
        }
    }

    SHeader { text: "Яркость и цвет"; Layout.topMargin: 0 }
    SRow {
        icon: "brightness_6"
        title: "Яркость"
        subtitle: "Изменение яркости встроенного экрана"
        visible: page.brightness >= 0
        SSlider {
            from: 1; to: 100
            value: page.brightness
            suffix: "%"
            onMoved: v => Sh.detached(["brightnessctl", "-q", "set", Math.round(v) + "%"])
        }
    }
    SExpander {
        icon: "nightlight"
        title: "Ночной свет"
        subtitle: page.nightTemp < 5900 ? "Вкл. — " + page.nightTemp + " K" : "Тёплые цвета, чтобы легче засыпать"
        headerControl: Component {
            SToggle {
                checked: page.nightTemp < 5900
                onToggled: v => {
                    const t = v ? Config.options.light.night.colorTemperature : 6000;
                    Sh.run(`pidof hyprsunset >/dev/null || (hyprsunset >/dev/null 2>&1 &) ; sleep 0.3; hyprctl hyprsunset temperature ${t}`, () => page.refresh());
                }
            }
        }
        SSubRow {
            title: "Сила"
            subtitle: "Цветовая температура, K"
            SSlider {
                from: 2500; to: 6000; stepSize: 100
                value: Config.options.light.night.colorTemperature
                onMoved: v => {
                    Config.options.light.night.colorTemperature = Math.round(v);
                    if (page.nightTemp < 5900) Sh.detached(["hyprctl", "hyprsunset", "temperature", String(Math.round(v))]);
                }
                onReleased: page.refresh()
            }
        }
        SSubRow {
            title: "По расписанию"
            subtitle: "Включать вечером и выключать утром автоматически"
            SToggle { checked: Config.options.light.night.automatic; onToggled: v => Config.options.light.night.automatic = v }
        }
        SSubRow {
            title: "Включить в"
            SField { implicitWidth: 90; text: Config.options.light.night.from; inputMask: "99:99"; onEditingFinished: Config.options.light.night.from = text }
        }
        SSubRow {
            title: "Выключить в"
            SField { implicitWidth: 90; text: Config.options.light.night.to; inputMask: "99:99"; onEditingFinished: Config.options.light.night.to = text }
        }
    }

    SHeader { text: "Масштаб и макет" }
    Repeater {
        model: page.monitors
        SExpander {
            id: mon
            required property var modelData
            expanded: true
            icon: "desktop_windows"
            title: mon.modelData.name + (mon.modelData.description ? " — " + mon.modelData.description : "")
            subtitle: mon.modelData.width + " × " + mon.modelData.height + ", " + Math.round(mon.modelData.refreshRate) + " Гц, масштаб " + Math.round(mon.modelData.scale * 100) + "%"
            readonly property var modes: (mon.modelData.availableModes ?? []).map(s => {
                const m = /(\d+)x(\d+)@([\d.]+)/.exec(s);
                return m ? { w: +m[1], h: +m[2], hz: Math.round(+m[3]) } : null;
            }).filter(x => x)
            readonly property var resolutions: [...new Set(modes.map(m => m.w + "x" + m.h))]
                .sort((a, b) => b.split("x")[0] * b.split("x")[1] - a.split("x")[0] * a.split("x")[1])
            readonly property string curRes: mon.modelData.width + "x" + mon.modelData.height
            readonly property int curHz: Math.round(mon.modelData.refreshRate)
            SSubRow {
                title: "Масштаб"
                subtitle: "Размер текста, приложений и других элементов"
                SCombo {
                    model: [1, 1.25, 1.333333, 1.5, 1.6, 1.75, 2].map(v => ({ value: v, label: Math.round(v * 100) + "%" + (v === 1 ? " (рекомендуется)" : "") }))
                    value: [1, 1.25, 1.333333, 1.5, 1.6, 1.75, 2].reduce((a, b) => Math.abs(b - mon.modelData.scale) < Math.abs(a - mon.modelData.scale) ? b : a)
                    onActivated: v => page.applyMonitor(mon.modelData.name, { scale: String(v) }, true)
                }
            }
            SSubRow {
                title: "Разрешение экрана"
                SCombo {
                    model: mon.resolutions.map(r => ({ value: r, label: r.replace("x", " × ") + (r === mon.resolutions[0] ? " (рекомендуется)" : "") }))
                    value: mon.curRes
                    onActivated: v => {
                        const hz = Math.max(...mon.modes.filter(m => m.w + "x" + m.h === v).map(m => m.hz));
                        page.applyMonitor(mon.modelData.name, { mode: v + "@" + hz }, true);
                    }
                }
            }
            SSubRow {
                title: "Частота обновления"
                subtitle: "Чем выше, тем плавнее движение"
                SCombo {
                    model: [...new Set(mon.modes.filter(m => m.w + "x" + m.h === mon.curRes).map(m => m.hz))].sort((a, b) => b - a).map(h => ({ value: h, label: h + " Гц" }))
                    value: mon.curHz
                    onActivated: v => page.applyMonitor(mon.modelData.name, { mode: mon.curRes + "@" + v }, true)
                }
            }
            SSubRow {
                title: "Ориентация экрана"
                SCombo {
                    model: [{ value: 0, label: "Альбомная" }, { value: 1, label: "Книжная" }, { value: 2, label: "Альбомная (перевёрнутая)" }, { value: 3, label: "Книжная (перевёрнутая)" }]
                    value: mon.modelData.transform
                    onActivated: v => page.applyMonitor(mon.modelData.name, { transform: String(v) }, true)
                }
            }
        }
    }
    SNote { text: "Параметры мониторов сохраняются в ~/.config/hypr/hyprland/general.lua, перед изменением создаётся копия general.lua.bak-settings." }
}
