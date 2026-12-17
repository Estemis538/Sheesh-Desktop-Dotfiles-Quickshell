import QtQuick

// Circular progress ring (0..1), animated
Canvas {
    id: root
    property real value: 0
    property color color: "#0a84ff"
    property color trackColor: Qt.rgba(1, 1, 1, 0.14)
    property real lineWidth: 10
    property real shown: Math.max(0, Math.min(1, value))
    Behavior on shown { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    onShownChanged: requestPaint()
    onColorChanged: requestPaint()
    onTrackColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    implicitWidth: 100
    implicitHeight: 100
    antialiasing: true
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const r = Math.min(width, height) / 2 - lineWidth / 2;
        const cx = width / 2, cy = height / 2;
        ctx.lineWidth = lineWidth;
        ctx.lineCap = "round";
        ctx.strokeStyle = trackColor;
        ctx.beginPath();
        ctx.arc(cx, cy, r, 0, Math.PI * 2);
        ctx.stroke();
        if (shown > 0.002) {
            ctx.strokeStyle = color;
            ctx.beginPath();
            ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * shown);
            ctx.stroke();
        }
    }
}
