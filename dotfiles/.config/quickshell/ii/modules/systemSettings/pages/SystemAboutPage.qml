import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    property string hostname: ""
    property var spec: ({})
    readonly property var order: [
        ["model", "Устройство"], ["cpu", "Процессор"], ["gpu", "Видеокарта"], ["ram", "Оперативная память"],
        ["disk", "Диск"], ["os", "Система"], ["kernel", "Ядро"], ["de", "Оболочка"], ["uptime", "Работает"], ["bios", "BIOS"]
    ]
    function refresh() {
        Sh.run("cat /proc/sys/kernel/hostname", o => page.hostname = o.trim());
        Sh.run(`echo "model=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null) $(cat /sys/class/dmi/id/product_name 2>/dev/null)"
            echo "cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ //') · $(nproc) потоков"
            echo "gpu=$(lspci 2>/dev/null | grep -iE 'vga|3d|display' | sed -E 's/.*: //; s/Corporation //; s/ \\(rev.*//' | paste -sd '|' | sed 's/|/ · /g')"
            echo "ram=$(awk '/MemTotal/{printf "%.1f ГБ", $2/1048576}' /proc/meminfo)"
            echo "disk=$(lsblk -dno MODEL,SIZE $(findmnt -no SOURCE / | sed -E 's/\\[.*//; s/p?[0-9]+$//') 2>/dev/null | sed 's/  */ /g' | head -1)"
            echo "os=$(. /etc/os-release; echo $PRETTY_NAME)"
            echo "kernel=$(uname -r)"
            echo "de=Hyprland $(hyprctl version -j 2>/dev/null | grep -m1 '"tag"' | cut -d'"' -f4) + Quickshell"
            echo "uptime=$(uptime -p | sed 's/up //; s/weeks\\?/нед/; s/days\\?/дн/; s/hours\\?/ч/; s/minutes\\?/мин/')"
            echo "bios=$(cat /sys/class/dmi/id/bios_version 2>/dev/null) ($(cat /sys/class/dmi/id/bios_date 2>/dev/null))"`, o => {
            const s = {};
            o.trim().split("\n").forEach(l => { const i = l.indexOf("="); if (i > 0) s[l.slice(0, i)] = l.slice(i + 1).trim(); });
            page.spec = s;
        });
    }
    Component.onCompleted: refresh()

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 92
        radius: SysTheme.radius
        color: SysTheme.card
        border.width: 1
        border.color: SysTheme.border
        RowLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 18
            MaterialSymbol { text: "laptop_chromebook"; iconSize: 40; color: SysTheme.fgDim }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: page.hostname; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 20; font.weight: Font.DemiBold }
                Text { text: page.spec.model ?? ""; color: SysTheme.fgDim; font.family: SysTheme.font; font.pixelSize: 13 }
            }
            SButton {
                text: "Переименовать"
                onClicked: SysApp.prompt({ title: "Имя компьютера", text: "Латинские буквы, цифры и дефис. Имя видно в сети.", value: page.hostname, okText: "Сохранить" }, v => {
                    const name = v.trim();
                    if (!/^[A-Za-z0-9][A-Za-z0-9-]{0,62}$/.test(name)) { SysApp.toast("Недопустимое имя"); return; }
                    Sh.run(["hostnamectl", "set-hostname", name], (o, code) => { SysApp.toast(code === 0 ? "Имя изменено" : "Не удалось изменить имя"); page.refresh(); });
                })
            }
        }
    }

    SHeader { text: "Характеристики" }
    SGroup {
        Repeater {
            model: page.order.filter(k => (page.spec[k[0]] ?? "") !== "")
            SRow {
                required property var modelData
                title: modelData[1]
                subtitle: page.spec[modelData[0]]
                selectableText: true
            }
        }
    }
    RowLayout {
        Layout.topMargin: 8
        spacing: 8
        SButton {
            text: "Копировать"
            icon: "content_copy"
            onClicked: Sh.run(["wl-copy", page.order.filter(k => page.spec[k[0]]).map(k => k[1] + ": " + page.spec[k[0]]).join("\n")], () => SysApp.toast("Скопировано"))
        }
        SButton { text: "Датчики"; icon: "thermostat"; onClicked: SysApp.open("linux/hardware") }
    }
}
