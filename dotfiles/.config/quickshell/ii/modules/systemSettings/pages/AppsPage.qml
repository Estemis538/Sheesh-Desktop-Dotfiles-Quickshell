import QtQuick
import QtQuick.Layouts
import qs.modules.systemSettings

SPage {
    SHubList {
        parentId: "apps"
        subtitles: ({
            "apps/installed": "Список программ, размер, удаление",
            "apps/defaults": "Чем открывать ссылки, папки, фото, видео и документы",
            "apps/startup": "Программы, которые запускаются при входе",
        })
    }
}
