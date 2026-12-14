import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Effects

/**
 * Bottom audio wave strip that reacts to live playback levels.
 */
Canvas {
    id: root

    property list<var> points: []
    property list<var> smoothPoints: []
    property real maxVisualizerValue: 1000
    property int smoothing: 2
    property bool live: true
    property color color: Appearance.m3colors.m3primary
    property real fillOpacity: 0.42
    property real lineOpacity: 0.75

    onPointsChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);

        const values = root.points;
        const maxVal = root.maxVisualizerValue || 1;
        const h = height;
        const w = width;
        const n = values.length;
        if (n < 2)
            return;

        root.smoothPoints = [];
        for (let i = 0; i < n; ++i) {
            let sum = 0;
            let count = 0;
            for (let j = -root.smoothing; j <= root.smoothing; ++j) {
                const idx = Math.max(0, Math.min(n - 1, i + j));
                sum += values[idx];
                count++;
            }
            root.smoothPoints.push(sum / count);
        }
        if (!root.live)
            root.smoothPoints.fill(0);

        ctx.beginPath();
        ctx.moveTo(0, h);
        for (let i = 0; i < n; ++i) {
            const x = i * w / (n - 1);
            const y = h - (root.smoothPoints[i] / maxVal) * h * 0.92;
            ctx.lineTo(x, y);
        }
        ctx.lineTo(w, h);
        ctx.closePath();

        ctx.fillStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, root.fillOpacity);
        ctx.fill();

        ctx.beginPath();
        for (let i = 0; i < n; ++i) {
            const x = i * w / (n - 1);
            const y = h - (root.smoothPoints[i] / maxVal) * h * 0.92;
            if (i === 0)
                ctx.moveTo(x, y);
            else
                ctx.lineTo(x, y);
        }
        ctx.strokeStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, root.lineOpacity);
        ctx.lineWidth = 2;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        ctx.stroke();
    }

    layer.enabled: true
    layer.effect: MultiEffect {
        source: root
        saturation: 0.35
        blurEnabled: true
        blurMax: 5
        blur: 0.35
    }
}
