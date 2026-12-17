import QtQuick
import QtQuick.Layouts
import qs.modules.systemSettings

SPage {
    SHubList {
        parentId: "system"
        subtitles: ({
            "system/display": "Яркость, ночной свет, разрешение и частота",
            "system/sound": "Громкость, устройства вывода и ввода, микшер",
            "system/notifications": "Всплывающие уведомления, «Не беспокоить»",
            "system/power": "Батарея, режим питания, сон и блокировка",
            "system/storage": "Что занимает место и очистка",
            "system/multitasking": "Рабочие столы, обзор, фокус окон",
            "system/clipboard": "История буфера обмена",
            "system/about": "Характеристики устройства, имя компьютера",
        })
    }
}
