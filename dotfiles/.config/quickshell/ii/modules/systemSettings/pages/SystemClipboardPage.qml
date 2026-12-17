import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    property var entries: []
    property bool running: false
    function refresh() {
        Sh.run("cliphist list 2>/dev/null | head -50", o => page.entries = o.split("\n").filter(l => l.trim() !== ""));
        Sh.run("pgrep -f 'wl-paste.*cliphist' >/dev/null && echo yes", o => page.running = o.trim() === "yes");
    }
    Component.onCompleted: refresh()

    SGroup {
        SRow {
            icon: "history"
            title: "История буфера обмена"
            subtitle: page.running ? "Сохраняется всё, что вы копируете. Открыть: Super + V" : "Служба cliphist не запущена"
            SValue { text: page.entries.length >= 50 ? "50+" : String(page.entries.length) }
        }
        SRow {
            icon: "delete_sweep"
            title: "Очистить историю"
            subtitle: "Удалить всё, что сохранено в буфере обмена"
            SButton { text: "Очистить"; enabled: page.entries.length > 0; onClicked: Sh.run("cliphist wipe; qs -c ii ipc call cliphistService update", () => { SysApp.toast("История очищена"); page.refresh(); }) }
        }
    }

    SHeader { text: "Последние записи"; visible: page.entries.length > 0 }
    SGroup {
        visible: page.entries.length > 0
        Repeater {
            model: page.entries.slice(0, 12)
            SRow {
                id: e
                required property string modelData
                readonly property string id: modelData.split("\t")[0]
                readonly property string body: modelData.slice(modelData.indexOf("\t") + 1)
                readonly property bool isImage: body.startsWith("[[ binary data")
                icon: isImage ? "image" : "notes"
                title: isImage ? "Изображение" : body.replace(/\s+/g, " ").slice(0, 120)
                minHeight: 46
                SButton {
                    icon: "content_copy"
                    implicitWidth: 34
                    onClicked: Sh.run(`cliphist decode ${Sh.q(e.id)} | wl-copy`, () => SysApp.toast("Скопировано"))
                }
                SButton {
                    icon: "close"
                    implicitWidth: 34
                    onClicked: Sh.run(`printf '%s' ${Sh.q(e.modelData)} | cliphist delete`, () => page.refresh())
                }
            }
        }
    }
}
