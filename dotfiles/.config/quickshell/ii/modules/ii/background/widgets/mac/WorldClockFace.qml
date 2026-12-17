import QtQuick
import QtQuick.Layouts

MacCard {
    id: root
    padding: 14
    property date now: new Date()
    Timer { interval: 20000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }
    readonly property real localOffset: -now.getTimezoneOffset() / 60
    readonly property var cities: String(opts?.cities ?? "").split(";").map(s => s.trim()).filter(s => s.includes("=")).slice(0, 4).map(s => {
        const p = s.split("=");
        return { name: p[0].trim(), off: parseFloat(p[1]) || 0 };
    })
    RowLayout {
        anchors.fill: parent
        spacing: 6
        Repeater {
            model: root.cities
            ColumnLayout {
                id: col
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 4
                readonly property date t: new Date(root.now.getTime() + (modelData.off - root.localOffset) * 3600000)
                readonly property bool night: t.getHours() < 6 || t.getHours() >= 19
                readonly property int dayDiff: Math.round((new Date(t.getFullYear(), t.getMonth(), t.getDate()) - new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())) / 86400000)
                onTChanged: dial.requestPaint()
                Canvas {
                    id: dial
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 66
                    Layout.preferredHeight: 66
                    antialiasing: true
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const cx = width / 2, cy = height / 2, r = width / 2;
                        ctx.fillStyle = col.night ? "#1c1c1e" : "#f5f5f7";
                        ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.fill();
                        const fg = col.night ? "#ffffff" : "#1c1c1e";
                        ctx.strokeStyle = fg;
                        for (let i = 0; i < 12; i++) {
                            const a = i / 12 * Math.PI * 2;
                            ctx.globalAlpha = 0.5; ctx.lineWidth = 1.5;
                            ctx.beginPath();
                            ctx.moveTo(cx + Math.cos(a) * r * 0.86, cy + Math.sin(a) * r * 0.86);
                            ctx.lineTo(cx + Math.cos(a) * r * 0.74, cy + Math.sin(a) * r * 0.74);
                            ctx.stroke();
                        }
                        ctx.globalAlpha = 1;
                        ctx.lineCap = "round";
                        const hand = (ang, len, w, c) => {
                            const a = ang - Math.PI / 2;
                            ctx.strokeStyle = c; ctx.lineWidth = w;
                            ctx.beginPath(); ctx.moveTo(cx, cy);
                            ctx.lineTo(cx + Math.cos(a) * r * len, cy + Math.sin(a) * r * len); ctx.stroke();
                        };
                        const h = col.t.getHours() % 12, m = col.t.getMinutes();
                        hand((h + m / 60) / 12 * Math.PI * 2, 0.45, 3.5, fg);
                        hand(m / 60 * Math.PI * 2, 0.7, 2.5, fg);
                        ctx.fillStyle = "#ff9f0a";
                        ctx.beginPath(); ctx.arc(cx, cy, 2.5, 0, Math.PI * 2); ctx.fill();
                    }
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: col.modelData.name
                    color: root.fg
                    font.family: root.fontMain
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    readonly property real diff: col.modelData.off - root.localOffset
                    text: (col.dayDiff === 0 ? "Сегодня" : col.dayDiff > 0 ? "Завтра" : "Вчера") + ", " + (diff >= 0 ? "+" : "") + diff + " ч"
                    color: root.fgDim
                    font.family: root.fontMain
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }
        }
    }
}
