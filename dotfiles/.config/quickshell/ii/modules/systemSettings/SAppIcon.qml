import QtQuick
import Quickshell
import Quickshell.Widgets

// Icon of a desktop app by icon name, with a neutral fallback
IconImage {
    id: ic
    property string name: ""
    implicitSize: 28
    source: Quickshell.iconPath(name, "application-x-executable")
    asynchronous: true
}
