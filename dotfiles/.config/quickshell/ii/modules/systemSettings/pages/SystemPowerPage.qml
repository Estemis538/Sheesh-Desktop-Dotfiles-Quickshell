import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.services
import qs.modules.common
import qs.modules.systemSettings

SPage {
    id: page
    readonly property string idleScript: Quickshell.shellPath("scripts/systemSettings/idle.py")
    property var idle: ({ lock: 0, dpms: 0, suspend: 0 })
    property int chargeLimit: -1
    property string batPath: ""
    function refresh() {
        Sh.run(["python3", idleScript, "get"], o => { try { page.idle = JSON.parse(o); } catch (e) {} });
        Sh.run("for b in /sys/class/power_supply/BAT*; do [ -f $b/charge_control_end_threshold ] && echo $b && cat $b/charge_control_end_threshold && break; done", o => {
            const l = o.trim().split("\n");
            if (l.length >= 2) { page.batPath = l[0]; page.chargeLimit = parseInt(l[1]); }
        });
    }
    Component.onCompleted: refresh()
    function setIdle(kind, secs) {
        Sh.run(["python3", idleScript, "set", kind, String(secs)], () => {
            Sh.detached("pkill -x hypridle; sleep 0.4; setsid -f hypridle >/dev/null 2>&1");
            page.refresh();
        });
    }
    readonly property var timeChoices: [
        { value: 60, label: "1 мин" }, { value: 120, label: "2 мин" }, { value: 300, label: "5 мин" },
        { value: 600, label: "10 мин" }, { value: 900, label: "15 мин" }, { value: 1200, label: "20 мин" },
        { value: 1500, label: "25 мин" }, { value: 1800, label: "30 мин" }, { value: 2700, label: "45 мин" },
        { value: 3600, label: "1 ч" }, { value: 7200, label: "2 ч" }, { value: 0, label: "Никогда" }
    ]
    function fmtTime(s) {
        if (!s || s <= 0) return "";
        const h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60);
        return (h > 0 ? h + " ч " : "") + m + " мин";
    }

    // battery card
    Rectangle {
        visible: Battery.available
        Layout.fillWidth: true
        implicitHeight: 96
        radius: SysTheme.radius
        color: SysTheme.card
        border.width: 1
        border.color: SysTheme.border
        RowLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 20
            Text {
                text: Math.round(Battery.percentage * 100) + "%"
                color: SysTheme.fg
                font.family: SysTheme.font
                font.pixelSize: 40
                font.weight: Font.Light
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: Battery.isCharging ? "Заряжается" + (page.fmtTime(Battery.timeToFull) ? " · до полного " + page.fmtTime(Battery.timeToFull) : "")
                        : Battery.isPluggedIn ? "Подключено к сети" : "От батареи" + (page.fmtTime(Battery.timeToEmpty) ? " · осталось " + page.fmtTime(Battery.timeToEmpty) : "")
                    color: SysTheme.fg
                    font.family: SysTheme.font
                    font.pixelSize: 14
                }
                SBar { Layout.fillWidth: true; value: Battery.percentage; fill: Battery.percentage < 0.2 ? SysTheme.danger : SysTheme.ok }
                Text {
                    text: "Износ: " + Math.round(Battery.health) + "% ёмкости" + (Battery.energyRate > 0 ? " · расход " + Battery.energyRate.toFixed(1) + " Вт" : "")
                    color: SysTheme.fgDim
                    font.family: SysTheme.font
                    font.pixelSize: 12
                }
            }
        }
    }

    SHeader { text: "Режим питания"; Layout.topMargin: Battery.available ? 20 : 0 }
    SGroup {
        SRow {
            icon: "speed"
            title: "Режим"
            subtitle: "Баланс между производительностью и временем работы"
            SSegment {
                model: [{ value: PowerProfile.PowerSaver, label: "Экономия" }, { value: PowerProfile.Balanced, label: "Баланс" }]
                    .concat(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: "Мощность" }] : [])
                value: PowerProfiles.profile
                onActivated: v => PowerProfiles.profile = v
            }
        }
        SRow {
            visible: page.chargeLimit > 0
            icon: "battery_charging_80"
            title: "Ограничить заряд до 80%"
            subtitle: "Батарея прослужит дольше, если ноутбук часто стоит на зарядке"
            SToggle {
                checked: page.chargeLimit > 0 && page.chargeLimit < 100
                onToggled: v => {
                    const val = v ? 80 : 100;
                    const bat = page.batPath.split("/").pop();
                    Sh.run(["pkexec", "bash", "-c",
                        `echo ${val} > ${page.batPath}/charge_control_end_threshold && ` +
                        (v ? `echo 'SUBSYSTEM=="power_supply", KERNEL=="${bat}", ATTR{charge_control_end_threshold}="80"' > /etc/udev/rules.d/90-battery-charge-limit.rules`
                           : `rm -f /etc/udev/rules.d/90-battery-charge-limit.rules`)], () => page.refresh());
                }
            }
        }
    }

    SHeader { text: "Экран и сон" }
    SGroup {
        SRow {
            icon: "lock_clock"
            title: "Блокировать экран через"
            SCombo { model: page.timeChoices; value: page.idle.lock; onActivated: v => page.setIdle("lock", v) }
        }
        SRow {
            icon: "monitor"
            title: "Выключать экран через"
            SCombo { model: page.timeChoices; value: page.idle.dpms; onActivated: v => page.setIdle("dpms", v) }
        }
        SRow {
            icon: "bedtime"
            title: "Переходить в спящий режим через"
            SCombo { model: page.timeChoices; value: page.idle.suspend; onActivated: v => page.setIdle("suspend", v) }
        }
    }
    SNote { text: "Таймауты хранятся в ~/.config/hypr/hypridle.conf, служба hypridle перезапускается автоматически." }

    SHeader { text: "Батарея"; visible: Battery.available }
    SGroup {
        visible: Battery.available
        SRow {
            icon: "battery_2_bar"
            title: "Предупреждать о низком заряде"
            SSlider { from: 5; to: 50; value: Config.options.battery.low; suffix: "%"; onReleased: v => Config.options.battery.low = Math.round(v) }
        }
        SRow {
            icon: "battery_alert"
            title: "Критический заряд"
            SSlider { from: 2; to: 20; value: Config.options.battery.critical; suffix: "%"; onReleased: v => Config.options.battery.critical = Math.round(v) }
        }
        SRow {
            icon: "power_settings_new"
            title: "Засыпать при почти разряженной батарее"
            subtitle: "При " + Config.options.battery.suspend + "% и без зарядки"
            SToggle { checked: Config.options.battery.automaticSuspend; onToggled: v => Config.options.battery.automaticSuspend = v }
        }
    }
}
