import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Apple-style weather card. size: "small" (square) or "wide" (with hourly forecast).
Item {
    id: root

    property string size: "wide"
    property string theme: "auto"      // auto | glass | dark
    property string cityLabel: ""
    property int hours: 6
    property real radius: 26
    property real unit: 1               // scale factor (1 = 170px tall)

    readonly property bool wide: size === "wide"
    implicitHeight: 170 * unit
    implicitWidth: (wide ? 360 : 170) * unit

    readonly property var d: Weather.data
    readonly property string code: String(d?.wCode ?? "113")
    readonly property bool isDay: d?.isDay ?? true
    // Rough condition groups for the sky colours
    readonly property string sky: {
        const c = parseInt(code);
        if ([113].includes(c)) return "clear";
        if ([116].includes(c)) return "partly";
        if ([119, 122, 143, 248, 260].includes(c)) return "cloudy";
        if (c >= 179 && [179, 182, 185, 227, 230, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377, 392, 395].includes(c)) return "snow";
        return "rain";
    }
    readonly property var skyColors: {
        if (!isDay) return sky === "clear" || sky === "partly" ? ["#0b1a3a", "#27406f"] : ["#1b2433", "#3a4658"];
        switch (sky) {
        case "clear": return ["#2f7fe0", "#69b2f5"];
        case "partly": return ["#3b78c9", "#7fa9da"];
        case "cloudy": return ["#5d7390", "#8ea0b6"];
        case "snow": return ["#6f8aa8", "#a9bccf"];
        default: return ["#45566c", "#6f7f93"];
        }
    }

    function tempNumber(t) {
        const s = String(t ?? "");
        const m = /-?\d+/.exec(s);
        return m ? m[0] + "°" : "--°";
    }
    function iconFor(c, day) {
        const name = Icons.getWeatherIcon(String(c)) ?? "cloud";
        if (!day && name === "clear_day") return "clear_night";
        if (!day && name === "partly_cloudy_day") return "partly_cloudy_night";
        return name;
    }
    readonly property string city: cityLabel !== "" ? cityLabel : (d?.city && d.city !== 0 ? d.city : "—")

    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        blur: 26
        offset: Qt.vector2d(0, 6)
        color: Qt.rgba(0, 0, 0, root.theme === "glass" ? 0.12 : 0.3)
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: root.radius
        border.width: root.theme === "glass" ? 1 : 0
        border.color: Qt.rgba(1, 1, 1, 0.25)
        color: root.theme === "dark" ? "#17181c" : root.theme === "glass" ? Qt.rgba(1, 1, 1, 0.14) : root.skyColors[0]
        gradient: root.theme === "auto" ? skyGradient : null
        Gradient {
            id: skyGradient
            GradientStop { position: 0; color: root.skyColors[0] }
            GradientStop { position: 1; color: root.skyColors[1] }
        }
    }

    readonly property color fg: "white"
    readonly property real pad: 16 * unit

    // ── Small (square) layout ──
    ColumnLayout {
        visible: !root.wide
        anchors.fill: parent
        anchors.margins: root.pad
        spacing: 0
        RowLayout {
            spacing: 3 * root.unit
            Text {
                text: root.city
                color: root.fg
                font.family: Appearance.font.family.main
                font.pixelSize: 15 * root.unit
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.maximumWidth: root.width - root.pad * 2 - 16 * root.unit
            }
            MaterialSymbol { text: "near_me"; iconSize: 12 * root.unit; fill: 1; color: root.fg }
        }
        Text {
            text: root.tempNumber(root.d?.temp)
            color: root.fg
            font.family: "Google Sans Flex"
            font.pixelSize: 46 * root.unit
            font.weight: Font.Light
            Layout.topMargin: -4 * root.unit
        }
        Item { Layout.fillHeight: true }
        MaterialSymbol {
            text: root.iconFor(root.code, root.isDay)
            iconSize: 20 * root.unit
            fill: 1
            color: root.fg
        }
        Text {
            Layout.fillWidth: true
            text: root.d?.desc || ""
            color: root.fg
            font.family: Appearance.font.family.main
            font.pixelSize: 12.5 * root.unit
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            text: "↑" + root.tempNumber(root.d?.high) + "  ↓" + root.tempNumber(root.d?.low)
            color: root.fg
            opacity: 0.85
            font.family: Appearance.font.family.main
            font.pixelSize: 12 * root.unit
            font.weight: Font.Medium
        }
    }

    // ── Wide layout with hourly forecast ──
    ColumnLayout {
        visible: root.wide
        anchors.fill: parent
        anchors.margins: root.pad
        anchors.bottomMargin: root.pad * 0.8
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            spacing: 0
            ColumnLayout {
                spacing: 0
                RowLayout {
                    spacing: 3 * root.unit
                    Text {
                        text: root.city
                        color: root.fg
                        font.family: Appearance.font.family.main
                        font.pixelSize: 15 * root.unit
                        font.weight: Font.DemiBold
                    }
                    MaterialSymbol { text: "near_me"; iconSize: 12 * root.unit; fill: 1; color: root.fg }
                }
                Text {
                    text: root.tempNumber(root.d?.temp)
                    color: root.fg
                    font.family: "Google Sans Flex"
                    font.pixelSize: 40 * root.unit
                    font.weight: Font.Light
                    Layout.topMargin: -4 * root.unit
                }
            }
            Item { Layout.fillWidth: true }
            ColumnLayout {
                spacing: 1 * root.unit
                Layout.alignment: Qt.AlignTop
                MaterialSymbol {
                    Layout.alignment: Qt.AlignRight
                    text: root.iconFor(root.code, root.isDay)
                    iconSize: 20 * root.unit
                    fill: 1
                    color: root.fg
                }
                Text {
                    Layout.alignment: Qt.AlignRight
                    text: root.d?.desc || ""
                    color: root.fg
                    font.family: Appearance.font.family.main
                    font.pixelSize: 12.5 * root.unit
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    Layout.maximumWidth: 150 * root.unit
                }
                Text {
                    Layout.alignment: Qt.AlignRight
                    text: "↑" + root.tempNumber(root.d?.high) + "  ↓" + root.tempNumber(root.d?.low)
                    color: root.fg
                    font.family: Appearance.font.family.main
                    font.pixelSize: 12 * root.unit
                    font.weight: Font.Medium
                }
            }
        }
        Item { Layout.fillHeight: true }
        Row {
            id: hourRow
            Layout.fillWidth: true
            Layout.preferredHeight: 52 * root.unit
            readonly property var hoursList: (root.d?.hourly ?? []).slice(0, Math.max(3, Math.min(8, root.hours)))
            Repeater {
                model: hourRow.hoursList
                delegate: Column {
                    required property var modelData
                    required property int index
                    width: hourRow.width / Math.max(1, hourRow.hoursList.length)
                    spacing: 3 * root.unit
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: index === 0 ? "Сейчас" : modelData.label
                        color: root.fg
                        opacity: 0.85
                        font.family: Appearance.font.family.main
                        font.pixelSize: 11 * root.unit
                        font.weight: Font.DemiBold
                    }
                    MaterialSymbol {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.iconFor(modelData.code, modelData.isDay)
                        iconSize: 18 * root.unit
                        fill: 1
                        color: root.fg
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.temp
                        color: root.fg
                        font.family: Appearance.font.family.main
                        font.pixelSize: 13 * root.unit
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
