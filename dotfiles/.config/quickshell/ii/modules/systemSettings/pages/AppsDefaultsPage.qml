import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.systemSettings

SPage {
    id: page
    property var data: ({})
    readonly property string script: Quickshell.shellPath("scripts/systemSettings/defaults.py")
    readonly property var kinds: [
        ["browser", "public", "Браузер", "Ссылки и веб-страницы"],
        ["files", "folder", "Файловый менеджер", "Папки"],
        ["image", "image", "Просмотр изображений", "PNG, JPG, WebP, GIF"],
        ["video", "movie", "Видеоплеер", "MP4, MKV, WebM"],
        ["music", "music_note", "Музыка", "MP3, FLAC, OGG"],
        ["pdf", "picture_as_pdf", "PDF", "Документы PDF"],
        ["text", "description", "Текстовый редактор", "TXT, Markdown, скрипты"],
        ["archive", "folder_zip", "Архивы", "ZIP, 7z, TAR, RAR"],
        ["mail", "mail", "Почта", "Ссылки mailto:"],
    ]
    function refresh() { Sh.run(["python3", script], o => { try { page.data = JSON.parse(o); } catch (e) {} }); }
    Component.onCompleted: refresh()

    SGroup {
        Repeater {
            model: page.kinds
            SRow {
                id: kr
                required property var modelData
                readonly property var info: page.data[modelData[0]] ?? ({ current: "", apps: [] })
                icon: modelData[1]
                title: modelData[2]
                subtitle: info.apps.length === 0 && page.data[modelData[0]] ? "Нет подходящих приложений" : modelData[3]
                SCombo {
                    implicitWidth: 260
                    enabled: kr.info.apps.length > 0
                    placeholder: kr.info.current ? kr.info.current.replace(".desktop", "") : "Не выбрано"
                    model: kr.info.apps.map(a => ({ value: a.id, label: a.name }))
                    value: kr.info.current
                    onActivated: v => Sh.run(["python3", page.script, "set", kr.modelData[0], v], () => page.refresh())
                }
            }
        }
    }
    SNote { text: "Меняется сразу для всех типов файлов из группы (через xdg-mime)." }
}
