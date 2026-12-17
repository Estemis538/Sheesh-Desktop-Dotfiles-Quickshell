import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.common
import qs.modules.common.functions

// Square clock face (big digits inside a ring of minute ticks). Pure visuals.
Item {
    id: root

    property int size: 170
    property string theme: "light"     // light | dark | glass | accent
    property bool use24h: true
    property bool secondsTicks: true
    property bool showDate: false
    property real radius: size * 0.22

    implicitWidth: size
    implicitHeight: size

    readonly property color bgColor: theme === "dark" ? "#141416"
        : theme === "glass" ? Qt.rgba(1, 1, 1, 0.16)
        : theme === "accent" ? Appearance.colors.colPrimaryContainer
        : "#fbfbfd"
    readonly property color fgColor: theme === "dark" || theme === "glass" ? "#ffffff"
        : theme === "accent" ? Appearance.colors.colOnPrimaryContainer
        : "#0c0c0e"
    readonly property color tickColor: ColorUtils.transparentize(fgColor, 0.72)
    readonly property color tickActiveColor: theme === "accent" ? Appearance.colors.colPrimary
        : theme === "light" ? "#ff9f0a" : "#ffd60a"

    property date now: new Date()
    Timer {
        interval: 1000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
    readonly property string timeText: {
        let h = now.getHours();
        if (!use24h) { h = h % 12; if (h === 0) h = 12; }
        const m = now.getMinutes();
        return h + ":" + (m < 10 ? "0" : "") + m;
    }

    RectangularShadow {
        anchors.fill: bg
        radius: bg.radius
        blur: 24
        spread: 0
        offset: Qt.vector2d(0, 6)
        color: Qt.rgba(0, 0, 0, root.theme === "glass" ? 0.12 : 0.28)
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: root.radius
        color: root.bgColor
        border.width: root.theme === "glass" ? 1 : 0
        border.color: Qt.rgba(1, 1, 1, 0.28)
    }

    // Minute ticks along the rounded-square edge
    Canvas {
        id: ticks
        anchors.fill: parent
        antialiasing: true
        property int second: root.now.getSeconds()
        onSecondChanged: if (root.secondsTicks) requestPaint()
        onWidthChanged: requestPaint()
        Connections {
            target: root
            function onThemeChanged() { ticks.requestPaint(); }
            function onSecondsTicksChanged() { ticks.requestPaint(); }
        }
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, h = height, cx = w / 2, cy = h / 2;
            const inset = w * 0.075;                // distance of the tick tips from the edge
            const half = w / 2 - inset;
            const r = Math.max(0, root.radius - inset * 0.9);
            ctx.lineCap = "round";
            for (let i = 0; i < 60; i++) {
                const a = (i / 60) * Math.PI * 2 - Math.PI / 2;
                const dx = Math.cos(a), dy = Math.sin(a);
                // Distance from the centre to the rounded square along this direction
                let t = half / Math.max(Math.abs(dx), Math.abs(dy));
                const px = Math.abs(dx * t), py = Math.abs(dy * t);
                if (px > half - r && py > half - r) {
                    // inside a corner: intersect with the corner circle
                    const ccx = half - r, ccy = half - r;
                    const b = Math.abs(dx) * ccx + Math.abs(dy) * ccy;
                    const c = ccx * ccx + ccy * ccy - r * r;
                    t = b + Math.sqrt(Math.max(0, b * b - c));
                }
                const major = i % 5 === 0;
                const len = w * (major ? 0.055 : 0.032);
                const x1 = cx + dx * t, y1 = cy + dy * t;
                const x2 = cx + dx * (t - len), y2 = cy + dy * (t - len);
                const active = root.secondsTicks && i <= ticks.second && ticks.second > 0;
                ctx.strokeStyle = active ? root.tickActiveColor : (major ? root.fgColor : root.tickColor);
                ctx.globalAlpha = active ? 1 : (major ? 0.55 : 1);
                ctx.lineWidth = Math.max(1, w * (major ? 0.012 : 0.008));
                ctx.beginPath();
                ctx.moveTo(x1, y1);
                ctx.lineTo(x2, y2);
                ctx.stroke();
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: -root.size * 0.02
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.timeText
            color: root.fgColor
            font.family: "Google Sans Flex"
            font.pixelSize: root.size * (root.timeText.length > 4 ? 0.29 : 0.33)
            font.weight: Font.Bold
            font.letterSpacing: -root.size * 0.008
            renderType: Text.NativeRendering
        }
        Text {
            visible: root.showDate
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale().toString(root.now, "ddd, d MMM")
            color: root.fgColor
            opacity: 0.6
            font.family: Appearance.font.family.main
            font.pixelSize: root.size * 0.075
            font.weight: Font.DemiBold
        }
    }
}
