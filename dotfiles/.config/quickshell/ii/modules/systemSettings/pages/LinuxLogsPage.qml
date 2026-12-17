import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.systemSettings

SPage {
    id: page
    property string level: "3"
    property string since: "-b"
    property var entries: []
    property bool loading: false
    function refresh() {
        page.loading = true;
        Sh.run(`journalctl ${since} -p ${level} -o json --no-pager -n 300 --output-fields=MESSAGE,SYSLOG_IDENTIFIER,_COMM,PRIORITY,__REALTIME_TIMESTAMP 2>/dev/null`, o => {
            const out = [];
            o.split("\n").forEach(l => {
                if (!l) return;
                try {
                    const j = JSON.parse(l);
                    let msg = j.MESSAGE;
                    if (Array.isArray(msg)) msg = String.fromCharCode(...msg);
                    out.push({ who: j.SYSLOG_IDENTIFIER || j._COMM || "?", msg: String(msg ?? ""), prio: +j.PRIORITY, time: new Date(+j.__REALTIME_TIMESTAMP / 1000) });
                } catch (e) {}
            });
            page.entries = out.reverse();
            page.loading = false;
        });
    }
    Component.onCompleted: refresh()
    onLevelChanged: refresh()
    onSinceChanged: refresh()

    RowLayout {
        spacing: 8
        SSegment {
            model: [{ value: "2", label: "Критические" }, { value: "3", label: "Ошибки" }, { value: "4", label: "Предупреждения" }]
            value: page.level
            onActivated: v => page.level = v
        }
        SSegment {
            model: [{ value: "-b", label: "С загрузки" }, { value: "--since=-1h", label: "За час" }, { value: "-b -1", label: "Прошлая загрузка" }]
            value: page.since
            onActivated: v => page.since = v
        }
        SButton { icon: "refresh"; implicitWidth: 34; busy: page.loading; onClicked: page.refresh() }
    }
    Text {
        Layout.leftMargin: 4
        Layout.topMargin: 6
        text: page.loading ? "Загрузка…" : page.entries.length === 0 ? "Записей нет — всё хорошо" : "Записей: " + page.entries.length + (page.entries.length >= 300 ? " (последние 300)" : "")
        color: SysTheme.fgFaint
        font.family: SysTheme.font
        font.pixelSize: 12
    }
    SGroup {
        visible: page.entries.length > 0
        Repeater {
            model: page.entries.slice(0, 120)
            SRow {
                required property var modelData
                icon: modelData.prio <= 2 ? "dangerous" : modelData.prio === 3 ? "error" : "warning"
                iconColor: modelData.prio <= 3 ? SysTheme.danger : SysTheme.warn
                title: modelData.who + "  ·  " + Qt.formatDateTime(modelData.time, "dd.MM HH:mm:ss")
                subtitle: modelData.msg
                selectableText: true
                minHeight: 50
            }
        }
    }
    RowLayout {
        Layout.topMargin: 8
        SButton { text: "Открыть полный журнал"; icon: "terminal"; onClicked: Sh.terminal(`journalctl ${page.since} -p ${page.level} --no-pager | less -R`, "Журнал") }
        SButton { text: "Копировать"; icon: "content_copy"; onClicked: Sh.run(["wl-copy", page.entries.map(e => Qt.formatDateTime(e.time, "dd.MM HH:mm:ss") + " " + e.who + ": " + e.msg).join("\n")], () => SysApp.toast("Скопировано")) }
    }
}
