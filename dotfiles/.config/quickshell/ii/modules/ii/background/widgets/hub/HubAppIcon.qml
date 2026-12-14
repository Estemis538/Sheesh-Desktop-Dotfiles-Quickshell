import QtQuick
import Quickshell
import Quickshell.Widgets

/**
 * Resolves an icon-theme name (e.g. "firefox", "spotify") or a literal file
 * path - as stored for quick-launch apps and preset entries - into an image,
 * falling back to a generic executable icon when the name isn't found.
 * Mirrors the Quickshell.iconPath() + IconImage usage already established in
 * MusicWidget.qml for its Spotify shortcut button.
 */
IconImage {
    id: root
    property string iconName: ""
    implicitSize: 24
    source: Quickshell.iconPath(root.iconName, "application-x-executable")
    smooth: true
    mipmap: true
}
