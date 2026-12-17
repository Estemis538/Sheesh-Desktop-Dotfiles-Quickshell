import QtQuick
import qs.modules.common

MacCard {
    id: root
    padding: 8
    property date now: new Date()
    readonly property bool showSeconds: opts?.seconds ?? true
    readonly property bool showNumbers: opts?.numbers ?? true
    Timer {
        interval: root.showSeconds ? 1000 : 15000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: { root.now = new Date(); dial.requestPaint(); }
    }
    onThemeChanged: dial.requestPaint()
    Canvas {
        id: dial
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const cx = width / 2, cy = height / 2, r = Math.min(width, height) / 2;
            ctx.fillStyle = root.fg;
            ctx.strokeStyle = root.fg;
            ctx.textAlign = "center";
            ctx.textBaseline = "middle";
            ctx.font = "600 " + Math.round(r * 0.2) + "px '" + root.fontNum + "'";
            for (let i = 0; i < 60; i++) {
                const a = i / 60 * Math.PI * 2 - Math.PI / 2;
                if (i % 5 === 0 && root.showNumbers) {
                    const n = i === 0 ? 12 : i / 5;
                    ctx.globalAlpha = 1;
                    ctx.fillText(String(n), cx + Math.cos(a) * r * 0.76, cy + Math.sin(a) * r * 0.76);
                } else {
                    const major = i % 5 === 0;
                    ctx.globalAlpha = major ? 0.9 : 0.35;
                    ctx.lineWidth = major ? 2.5 : 1;
                    ctx.beginPath();
                    ctx.moveTo(cx + Math.cos(a) * r * 0.95, cy + Math.sin(a) * r * 0.95);
                    ctx.lineTo(cx + Math.cos(a) * r * (major ? 0.83 : 0.89), cy + Math.sin(a) * r * (major ? 0.83 : 0.89));
                    ctx.stroke();
                }
            }
            ctx.globalAlpha = 1;
            const h = root.now.getHours() % 12, m = root.now.getMinutes(), s = root.now.getSeconds();
            const hand = (angle, len, w, color, tail) => {
                const a = angle - Math.PI / 2;
                ctx.strokeStyle = color;
                ctx.lineWidth = w;
                ctx.lineCap = "round";
                ctx.beginPath();
                ctx.moveTo(cx - Math.cos(a) * r * tail, cy - Math.sin(a) * r * tail);
                ctx.lineTo(cx + Math.cos(a) * r * len, cy + Math.sin(a) * r * len);
                ctx.stroke();
            };
            hand((h + m / 60) / 12 * Math.PI * 2, 0.48, r * 0.075, root.fg, 0);
            hand((m + s / 60) / 60 * Math.PI * 2, 0.72, r * 0.05, root.fg, 0);
            ctx.fillStyle = root.fg;
            ctx.beginPath(); ctx.arc(cx, cy, r * 0.065, 0, Math.PI * 2); ctx.fill();
            if (root.showSeconds) {
                hand(s / 60 * Math.PI * 2, 0.8, 1.6, "#ff9f0a", 0.16);
                ctx.fillStyle = "#ff9f0a";
                ctx.beginPath(); ctx.arc(cx, cy, r * 0.035, 0, Math.PI * 2); ctx.fill();
            }
        }
    }
}
