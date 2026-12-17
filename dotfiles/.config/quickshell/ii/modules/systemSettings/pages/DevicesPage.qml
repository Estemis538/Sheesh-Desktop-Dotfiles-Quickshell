import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: (Bluetooth.devices?.values ?? []).slice().sort(BluetoothStatus.sortFunction)
    readonly property var known: devices.filter(d => d.paired || d.connected)
    readonly property var nearby: devices.filter(d => !d.paired && !d.connected && d.name && d.name !== d.address.replace(/:/g, "-"))
    function iconFor(d) {
        const i = (d.icon ?? "").toLowerCase();
        if (i.includes("headset") || i.includes("headphone")) return "headphones";
        if (i.includes("audio") || i.includes("speaker")) return "speaker";
        if (i.includes("phone")) return "smartphone";
        if (i.includes("mouse")) return "mouse";
        if (i.includes("keyboard")) return "keyboard";
        if (i.includes("gaming") || i.includes("joystick")) return "sports_esports";
        if (i.includes("computer")) return "computer";
        return "bluetooth";
    }
    Component.onDestruction: if (adapter && adapter.discovering) adapter.discovering = false

    SGroup {
        SRow {
            icon: "bluetooth"
            title: "Bluetooth"
            subtitle: !BluetoothStatus.available ? "Адаптер не найден" : page.adapter?.enabled ? (page.adapter.discovering ? "Поиск устройств…" : "Включён") : "Выключен"
            SButton {
                visible: page.adapter?.enabled ?? false
                text: page.adapter?.discovering ? "Остановить поиск" : "Добавить устройство"
                icon: page.adapter?.discovering ? "" : "add"
                busy: page.adapter?.discovering ?? false
                onClicked: page.adapter.discovering = !page.adapter.discovering
            }
            SToggle {
                enabled: BluetoothStatus.available
                checked: page.adapter?.enabled ?? false
                onToggled: v => { if (page.adapter) page.adapter.enabled = v; }
            }
        }
    }

    SHeader { text: "Мои устройства"; visible: page.known.length > 0 }
    SGroup {
        visible: page.known.length > 0
        Repeater {
            model: page.known
            SRow {
                id: dev
                required property var modelData
                icon: page.iconFor(modelData)
                iconColor: modelData.connected ? SysTheme.accent : SysTheme.fgDim
                title: modelData.name || modelData.address
                subtitle: (modelData.connected ? "Подключено" : modelData.state === BluetoothDeviceState.Connecting ? "Подключение…" : "Сопряжено")
                    + (modelData.batteryAvailable ? " · батарея " + Math.round(modelData.battery * 100) + "%" : "")
                SButton {
                    text: dev.modelData.connected ? "Отключить" : "Подключить"
                    enabled: page.adapter?.enabled ?? false
                    busy: dev.modelData.state === BluetoothDeviceState.Connecting || dev.modelData.state === BluetoothDeviceState.Disconnecting
                    onClicked: dev.modelData.connected ? dev.modelData.disconnect() : dev.modelData.connect()
                }
                SButton {
                    icon: "delete"
                    implicitWidth: 34
                    onClicked: SysApp.confirm({ title: "Удалить «" + (dev.modelData.name || dev.modelData.address) + "»?", text: "Чтобы снова подключить устройство, его нужно будет заново сопрячь.", okText: "Удалить", danger: true }, () => dev.modelData.forget())
                }
            }
        }
    }

    SHeader { text: "Рядом"; visible: (page.adapter?.discovering ?? false) || page.nearby.length > 0 }
    SGroup {
        visible: (page.adapter?.discovering ?? false) || page.nearby.length > 0
        SRow {
            visible: page.nearby.length === 0
            icon: "bluetooth_searching"
            title: "Ищем устройства…"
            subtitle: "Переведите устройство в режим сопряжения"
        }
        Repeater {
            model: page.nearby
            SRow {
                id: nd
                required property var modelData
                icon: page.iconFor(modelData)
                title: modelData.name
                subtitle: modelData.pairing ? "Сопряжение…" : modelData.address
                SButton {
                    text: "Подключить"
                    accent: true
                    busy: nd.modelData.pairing || nd.modelData.state === BluetoothDeviceState.Connecting
                    onClicked: { nd.modelData.trusted = true; nd.modelData.pair(); }
                }
            }
        }
    }

    SHeader { text: "Другие устройства" }
    SHubList {
        parentId: "devices"
        subtitles: ({
            "devices/mouse": "Скорость указателя, прокрутка, жесты тачпада",
            "devices/keyboard": "Раскладки, переключение языка, повтор клавиш",
            "devices/printers": "Принтеры CUPS",
        })
    }
}
