import QtQuick

// Small area chart. values: numbers; maxValue 0 = auto-scale
Canvas {
    id: root
    property var values: []
    property real maxValue: 1
    property color color: "#0a84ff"
    property bool fill: true
    property real lineWidth: 2
    onValuesChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    antialiasing: true
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const v = values ?? [];
        if (v.length < 2) return;
        const max = maxValue > 0 ? maxValue : Math.max(1e-9, ...v) * 1.15;
        const n = Math.max(v.length, 2);
        const step = width / (n - 1);
        const y = val => height - lineWidth - (height - lineWidth * 2) * Math.max(0, Math.min(1, val / max));
        ctx.beginPath();
        ctx.moveTo(0, y(v[0]));
        for (let i = 1; i < v.length; i++) {
            const x0 = (i - 1) * step, x1 = i * step;
            const xm = (x0 + x1) / 2;
            ctx.bezierCurveTo(xm, y(v[i - 1]), xm, y(v[i]), x1, y(v[i]));
        }
        ctx.lineWidth = lineWidth;
        ctx.strokeStyle = color;
        ctx.lineJoin = "round";
        ctx.stroke();
        if (fill) {
            ctx.lineTo((v.length - 1) * step, height);
            ctx.lineTo(0, height);
            ctx.closePath();
            const g = ctx.createLinearGradient(0, 0, 0, height);
            g.addColorStop(0, Qt.rgba(color.r, color.g, color.b, 0.38));
            g.addColorStop(1, Qt.rgba(color.r, color.g, color.b, 0));
            ctx.fillStyle = g;
            ctx.fill();
        }
    }
}
