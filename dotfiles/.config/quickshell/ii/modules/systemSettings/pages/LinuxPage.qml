import QtQuick
import QtQuick.Layouts
import qs.modules.systemSettings

SPage {
    description: "Инструменты для тех, кто хочет заглянуть под капот"
    SHubList {
        parentId: "linux"
        subtitles: ({
            "linux/services": "Запуск, остановка и автозапуск служб systemd",
            "linux/logs": "Ошибки системы с последней загрузки",
            "linux/packages": "Сколько пакетов, сироты, кэш, зеркала",
            "linux/boot": "Ядро, время загрузки, что тормозит запуск",
            "linux/hyprland": "Версия, ошибки конфига, перезагрузка",
            "linux/hardware": "Температуры, частоты процессора, подкачка",
        })
    }
}
