import QtQuick
import Quickshell
import qs.modules.common

// Text of the depth-effect clock (date + time) in one of several layouts.
// Drawn in a single colour; the styles in DepthClock use it as a mask.
Item {
    id: root

    property var cfg: Config.options.background.depthEffect
    property color textColor: "white"
    property bool outlineOnly: false
    property color outlineColor: "white"
    property date now: new Date()

    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight

    // Font presets. System fonts use variable axes of Google Sans Flex; the others are bundled
    // in assets/fonts/depth and loaded only here (not installed system-wide).
    readonly property var fontPresets: ({
        flex: { family: "Google Sans Flex", axes: { "wdth": 100, "ROND": 0 } },
        rounded: { family: "Google Sans Flex", axes: { "wdth": 100, "ROND": 100 } },
        condensed: { family: "Google Sans Flex", axes: { "wdth": 25, "ROND": 0, "opsz": 144 } },
        wide: { family: "Google Sans Flex", axes: { "wdth": 151, "ROND": 30 } },
        italic: { family: "Google Sans Flex", axes: { "wdth": 90, "slnt": -10 } },
        fira: { family: "Fira Sans", axes: ({}) },
        compressed: { family: "Fira Sans Compressed", axes: ({}) },
        serif: { family: "DejaVu Serif", axes: ({}) },
        cantarell: { family: "Cantarell", axes: ({}) },
        inter: { file: "Inter.ttf", axes: { "opsz": 32 } },
        outfit: { file: "Outfit.ttf", axes: ({}) },
        bebas: { file: "BebasNeue.ttf", axes: ({}) },
        anton: { file: "Anton.ttf", axes: ({}) },
        playfair: { file: "PlayfairDisplay.ttf", axes: ({}) },
        dmserif: { file: "DMSerifDisplay.ttf", axes: ({}) },
        unbounded: { file: "Unbounded.ttf", axes: ({}) },
        spacegrotesk: { file: "SpaceGrotesk.ttf", axes: ({}) },
        orbitron: { file: "Orbitron.ttf", axes: ({}) },
        righteous: { file: "Righteous.ttf", axes: ({}) },
        monoton: { file: "Monoton.ttf", axes: ({}) },
        pacifico: { file: "Pacifico.ttf", axes: ({}) },
        // Tall & bold (iOS 16/17 "rail" look)
        oswald: { file: "Oswald.ttf", axes: ({}) },
        leaguegothic: { file: "LeagueGothic.ttf", axes: ({}) },
        bigshoulders: { file: "BigShoulders.ttf", axes: ({}) },
        antonio: { file: "Antonio.ttf", axes: ({}) },
        teko: { file: "Teko.ttf", axes: ({}) },
        barlowblack: { file: "BarlowCondensedBlack.ttf", axes: ({}) },
        sairablack: { file: "SairaXCondBlack.ttf", axes: ({}) },
        alumni: { file: "AlumniSans.ttf", axes: ({}) },
        sixcaps: { file: "SixCaps.ttf", axes: ({}) }
    })
    readonly property var fontPreset: fontPresets[cfg.font] ?? fontPresets.flex
    FontLoader {
        id: bundledFont
        source: Quickshell.shellPath("assets/fonts/depth/" + (root.fontPreset.file ?? "Inter.ttf"))
    }
    readonly property string fontFamily: root.fontPreset.file
        ? (bundledFont.status === FontLoader.Ready ? bundledFont.name : "Google Sans Flex")
        : root.fontPreset.family

    readonly property string hours: {
        let h = now.getHours();
        if (!cfg.use24h) {
            h = h % 12;
            if (h === 0) h = 12;
        }
        const s = String(h);
        return cfg.leadingZero ? s.padStart(2, "0") : s;
    }
    readonly property string minutes: String(now.getMinutes()).padStart(2, "0")
    readonly property string dateText: {
        const l = Qt.locale();
        const s = cfg.layout === "editorial" ? l.toString(now, "dddd") : l.toString(now, "dddd, d MMMM");
        return s.charAt(0).toUpperCase() + s.slice(1);
    }
    readonly property real timeSize: cfg.size
    readonly property real dateSize: Math.max(10, cfg.size * cfg.dateScale)

    component FaceText: Text {
        property int w: Font.Normal
        color: root.outlineOnly ? "transparent" : root.textColor
        style: root.outlineOnly ? Text.Outline : Text.Normal
        styleColor: root.outlineColor
        renderType: Text.QtRendering
        horizontalAlignment: Text.AlignHCenter
        anchors.horizontalCenter: parent.horizontalCenter
        font.family: root.fontFamily
        // Pass the weight to the wght axis too, so variable fonts really get bolder
        font.variableAxes: Object.assign({}, root.fontPreset.axes, { "wght": w })
        font.weight: w
        font.letterSpacing: root.cfg.letterSpacing
        font.hintingPreference: Font.PreferNoHinting
    }

    Column {
        id: column
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 0

        FaceText {
            id: dateTop
            visible: root.cfg.showDate && root.cfg.layout !== "dateBelow" && root.cfg.layout !== "minimal"
            text: root.cfg.layout === "editorial" ? root.dateText.toUpperCase() : root.dateText
            font.pixelSize: root.dateSize
            w: Font.DemiBold
            font.letterSpacing: root.cfg.layout === "editorial" ? root.dateSize * 0.45 : root.cfg.letterSpacing * 0.2
            bottomPadding: -root.timeSize * 0.06 + root.cfg.dateGap
        }

        // Single line "12:34"
        FaceText {
            visible: root.cfg.layout !== "stacked"
            text: root.hours + ":" + root.minutes
            font.pixelSize: root.timeSize
            w: root.cfg.weight
            lineHeight: 0.92
        }

        // Stacked "12 / 34"
        FaceText {
            visible: root.cfg.layout === "stacked"
            text: root.hours
            font.pixelSize: root.timeSize
            w: root.cfg.weight
            lineHeight: 0.8
            bottomPadding: root.cfg.lineGap
        }
        FaceText {
            visible: root.cfg.layout === "stacked"
            text: root.minutes
            font.pixelSize: root.timeSize
            w: root.cfg.weight
            lineHeight: 0.8
        }

        FaceText {
            visible: root.cfg.showDate && root.cfg.layout === "dateBelow"
            text: root.dateText
            font.pixelSize: root.dateSize
            w: Font.Medium
            topPadding: root.timeSize * 0.02 + root.cfg.dateGap
        }
        // Editorial: day number under the time
        FaceText {
            visible: root.cfg.showDate && root.cfg.layout === "editorial"
            text: Qt.locale().toString(root.now, "d MMMM").toUpperCase()
            font.pixelSize: root.dateSize * 0.8
            w: Font.Normal
            font.letterSpacing: root.dateSize * 0.35
            topPadding: root.cfg.dateGap
            opacity: 0.85
        }
    }
}
