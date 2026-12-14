import QtQuick
import Qt5Compat.GraphicalEffects
import qs.modules.common
import qs.modules.common.functions as CF

// Depth-effect clock with iPhone-like styles.
// wallpaperItem is sampled for the glass styles (blurred photo shows through the digits).
Item {
    id: root

    required property Item wallpaperItem
    property real sampleX: 0
    property real sampleY: 0
    readonly property var cfg: Config.options.background.depthEffect
    readonly property string styleName: cfg.style
    readonly property int pad: Math.round(cfg.size * 0.25) // room for glow / shadow

    width: face.implicitWidth + pad * 2
    height: face.implicitHeight + pad * 2
    opacity: cfg.opacity

    property date now: new Date()
    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        // The face has no seconds: only push a new time when the minute changes,
        // otherwise the whole effect chain (glow, blur, masks) re-renders every second
        onTriggered: {
            const d = new Date();
            if (d.getMinutes() !== root.now.getMinutes() || d.getHours() !== root.now.getHours() || d.getDate() !== root.now.getDate())
                root.now = d;
        }
    }
    // The rim (contour) chain is only used by the rim option and the outline style
    readonly property bool rimNeeded: cfg.rim || styleName === "outline"

    readonly property var gradients: ({
        sunset: ["#ffd29a", "#ff7a59", "#ff4f8b"],
        ocean: ["#a5f3ff", "#38bdf8", "#6366f1"],
        aurora: ["#b9ffd9", "#4ad6ff", "#b46bff"],
        candy: ["#ffe1f0", "#ffb3d9", "#c9a7ff"],
        fire: ["#fff3a0", "#ffb020", "#ff3b3b"],
        mono: ["#ffffff", "#d9dbe6", "#9aa0b4"]
    })
    readonly property var grad: gradients[cfg.gradientPreset] ?? gradients.sunset

    readonly property color mainColor: {
        switch (cfg.colorMode) {
        case "theme": return CF.ColorUtils.colorWithLightness(Appearance.colors.colPrimary, 0.82);
        case "black": return "#101014";
        case "custom": return (cfg.customColor ?? "").match(/^#[0-9A-Fa-f]{6}$/) ? cfg.customColor : "#ffffff";
        default: return "#ffffff";
        }
    }
    readonly property bool darkText: mainColor.hslLightness < 0.4

    // ---- Mask sources: rendered once into textures, shared by all effects ----
    Item {
        id: maskItem
        anchors.fill: parent
        DepthClockFace {
            id: face
            x: root.pad
            y: root.pad
            width: implicitWidth
            now: root.now
            textColor: "white"
        }
    }
    ShaderEffectSource {
        id: maskSource
        anchors.fill: parent
        sourceItem: maskItem
        hideSource: true
        visible: false
        smooth: true
    }
    // Contour of the digits: dilated mask minus the mask itself
    readonly property real rimWidth: styleName === "outline" ? Math.max(2, cfg.size * 0.018) : Math.max(1.5, cfg.size * 0.009)
    Glow {
        id: dilated
        anchors.fill: parent
        visible: false
        source: maskSource
        radius: root.rimWidth
        samples: Math.min(64, Math.round(radius * 2 + 1))
        spread: 1
        color: "white"
        transparentBorder: true
    }
    OpacityMask {
        id: rimItem
        anchors.fill: parent
        source: dilated
        maskSource: maskSource
        invert: true
    }
    ShaderEffectSource {
        id: rimSource
        anchors.fill: parent
        sourceItem: rimItem
        live: root.rimNeeded
        hideSource: true
        visible: false
        smooth: true
    }

    // ---- Soft shadow under every style (keeps the digits readable) ----
    // (DropShadow would also paint the white mask itself, so the shadow is built by hand)
    Item {
        anchors.fill: parent
        visible: root.cfg.shadow && root.styleName !== "neon"
        ColorOverlay {
            id: shadowShape
            anchors.fill: parent
            visible: false
            source: maskSource
            color: root.darkText ? "white" : "black"
        }
        FastBlur {
            anchors.fill: parent
            anchors.topMargin: root.cfg.size * 0.02
            anchors.bottomMargin: -root.cfg.size * 0.02
            source: shadowShape
            opacity: root.darkText ? 0.3 : (root.styleName === "glass" || root.styleName === "liquid" || root.styleName === "outline" ? 0.22 : 0.38)
            radius: Math.max(12, root.cfg.size * 0.12)
            transparentBorder: true
        }
    }

    // Only the active style exists
    Loader {
        anchors.fill: parent
        sourceComponent: {
            switch (root.styleName) {
            case "solid": return solidStyle;
            case "glass":
            case "liquid": return glassStyle;
            case "outline": return outlineStyle;
            case "gradient": return gradientStyle;
            case "neon": return neonStyle;
            default: return glossyStyle;
            }
        }
    }

    Component {
        id: solidStyle
        ColorOverlay {
            source: maskSource
            color: root.mainColor
        }
    }

    // Glossy: vertical shine + specular band on the upper half
    Component {
        id: glossyStyle
        Item {
            LinearGradient {
                anchors.fill: parent
                source: maskSource
                start: Qt.point(0, root.pad)
                end: Qt.point(0, root.height - root.pad)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.lighter(root.mainColor, 1.25) }
                    GradientStop { position: 0.5; color: root.mainColor }
                    GradientStop { position: 1.0; color: Qt.darker(root.mainColor, root.darkText ? 1.1 : 1.35) }
                }
            }
            LinearGradient {
                anchors.fill: parent
                source: maskSource
                start: Qt.point(0, root.pad)
                end: Qt.point(0, root.height * 0.55)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#b0ffffff" }
                    GradientStop { position: 0.45; color: "#40ffffff" }
                    GradientStop { position: 0.5; color: "#00ffffff" }
                    GradientStop { position: 1.0; color: "#00ffffff" }
                }
            }
            ColorOverlay {
                anchors.fill: parent
                visible: root.cfg.rim
                source: rimSource
                color: "white"
                opacity: 0.4
            }
        }
    }

    // Glass / Liquid glass: blurred photo seen through the digits
    Component {
        id: glassStyle
        Item {
            id: glass
            readonly property bool liquid: root.styleName === "liquid"
            ShaderEffectSource {
                id: behind
                visible: false
                width: root.width
                height: root.height
                sourceItem: root.wallpaperItem
                // Our position in the wallpaper's coordinates (set by the layer)
                sourceRect: Qt.rect(root.sampleX, root.sampleY, root.width, root.height)
            }
            FastBlur {
                id: blurredBehind
                visible: false
                anchors.fill: parent
                source: behind
                radius: glass.liquid ? 14 : 40
            }
            BrightnessContrast {
                id: brightBehind
                visible: false
                anchors.fill: parent
                source: blurredBehind
                brightness: glass.liquid ? 0.14 : 0.25
                contrast: glass.liquid ? 0.12 : 0
            }
            OpacityMask {
                anchors.fill: parent
                source: brightBehind
                maskSource: maskSource
            }
            // milky tint
            ColorOverlay {
                anchors.fill: parent
                source: maskSource
                // ColorOverlay keeps the mask's alpha, so the strength goes into opacity
                color: root.mainColor
                opacity: glass.liquid ? 0.16 : 0.34
            }
            // diagonal specular highlight
            LinearGradient {
                anchors.fill: parent
                source: maskSource
                start: Qt.point(0, 0)
                end: Qt.point(root.width * 0.6, root.height)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: glass.liquid ? "#a0ffffff" : "#70ffffff" }
                    GradientStop { position: 0.45; color: "#18ffffff" }
                    GradientStop { position: 1.0; color: "#00ffffff" }
                }
            }
            // bright rim, stronger on top
            LinearGradient {
                anchors.fill: parent
                visible: root.cfg.rim
                source: rimSource
                start: Qt.point(0, root.pad)
                end: Qt.point(0, root.height - root.pad)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: glass.liquid ? "#f0ffffff" : "#a0ffffff" }
                    GradientStop { position: 1.0; color: glass.liquid ? "#50ffffff" : "#30ffffff" }
                }
            }
        }
    }

    Component {
        id: outlineStyle
        ColorOverlay {
            source: rimSource
            color: root.mainColor
        }
    }

    Component {
        id: gradientStyle
        LinearGradient {
            source: maskSource
            start: Qt.point(root.pad, root.pad)
            end: Qt.point(root.width - root.pad, root.height - root.pad)
            gradient: Gradient {
                GradientStop { position: 0.0; color: root.grad[0] }
                GradientStop { position: 0.5; color: root.grad[1] }
                GradientStop { position: 1.0; color: root.grad[2] }
            }
        }
    }

    Component {
        id: neonStyle
        Item {
            ColorOverlay {
                id: neonCore
                anchors.fill: parent
                source: maskSource
                color: root.cfg.colorMode === "white" ? root.grad[1] : root.mainColor
                visible: false
            }
            Glow {
                anchors.fill: parent
                source: neonCore
                radius: Math.max(10, root.cfg.size * 0.12)
                samples: Math.min(64, Math.round(radius * 2 + 1))
                spread: 0.25
                color: neonCore.color
                transparentBorder: true
            }
            ColorOverlay {
                anchors.fill: parent
                source: maskSource
                color: Qt.lighter(neonCore.color, 1.6)
            }
        }
    }
}
