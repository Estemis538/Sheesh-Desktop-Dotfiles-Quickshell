import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.systemSettings

SPage {
    id: page
    property var info: ({})
    property var zones: []
    property var locales: []
    property string now: ""
    function refresh() {
        Sh.run("timedatectl show", o => { const r = {}; o.trim().split("\n").forEach(l => { const i = l.indexOf("="); r[l.slice(0, i)] = l.slice(i + 1); }); page.info = r; });
        Sh.run("localectl status | grep -o 'LANG=[^ ]*' | head -1 | cut -d= -f2", o => { const n = Object.assign({}, page.info); n.lang = o.trim(); page.info = n; });
    }
    Component.onCompleted: {
        refresh();
        Sh.run("timedatectl list-timezones", o => page.zones = o.trim().split("\n"));
        Sh.run("localectl list-locales", o => page.locales = o.trim().split("\n").filter(l => l !== "C.UTF-8"));
    }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: page.now = new Date().toLocaleString(Qt.locale("ru_RU"), "dddd, d MMMM yyyy · " + (Config.options.time.format.includes("AP") ? "h:mm:ss AP" : "HH:mm:ss")) }
    readonly property var langNames: ({ "ru_RU.UTF-8": "Русский", "en_US.UTF-8": "English (US)", "kk_KZ.UTF-8": "Қазақ тілі", "de_DE.UTF-8": "Deutsch", "uk_UA.UTF-8": "Українська" })

    Text {
        Layout.leftMargin: 4
        Layout.bottomMargin: 6
        text: page.now
        color: SysTheme.fg
        font.family: SysTheme.font
        font.pixelSize: 18
    }

    SHeader { text: "Дата и время"; Layout.topMargin: 6 }
    SGroup {
        SRow {
            icon: "sync"
            title: "Устанавливать время автоматически"
            subtitle: page.info.NTPSynchronized === "yes" ? "Синхронизировано через интернет" : "Не синхронизировано"
            SToggle { checked: page.info.NTP === "yes"; onToggled: v => Sh.run(["timedatectl", "set-ntp", v ? "true" : "false"], () => page.refresh()) }
        }
        SRow {
            icon: "public"
            title: "Часовой пояс"
            SCombo {
                implicitWidth: 260
                searchable: true
                popupWidth: 300
                model: page.zones
                value: page.info.Timezone
                onActivated: v => Sh.run(["timedatectl", "set-timezone", v], () => page.refresh())
            }
        }
        SRow {
            icon: "schedule"
            title: "Формат времени"
            SSegment {
                model: [{ value: "hh:mm", label: "24 часа" }, { value: "h:mm AP", label: "12 часов" }]
                value: Config.options.time.format.includes("AP") ? "h:mm AP" : "hh:mm"
                onActivated: v => Config.options.time.format = v
            }
        }
        SRow {
            icon: "calendar_today"
            title: "Формат даты"
            SCombo {
                implicitWidth: 220
                model: [
                    { value: "dd/MM", label: "17/12 (день/месяц)" }, { value: "dd.MM", label: "17.12" },
                    { value: "MM/dd", label: "12/17 (месяц/день)" }, { value: "d MMM", label: "17 дек." }
                ]
                value: Config.options.time.shortDateFormat
                onActivated: v => {
                    Config.options.time.shortDateFormat = v;
                    Config.options.time.dateFormat = "ddd, " + v;
                    Config.options.time.dateWithYearFormat = v + (v.includes(".") ? ".yyyy" : v.includes(" ") ? " yyyy" : "/yyyy");
                }
            }
        }
        SRow {
            icon: "timer"
            title: "Показывать секунды"
            SToggle { checked: Config.options.time.secondPrecision; onToggled: v => Config.options.time.secondPrecision = v }
        }
    }

    SHeader { text: "Язык и регион" }
    SGroup {
        SRow {
            icon: "translate"
            title: "Язык системы"
            subtitle: "Применится после повторного входа"
            SCombo {
                implicitWidth: 220
                model: page.locales.map(l => ({ value: l, label: page.langNames[l] ?? l }))
                value: page.info.lang
                onActivated: v => Sh.run(["localectl", "set-locale", "LANG=" + v], () => { SysApp.toast("Выйдите и войдите снова, чтобы применить"); page.refresh(); })
            }
        }
        SRow {
            icon: "language"
            title: "Добавить язык в систему"
            subtitle: "Включить нужные языки в /etc/locale.gen и сгенерировать"
            SButton { text: "Открыть"; onClicked: Sh.terminal("sudo ${EDITOR:-nano} /etc/locale.gen && sudo locale-gen", "Языки системы") }
        }
        SRow {
            icon: "keyboard"
            title: "Раскладки клавиатуры"
            clickable: true
            onClicked: SysApp.open("devices/keyboard")
        }
    }
}
