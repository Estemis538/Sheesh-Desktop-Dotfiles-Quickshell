import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.systemSettings

SPage {
    id: page
    property var temps: []
    property var fans: []
    property var freqs: []
    property string governor: ""
    property var governors: []
    property var swaps: []
    property string gpu: ""
    function refresh() {
        Sh.run("sensors -j 2>/dev/null", o => {
            try {
                const j = JSON.parse(o), t = [], f = [];
                for (const chip in j) {
                    for (const k in j[chip]) {
                        const v = j[chip][k];
                        if (typeof v !== "object") continue;
                        for (const kk in v) {
                            if (/^temp\d+_input$/.test(kk) && v[kk] > 0) t.push({ name: chip.split("-")[0] + " · " + k, value: v[kk] });
                            if (/^fan\d+_input$/.test(kk)) f.push({ name: chip.split("-")[0] + " · " + k, value: v[kk] });
                        }
                    }
                }
                page.temps = t; page.fans = f;
            } catch (e) {}
        });
        Sh.run("nvidia-smi --query-gpu=name,temperature.gpu,utilization.gpu,power.draw --format=csv,noheader 2>/dev/null", o => page.gpu = o.trim());
        Sh.run("awk '{printf \"%d\\n\", $1/1000}' /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq", o => page.freqs = o.trim().split("\n").map(Number));
        Sh.run("cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor; cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_governors", o => {
            const l = o.trim().split("\n"); page.governor = l[0]; page.governors = (l[1] ?? "").split(" ").filter(x => x);
        });
        Sh.run("swapon --show=NAME,TYPE,SIZE,USED --noheadings --bytes", o => page.swaps = o.trim().split("\n").filter(l => l).map(l => l.trim().split(/\s+/)));
    }
    Component.onCompleted: refresh()
    Timer { interval: 2500; running: true; repeat: true; onTriggered: page.refresh() }

    SHeader { text: "Процессор"; Layout.topMargin: 0 }
    SGroup {
        SRow {
            icon: "speed"
            title: "Частота"
            subtitle: page.freqs.length ? "Средняя " + Math.round(page.freqs.reduce((a, b) => a + b, 0) / page.freqs.length) + " МГц · макс. " + Math.max(...page.freqs) + " МГц" : ""
            SBar { implicitWidth: 160; value: page.freqs.length ? Math.max(...page.freqs) / 5200 : 0; fill: SysTheme.accent }
        }
        SRow {
            icon: "memory"
            title: "Нагрузка"
            subtitle: Math.round(ResourceUsage.cpuUsage * 100) + "% · память " + Math.round(ResourceUsage.memoryUsedPercentage * 100) + "%"
            SBar { implicitWidth: 160; value: ResourceUsage.cpuUsage }
        }
        SRow {
            icon: "tune"
            title: "Регулятор частоты (governor)"
            subtitle: "Обычно им управляет режим питания"
            SCombo {
                model: page.governors
                value: page.governor
                onActivated: v => Sh.run(["pkexec", "bash", "-c", "for c in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do echo " + v + " > $c; done"], () => page.refresh())
            }
        }
    }

    SHeader { text: "Видеокарта"; visible: page.gpu !== "" }
    SGroup {
        visible: page.gpu !== ""
        SRow {
            readonly property var p: page.gpu.split(", ")
            icon: "developer_board"
            title: p[0] ?? ""
            subtitle: "Температура " + (p[1] ?? "?") + " °C · загрузка " + (p[2] ?? "?") + " · питание " + (p[3] ?? "?")
        }
    }

    SHeader { text: "Температуры" }
    SGroup {
        Repeater {
            model: page.temps
            SRow {
                required property var modelData
                icon: "thermostat"
                iconColor: modelData.value > 85 ? SysTheme.danger : modelData.value > 70 ? SysTheme.warn : SysTheme.fgDim
                title: modelData.name
                minHeight: 44
                SValue { text: modelData.value.toFixed(0) + " °C" }
            }
        }
    }
    SHeader { text: "Вентиляторы"; visible: page.fans.length > 0 }
    SGroup {
        visible: page.fans.length > 0
        Repeater {
            model: page.fans
            SRow { required property var modelData; icon: "mode_fan"; title: modelData.name; minHeight: 44; SValue { text: modelData.value + " об/мин" } }
        }
    }

    SHeader { text: "Подкачка" }
    SGroup {
        Repeater {
            model: page.swaps
            SRow {
                required property var modelData
                icon: modelData[0].includes("zram") ? "compress" : "swap_horiz"
                title: modelData[0].includes("zram") ? "Сжатая память (zram)" : "Файл подкачки " + modelData[0]
                subtitle: SystemStats.formatBytes(+modelData[3]) + " из " + SystemStats.formatBytes(+modelData[2])
                SBar { implicitWidth: 160; value: +modelData[3] / +modelData[2] }
            }
        }
    }
}
