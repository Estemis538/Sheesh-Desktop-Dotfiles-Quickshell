import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common

// iPhone-like depth effect: full photo (the wallpaper) → clock → cut-out subject on top.
// Must be placed right above the wallpaper item and share its parent.
Item {
    id: root

    required property Item wallpaperItem
    readonly property var cfg: Config.options.background.depthEffect
    readonly property string wallpaperPath: Config.options.background.wallpaperPath

    // Only when the subject belongs to the current wallpaper, otherwise it would not line up
    readonly property bool active: cfg.enable && cfg.foregroundPath.length > 0
        && cfg.backgroundPath === wallpaperPath

    opacity: (active && !(GlobalStates.screenLocked && !cfg.showWhenLocked)) ? 1 : 0
    visible: opacity > 0
    Behavior on opacity {
        NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
    }

    // The clock moves together with the photo (parallax), so the subject keeps covering the same part
    readonly property real offsetX: wallpaperItem.x - (width - wallpaperItem.width) / 2
    readonly property real offsetY: wallpaperItem.y - (height - wallpaperItem.height) / 2

    // Live position while dragging in edit mode (-1 = use config)
    property real previewX: -1
    property real previewY: -1
    readonly property real centerX: (previewX >= 0 ? previewX : cfg.x) * width
    readonly property real centerY: (previewY >= 0 ? previewY : cfg.y) * height

    readonly property alias clock: clock

    // Instantiate the presets service in the shell so its IPC (next/previous) is available
    readonly property int presetCount: DepthPresets.presets.length

    DepthClock {
        id: clock
        wallpaperItem: root.wallpaperItem
        x: Math.round(root.centerX - width / 2 + root.offsetX)
        y: Math.round(root.centerY - height / 2 + root.offsetY)
        sampleX: x - root.wallpaperItem.x
        sampleY: y - root.wallpaperItem.y
    }

    // Subject: positioned exactly like the wallpaper so both pictures line up
    Item {
        x: root.wallpaperItem.x
        y: root.wallpaperItem.y
        width: root.wallpaperItem.width
        height: root.wallpaperItem.height
        Image {
            anchors.fill: parent
            source: root.active ? ("file://" + root.cfg.foregroundPath) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            // Decode at display size, not the full 4K source (~45 MB → ~12 MB)
            sourceSize: Qt.size(width * (QsWindow.window?.devicePixelRatio ?? 1), height * (QsWindow.window?.devicePixelRatio ?? 1))
        }
    }
}
