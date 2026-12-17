import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings
import qs.modules.ii.background.widgets.mac

SPage {
    id: page
    property string hostname: ""
    property string model: ""
    property real diskFrac: 0
    property string diskText: ""
    property string lastUpdate: ""
    property string wifi: ""
    property real trashBytes: 0
    Component.onCompleted: {
        Sh.run("cat /proc/sys/kernel/hostname", o => page.hostname = o.trim());
        Sh.run("echo \"$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null) $(cat /sys/class/dmi/id/product_name 2>/dev/null)\"", o => page.model = o.trim());
        Sh.run("df -B1 --output=used,size / | tail -1", o => {
            const p = o.trim().split(/\s+/).map(Number);
            page.diskFrac = p[0] / p[1];
            page.diskText = SystemStats.formatBytes(p[1] - p[0]) + " свободно из " + SystemStats.formatBytes(p[1]);
        });
        Sh.run("grep -a 'starting full system upgrade' /var/log/pacman.log | tail -1 | cut -c2-11", o => page.lastUpdate = o.trim());
        Sh.run("nmcli -t -f TYPE,STATE,CONNECTION dev | grep ':connected:' | head -1", o => { const p = o.trim().split(":"); page.wifi = p.length >= 3 ? (p[0] === "ethernet" ? "Ethernet" : p.slice(2).join(":")) : ""; });
        Sh.run("du -sb ~/.local/share/Trash 2>/dev/null | cut -f1", o => page.trashBytes = parseInt(o) || 0);
    }
    readonly property int daysSinceUpdate: lastUpdate ? Math.floor((Date.now() - new Date(lastUpdate).getTime()) / 86400000) : -1

    // device header
    RowLayout {
        Layout.fillWidth: true
        Layout.bottomMargin: 8
        spacing: 18
        RoundImage {
            Layout.preferredWidth: 168
            Layout.preferredHeight: 96
            radius: 12
            source: Config.options.background.wallpaperPath
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { text: page.hostname; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 22; font.weight: Font.DemiBold }
            Text { Layout.fillWidth: true; text: page.model; color: SysTheme.fgDim; font.family: SysTheme.font; font.pixelSize: 13; elide: Text.ElideRight }
            Text {
                text: "О системе"
                color: aboutMa.containsMouse ? SysTheme.accentHover : SysTheme.accent
                font.family: SysTheme.font
                font.pixelSize: 13
                MouseArea { id: aboutMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: SysApp.open("system/about") }
            }
        }
    }

    // status tiles
    GridLayout {
        Layout.fillWidth: true
        columns: 4
        columnSpacing: 8
        rowSpacing: 8
        Repeater {
            model: [
                { icon: page.wifi === "Ethernet" ? "lan" : page.wifi ? "wifi" : "wifi_off", title: page.wifi || "Нет сети", sub: page.wifi ? "Подключено" : "Не подключено", page: "network", on: page.wifi !== "" },
                { icon: "bluetooth", title: "Bluetooth", sub: !BluetoothStatus.enabled ? "Выключен" : BluetoothStatus.connected ? (BluetoothStatus.firstActiveDevice?.name ?? "Подключено") : "Включён", page: "devices", on: BluetoothStatus.enabled },
                { icon: Battery.available ? (Battery.isCharging ? "battery_charging_full" : "battery_full") : "power", title: Battery.available ? Math.round(Battery.percentage * 100) + "%" : "Питание", sub: Battery.available ? (Battery.isCharging ? "Заряжается" : "От батареи") : "От сети", page: "system/power", on: true },
                { icon: Updates.count > 0 ? "update" : "check_circle", title: Updates.count > 0 ? Updates.count + " обновлений" : "Обновлено", sub: page.daysSinceUpdate >= 0 ? (page.daysSinceUpdate === 0 ? "Сегодня" : page.daysSinceUpdate + " дн. назад") : "", page: "update", on: Updates.count > 0 },
            ]
            Rectangle {
                id: tile
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 88
                radius: SysTheme.radius
                color: tMa.containsMouse ? SysTheme.cardHover : SysTheme.card
                border.width: 1
                border.color: SysTheme.border
                Behavior on color { ColorAnimation { duration: 100 } }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 1
                    MaterialSymbol { text: tile.modelData.icon; iconSize: 22; color: tile.modelData.on ? SysTheme.accent : SysTheme.fgFaint }
                    Item { Layout.fillHeight: true }
                    Text { Layout.fillWidth: true; text: tile.modelData.title; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 13; font.weight: Font.Medium; elide: Text.ElideRight }
                    Text { Layout.fillWidth: true; text: tile.modelData.sub; color: SysTheme.fgDim; font.family: SysTheme.font; font.pixelSize: 11; elide: Text.ElideRight }
                }
                MouseArea { id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: SysApp.open(tile.modelData.page) }
            }
        }
    }

    SHeader { text: "Быстрые настройки" }
    SGroup {
        SRow {
            icon: "dark_mode"
            title: "Тёмная тема"
            SToggle {
                checked: Appearance.m3colors.darkmode
                onToggled: v => Sh.detached(`${Directories.wallpaperSwitchScriptPath} --mode ${v ? "dark" : "light"} --noswitch`)
            }
        }
        SRow {
            icon: "volume_up"
            title: "Громкость"
            SSlider {
                from: 0; to: 100; suffix: "%"
                value: Math.round((Audio.sink?.audio.volume ?? 0) * 100)
                onMoved: v => { if (Audio.sink) Audio.sink.audio.volume = v / 100; }
            }
        }
        SRow {
            icon: "brightness_6"
            title: "Яркость"
            visible: Battery.available
            SSlider {
                id: br
                from: 1; to: 100; suffix: "%"
                Component.onCompleted: Sh.run("brightnessctl -m | head -1 | cut -d, -f4", o => br.value = parseInt(o) || 50)
                onMoved: v => Sh.detached(["brightnessctl", "-q", "set", Math.round(v) + "%"])
            }
        }
        SRow {
            icon: "sports_esports"
            title: "Игровой режим"
            clickable: true
            onClicked: SysApp.open("gaming")
        }
    }

    SHeader { text: "Обратите внимание"; visible: page.diskFrac > 0.8 || page.trashBytes > 1073741824 || page.daysSinceUpdate > 14 }
    SGroup {
        visible: page.diskFrac > 0.8 || page.trashBytes > 1073741824 || page.daysSinceUpdate > 14
        SRow {
            visible: page.diskFrac > 0.8
            icon: "hard_drive"
            iconColor: page.diskFrac > 0.9 ? SysTheme.danger : SysTheme.warn
            title: "Диск заполнен на " + Math.round(page.diskFrac * 100) + "%"
            subtitle: page.diskText
            clickable: true
            onClicked: SysApp.open("system/storage")
            SBar { implicitWidth: 140; value: page.diskFrac }
        }
        SRow {
            visible: page.trashBytes > 1073741824
            icon: "delete"
            iconColor: SysTheme.warn
            title: "В корзине " + SystemStats.formatBytes(page.trashBytes)
            subtitle: "Удалённые файлы всё ещё занимают место"
            clickable: true
            onClicked: SysApp.open("system/storage")
        }
        SRow {
            visible: page.daysSinceUpdate > 14
            icon: "update"
            iconColor: SysTheme.warn
            title: "Система не обновлялась " + page.daysSinceUpdate + " дн."
            clickable: true
            onClicked: SysApp.open("update")
        }
    }

    SHeader { text: "Часто нужное" }
    SGroup {
        SRow { icon: "desktop_windows"; title: "Экран"; subtitle: "Яркость, ночной свет, разрешение"; clickable: true; onClicked: SysApp.open("system/display") }
        SRow { icon: "wallpaper"; title: "Фон"; subtitle: "Обои рабочего стола"; clickable: true; onClicked: SysApp.open("personalization/background") }
        SRow { icon: "apps"; title: "Установленные приложения"; subtitle: "Удалить ненужное"; clickable: true; onClicked: SysApp.open("apps/installed") }
        SRow { icon: "settings_applications"; title: "Службы"; subtitle: "Что запущено в системе"; clickable: true; onClicked: SysApp.open("linux/services") }
    }
}
