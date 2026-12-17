import QtQuick
import QtQuick.Effects
import qs.modules.common
import qs.modules.common.functions

// Base of every macOS-like widget face: size presets, theme palette, rounded card.
Item {
    id: root
    property string size: "small"            // small | medium | large
    property var opts: ({})
    property string instId: ""
    property string theme: opts?.theme ?? "dark"
    property real radius: 26
    property real padding: 15
    property bool showBackground: true
    property color customBg: "transparent"
    property bool shadow: true

    readonly property var dims: ({ "small": [170, 170], "medium": [360, 170], "large": [360, 376] })[size] ?? [170, 170]
    implicitWidth: dims[0]
    implicitHeight: dims[1]
    readonly property bool isSmall: size === "small"
    readonly property bool isLarge: size === "large"

    readonly property bool light: theme === "light"
    readonly property color bg: customBg.a > 0 ? customBg
        : theme === "light" ? Qt.rgba(0.97, 0.97, 0.98, 0.93)
        : theme === "glass" ? Qt.rgba(1, 1, 1, 0.15)
        : theme === "accent" ? Appearance.colors.colPrimaryContainer
        : Qt.rgba(0.11, 0.11, 0.13, 0.80)
    readonly property color fg: theme === "light" ? "#1c1c1e" : theme === "accent" ? Appearance.colors.colOnPrimaryContainer : "#ffffff"
    readonly property color fgDim: ColorUtils.transparentize(fg, 0.42)
    readonly property color fgFaint: ColorUtils.transparentize(fg, 0.66)
    readonly property color track: ColorUtils.transparentize(fg, 0.86)
    readonly property color accent: theme === "accent" ? Appearance.colors.colPrimary : "#0a84ff"
    readonly property string fontMain: Appearance.font.family.main
    readonly property string fontNum: "Google Sans Flex"

    default property alias content: inner.data

    RectangularShadow {
        visible: root.showBackground && root.shadow
        anchors.fill: bgRect
        radius: bgRect.radius
        blur: 24
        offset: Qt.vector2d(0, 6)
        color: Qt.rgba(0, 0, 0, root.theme === "glass" ? 0.12 : 0.28)
    }
    Rectangle {
        id: bgRect
        visible: root.showBackground
        anchors.fill: parent
        radius: root.radius
        color: root.bg
        border.width: root.theme === "glass" || root.theme === "dark" ? 1 : 0
        border.color: Qt.rgba(1, 1, 1, root.theme === "glass" ? 0.28 : 0.07)
    }
    Item {
        id: inner
        z: 1
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
