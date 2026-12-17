import QtQuick
import QtQuick.Layouts
import qs.modules.systemSettings

SPage {
    id: page
    property string scope: "system"
    property string show: "running"
    property var units: []
    property bool loading: false
    function refresh() {
        page.loading = true;
        const flag = scope === "user" ? "--user " : "";
        Sh.run(`systemctl ${flag}list-unit-files --type=service --no-legend --no-pager | awk '{print $1" "$2}'; echo '---'; systemctl ${flag}list-units --type=service --all --no-legend --no-pager --plain | awk '{d=""; for(i=5;i<=NF;i++) d=d" "$i; print $1"\\t"$3"\\t"$4"\\t"d}'`, o => {
            const [files, live] = o.split("---");
            const en = {};
            files.trim().split("\n").forEach(l => { const p = l.split(" "); en[p[0]] = p[1]; });
            const out = {};
            live.trim().split("\n").filter(l => l).forEach(l => {
                const p = l.split("\t");
                out[p[0]] = { name: p[0], active: p[1], sub: p[2], desc: (p[3] ?? "").trim(), enabled: en[p[0]] ?? "" };
            });
            Object.keys(en).forEach(n => { if (!out[n] && !n.includes("@")) out[n] = { name: n, active: "inactive", sub: "dead", desc: "", enabled: en[n] }; });
            page.units = Object.values(out).sort((a, b) => a.name.localeCompare(b.name));
            page.loading = false;
        });
    }
    Component.onCompleted: refresh()
    onScopeChanged: refresh()
    readonly property var shown: {
        const q = filter.text.trim().toLowerCase();
        return units.filter(u => (show === "all" || (show === "running" ? u.sub === "running" : u.active === "failed"))
            && (q === "" || u.name.toLowerCase().includes(q) || u.desc.toLowerCase().includes(q)));
    }
    function ctl(verb, u) {
        const args = ["systemctl"].concat(scope === "user" ? ["--user"] : []).concat([verb, u]);
        Sh.run(args, (o, code) => { if (code !== 0) SysApp.toast("Не удалось: " + verb + " " + u); page.refresh(); });
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        SSegment {
            model: [{ value: "system", label: "Система" }, { value: "user", label: "Пользователь" }]
            value: page.scope
            onActivated: v => page.scope = v
        }
        SSegment {
            model: [{ value: "running", label: "Работают" }, { value: "failed", label: "С ошибкой" }, { value: "all", label: "Все" }]
            value: page.show
            onActivated: v => page.show = v
        }
        SField { id: filter; Layout.fillWidth: true; placeholderText: "Найти службу" }
    }
    Text {
        Layout.leftMargin: 4
        Layout.topMargin: 6
        text: page.loading ? "Загрузка…" : "Показано: " + Math.min(page.shown.length, 150) + (page.shown.length > 150 ? " из " + page.shown.length : "")
        color: SysTheme.fgFaint
        font.family: SysTheme.font
        font.pixelSize: 12
    }
    SGroup {
        visible: page.shown.length > 0
        Repeater {
            model: page.shown.slice(0, 150)
            SRow {
                id: sv
                required property var modelData
                icon: modelData.active === "failed" ? "error" : modelData.sub === "running" ? "play_circle" : "radio_button_unchecked"
                iconColor: modelData.active === "failed" ? SysTheme.danger : modelData.sub === "running" ? SysTheme.ok : SysTheme.fgFaint
                title: modelData.name.replace(/\.service$/, "")
                subtitle: (modelData.desc ? modelData.desc + " · " : "") + (modelData.enabled === "enabled" ? "автозапуск" : modelData.enabled === "static" ? "запускается по требованию" : modelData.enabled === "disabled" ? "без автозапуска" : modelData.enabled)
                minHeight: 54
                SButton {
                    icon: sv.modelData.sub === "running" ? "stop" : "play_arrow"
                    implicitWidth: 34
                    onClicked: page.ctl(sv.modelData.sub === "running" ? "stop" : "start", sv.modelData.name)
                }
                SButton { icon: "restart_alt"; implicitWidth: 34; visible: sv.modelData.sub === "running"; onClicked: page.ctl("restart", sv.modelData.name) }
                SButton {
                    icon: "receipt_long"; implicitWidth: 34
                    onClicked: Sh.terminal(`journalctl ${page.scope === "user" ? "--user " : ""}-u ${Sh.q(sv.modelData.name)} -n 200 --no-pager`, sv.modelData.name)
                }
                SToggle {
                    visible: sv.modelData.enabled === "enabled" || sv.modelData.enabled === "disabled"
                    checked: sv.modelData.enabled === "enabled"
                    onToggled: v => page.ctl(v ? "enable" : "disable", sv.modelData.name)
                }
            }
        }
    }
    SNote { text: "Переключатель — автозапуск при загрузке. Для системных служб появится запрос пароля." }
}
