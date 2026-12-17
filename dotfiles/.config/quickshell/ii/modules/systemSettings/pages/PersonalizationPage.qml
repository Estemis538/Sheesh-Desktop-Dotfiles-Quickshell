import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.common
import qs.modules.ii.background.widgets.mac
import qs.modules.systemSettings

SPage {
    // preview of the current desktop
    RoundImage {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 360
        Layout.preferredHeight: 202
        Layout.bottomMargin: 14
        radius: 14
        source: Config.options.background.wallpaperPath
    }
    SHubList {
        parentId: "personalization"
        subtitles: ({
            "personalization/background": "Обои, смена обоев, параллакс",
            "personalization/colors": "Тёмная или светлая тема, акцентный цвет, прозрачность",
            "personalization/windows": "Отступы, скругление, рамки, размытие и анимации",
            "personalization/shell": "Верхняя панель, док, панель задач, рабочий стол",
            "personalization/lock": "Вид экрана блокировки",
            "personalization/fonts": "Шрифты оболочки",
        })
    }
}
