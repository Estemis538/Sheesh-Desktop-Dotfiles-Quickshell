import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.systemSettings

SPage {
    id: page
    property var families: []
    Component.onCompleted: Sh.run("fc-list : family | cut -d, -f1 | sort -u", o => page.families = o.split("\n").filter(f => f && !f.startsWith(".")))
    readonly property var slots: [
        ["main", "Основной", "Текст интерфейса оболочки"],
        ["title", "Заголовки", "Крупные надписи"],
        ["numbers", "Цифры", "Часы и числа"],
        ["monospace", "Моноширинный", "Код и терминальные элементы"],
        ["reading", "Для чтения", "Длинные тексты, ответы ИИ"],
    ]
    SGroup {
        Repeater {
            model: page.slots
            SRow {
                id: fr
                required property var modelData
                icon: "match_case"
                title: modelData[1]
                subtitle: modelData[2]
                Text {
                    text: "Аа Бб 123"
                    color: SysTheme.fgDim
                    font.family: Config.options.appearance.fonts[fr.modelData[0]]
                    font.pixelSize: 15
                }
                SCombo {
                    implicitWidth: 230
                    searchable: true
                    popupWidth: 300
                    model: page.families
                    value: Config.options.appearance.fonts[fr.modelData[0]]
                    onActivated: v => Config.options.appearance.fonts[fr.modelData[0]] = v
                }
            }
        }
    }
    SNote { text: "Шрифты меняются только в оболочке. Чтобы установить новый шрифт, положите файл в ~/.local/share/fonts." }
}
