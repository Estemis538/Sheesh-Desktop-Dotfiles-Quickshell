import QtQuick
import QtQuick.Layouts

MacCard {
    id: root
    property date now: new Date()
    Timer { interval: 60000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }
    readonly property var target: {
        const p = String(opts?.date ?? "").split("-").map(Number);
        return p.length === 3 && !p.some(isNaN) ? new Date(p[0], p[1] - 1, p[2]) : null;
    }
    readonly property int days: target ? Math.ceil((target - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 86400000) : 0
    function plural(n, f) {
        n = Math.abs(n) % 100; const n1 = n % 10;
        if (n > 10 && n < 20) return f[2];
        if (n1 > 1 && n1 < 5) return f[1];
        if (n1 === 1) return f[0];
        return f[2];
    }
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        RowLayout {
            spacing: 5
            Rectangle { width: 8; height: 8; radius: 4; color: "#ff9f0a" }
            Text { Layout.fillWidth: true; text: root.opts?.title || "Событие"; color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold; elide: Text.ElideRight }
        }
        Item { Layout.fillHeight: true }
        Text {
            text: !root.target ? "?" : root.days > 0 ? root.days : root.days === 0 ? "🎉" : Math.abs(root.days)
            color: root.fg
            font.family: root.fontNum
            font.pixelSize: 62
            font.weight: Font.Light
        }
        Text {
            text: !root.target ? "Укажите дату" : root.days > 0 ? root.plural(root.days, ["день остался", "дня осталось", "дней осталось"])
                : root.days === 0 ? "Сегодня!" : root.plural(root.days, ["день назад", "дня назад", "дней назад"])
            color: root.fgDim
            font.family: root.fontMain
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Text {
            visible: !!root.target
            text: root.target ? Qt.locale("ru_RU").toString(root.target, "d MMMM yyyy") : ""
            color: root.fgFaint
            font.family: root.fontMain
            font.pixelSize: 11
        }
    }
}
