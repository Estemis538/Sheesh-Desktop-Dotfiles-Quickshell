pragma Singleton
import QtQuick
import Quickshell
import qs.modules.common

// Colours of the "Параметры" app: one solid calm background, slightly lighter grouped cards.
Singleton {
    readonly property color bg: "#1c1c1f"
    readonly property color card: "#252529"
    readonly property color cardHover: "#2d2d32"
    readonly property color cardPressed: "#222226"
    readonly property color hover: Qt.rgba(1, 1, 1, 0.055)
    readonly property color pressed: Qt.rgba(1, 1, 1, 0.03)
    readonly property color selected: Qt.rgba(1, 1, 1, 0.075)
    readonly property color field: "#18181b"
    readonly property color control: Qt.rgba(1, 1, 1, 0.08)
    readonly property color controlHover: Qt.rgba(1, 1, 1, 0.13)
    readonly property color border: Qt.rgba(1, 1, 1, 0.05)
    readonly property color divider: Qt.rgba(1, 1, 1, 0.06)
    readonly property color fg: "#ececf0"
    readonly property color fgDim: Qt.rgba(0.93, 0.93, 0.95, 0.58)
    readonly property color fgFaint: Qt.rgba(0.93, 0.93, 0.95, 0.34)
    readonly property color accent: "#5b8def"
    readonly property color accentHover: "#7aa3f5"
    readonly property color accentSoft: Qt.rgba(0.36, 0.55, 0.94, 0.16)
    readonly property color ok: "#4cc38a"
    readonly property color warn: "#e9a23b"
    readonly property color danger: "#ec5f59"
    readonly property string font: Appearance.font.family.main
    readonly property string mono: Appearance.font.family.monospace ?? "monospace"
    readonly property int radius: 12
}
