import QtQuick
import QtQuick.Layouts
import qs.modules.systemSettings

SPage {
    id: page
    property string kernel: ""
    property string bootTime: ""
    property string cmdline: ""
    property var blame: []
    property var kernels: []
    property string loader: ""
    Component.onCompleted: {
        Sh.run("uname -sr", o => page.kernel = o.trim());
        Sh.run("LANG=C systemd-analyze 2>/dev/null | head -1 | sed 's/Startup finished in //'", o => page.bootTime = o.trim().replace(/ \+ /g, " + ").replace("firmware", "прошивка").replace("loader", "загрузчик").replace("kernel", "ядро").replace("userspace", "система").replace(/= /, "= "));
        Sh.run("cat /proc/cmdline", o => page.cmdline = o.trim());
        Sh.run("systemd-analyze blame --no-pager 2>/dev/null | head -10", o => page.blame = o.trim().split("\n").filter(l => l.trim()).map(l => { l = l.trim(); const i = l.lastIndexOf(" "); return [l.slice(0, i).trim(), l.slice(i + 1)]; }));
        Sh.run("pacman -Qq | grep -E '^linux(-[a-z0-9-]+)?$' | grep -v -E 'headers|firmware|api|docs'", o => page.kernels = o.trim().split("\n").filter(x => x));
        Sh.run("command -v limine >/dev/null && echo Limine || (command -v grub-install >/dev/null && echo GRUB) || (bootctl is-installed >/dev/null 2>&1 && echo systemd-boot)", o => page.loader = o.trim());
    }

    SGroup {
        SRow { icon: "memory"; title: "Ядро"; subtitle: page.kernel; selectableText: true }
        SRow { icon: "inventory_2"; title: "Установленные ядра"; subtitle: page.kernels.join(", ") }
        SRow { icon: "start"; title: "Загрузчик"; subtitle: page.loader || "неизвестно" }
        SRow { icon: "timer"; title: "Время загрузки"; subtitle: page.bootTime; selectableText: true }
        SRow { icon: "code"; title: "Параметры ядра"; subtitle: page.cmdline; selectableText: true }
    }

    SHeader { text: "Дольше всего запускаются" }
    SGroup {
        Repeater {
            model: page.blame
            SRow {
                required property var modelData
                title: modelData[1]
                minHeight: 44
                SValue { text: modelData[0] }
            }
        }
    }
    RowLayout {
        Layout.topMargin: 8
        SButton { text: "Критическая цепочка"; icon: "account_tree"; onClicked: Sh.terminal("systemd-analyze critical-chain --no-pager", "Загрузка") }
        SButton { text: "Модули ядра"; icon: "extension"; onClicked: Sh.terminal("lsmod | sort -k2 -n -r | head -60", "Модули ядра") }
    }
}
