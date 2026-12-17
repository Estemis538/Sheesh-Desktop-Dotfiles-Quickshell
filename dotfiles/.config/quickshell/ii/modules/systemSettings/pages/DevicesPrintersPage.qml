import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    property var printers: []
    property string defaultPrinter: ""
    property bool cups: false
    function refresh() {
        Sh.run("systemctl is-active cups.service cups.socket | grep -q '^active' && echo yes", o => page.cups = o.trim() === "yes");
        Sh.run("LANG=C lpstat -p 2>/dev/null; echo '--'; LANG=C lpstat -d 2>/dev/null", o => {
            const [a, b] = o.split("--");
            page.printers = a.trim().split("\n").filter(l => l.startsWith("printer ")).map(l => {
                const p = l.split(" ");
                return { name: p[1], idle: l.includes("is idle"), disabled: l.includes("disabled") };
            });
            const m = /destination: (\S+)/.exec(b ?? "");
            page.defaultPrinter = m ? m[1] : "";
        });
    }
    Component.onCompleted: refresh()

    SGroup {
        SRow {
            icon: "print"
            title: "Служба печати CUPS"
            subtitle: page.cups ? "Работает" : "Выключена — принтеры недоступны"
            SToggle {
                checked: page.cups
                onToggled: v => Sh.run(["systemctl", v ? "enable" : "disable", "--now", "cups.service", "cups.socket"], () => page.refresh())
            }
        }
        SRow {
            icon: "add"
            title: "Добавить принтер или сканер"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached("system-config-printer || xdg-open http://localhost:631")
        }
    }
    SHeader { text: "Принтеры"; visible: page.printers.length > 0 }
    SGroup {
        visible: page.printers.length > 0
        Repeater {
            model: page.printers
            SRow {
                id: pr
                required property var modelData
                icon: "print"
                title: modelData.name
                subtitle: (modelData.name === page.defaultPrinter ? "По умолчанию · " : "") + (modelData.disabled ? "Отключён" : modelData.idle ? "Готов" : "Печатает")
                SButton { visible: pr.modelData.name !== page.defaultPrinter; text: "Сделать основным"; onClicked: Sh.run(["lpoptions", "-d", pr.modelData.name], () => page.refresh()) }
                SButton { text: "Пробная страница"; onClicked: Sh.run(["lp", "-d", pr.modelData.name, "/usr/share/cups/data/testprint"], () => SysApp.toast("Отправлено на печать")) }
            }
        }
    }
    SNote { visible: page.cups && page.printers.length === 0; text: "Принтеры не найдены." }
}
