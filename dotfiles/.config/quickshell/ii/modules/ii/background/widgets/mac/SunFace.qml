import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    customBg: theme === "dark" ? "#1d2c4d" : "transparent"
    property date now: new Date()
    Timer { interval: 60000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: { root.now = new Date(); arc.requestPaint(); } }
    function toMin(str) {
        const m = /(\d+):(\d+)\s*(AM|PM)?/i.exec(str || "");
        if (!m) return -1;
        let h = parseInt(m[1]);
        if (m[3]) { h = h % 12; if (m[3].toUpperCase() === "PM") h += 12; }
        return h * 60 + parseInt(m[2]);
    }
    function fmt(min) { if (min < 0) return "--:--"; const h = Math.floor(min / 60), m = min % 60; return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m; }
    readonly property int rise: toMin(Weather.data?.sunrise)
    readonly property int set: toMin(Weather.data?.sunset)
    readonly property int nowMin: now.getHours() * 60 + now.getMinutes()
    readonly property real frac: rise < 0 || set <= rise ? 0.5 : (nowMin - rise) / (set - rise)
    readonly property bool day: frac >= 0 && frac <= 1
    onFracChanged: arc.requestPaint()
    ColumnLayout {
        anchors.fill: parent
        spacing: 2
        RowLayout {
            MaterialSymbol { text: root.day ? "wb_sunny" : "dark_mode"; iconSize: 16; fill: 1; color: root.day ? "#ffd60a" : "#c7d2fe" }
            Text { text: root.day ? "Закат" : "Восход"; color: root.fg; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold }
        }
        Text { text: root.fmt(root.day ? root.set : root.rise); color: root.fg; font.family: root.fontNum; font.pixelSize: 34; font.weight: Font.Normal }
        Canvas {
            id: arc
            Layout.fillWidth: true
            Layout.fillHeight: true
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const w = width, h = height, base = h - 4;
                ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.25);
                ctx.lineWidth = 1;
                ctx.beginPath(); ctx.moveTo(0, base); ctx.lineTo(w, base); ctx.stroke();
                ctx.lineWidth = 2;
                ctx.setLineDash([3, 4]);
                ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.45);
                ctx.beginPath();
                for (let i = 0; i <= 40; i++) {
                    const t = i / 40, x = t * w, y = base - Math.sin(t * Math.PI) * (h - 12);
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.stroke();
                ctx.setLineDash([]);
                const t = Math.max(0, Math.min(1, root.frac));
                const sx = t * w, sy = base - Math.sin(t * Math.PI) * (h - 12);
                ctx.fillStyle = root.day ? "#ffd60a" : "#c7d2fe";
                ctx.beginPath(); ctx.arc(sx, root.day ? sy : base, 6, 0, Math.PI * 2); ctx.fill();
            }
        }
        Text {
            text: "↑ " + root.fmt(root.rise) + "   ↓ " + root.fmt(root.set)
            color: root.fgDim; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold
        }
    }
}
