import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets.widgetCanvas

AbstractWidget {
    id: root

    required property string configEntryName
    required property int screenWidth
    required property int screenHeight
    required property int scaledScreenWidth
    required property int scaledScreenHeight
    required property real wallpaperScale
    property bool visibleWhenLocked: false
    property var configEntry: Config.options.background.widgets[configEntryName]
    property string placementStrategy: configEntry.placementStrategy
    property real targetX: Math.max(0, Math.min(configEntry.x, scaledScreenWidth - width))
    property real targetY : Math.max(0, Math.min(configEntry.y, scaledScreenHeight - height))
    x: targetX
    y: targetY
    animateXPos: !drag.active
    animateYPos: !drag.active
    visible: opacity > 0
    opacity: (GlobalStates.screenLocked && !visibleWhenLocked) ? 0 : 1
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }
    scale: (draggable && containsPress && (pressedButtons & Qt.LeftButton)) ? 1.05 : 1
    Behavior on scale {
        animation: Appearance.animation.elementResize.numberAnimation.createObject(this)
    }

    draggable: placementStrategy === "free" && (configEntry.draggable === undefined ? true : configEntry.draggable)
    drag.target: null

    property real dragStartX: 0
    property real dragStartY: 0

    // Right click opens the widget menu instead of falling through to the desktop menu
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    onPressed: (mouse) => {
        if (mouse.button === Qt.RightButton) {
            const p = root.mapToItem(null, mouse.x, mouse.y);
            GlobalStates.backgroundWidgetMenuRequested(root.configEntryName, QsWindow.window, p.x, p.y);
            mouse.accepted = true;
            return;
        }
        dragStartX = mouse.x
        dragStartY = mouse.y
    }

    onPositionChanged: (mouse) => {
        if (draggable && pressed && (pressedButtons & Qt.LeftButton)) {
            let newX = x + (mouse.x - dragStartX)
            let newY = y + (mouse.y - dragStartY)
            newX = Math.max(0, Math.min(newX, scaledScreenWidth - width))
            newY = Math.max(0, Math.min(newY, scaledScreenHeight - height))
            configEntry.x = newX
            configEntry.y = newY
        }
    }

    // ---- Reserve space in the desktop icon grid ----
    // The widget keeps its pixel size; DesktopShortcuts turns the rect into grid cells
    // for the current icon size. Reported only when not being dragged, so icons move
    // out of the way once the widget is dropped.
    property bool reservesDesktopSpace: true
    function reportDesktopRect() {
        if (!reservesDesktopSpace || pressed || width <= 0 || height <= 0) return;
        const screenName = QsWindow.window?.screen?.name ?? "";
        if (screenName !== "" && !DesktopShortcuts.isScreenActive(screenName)) return;
        DesktopShortcuts.reportWidgetRect(configEntryName, x, y, width, height);
    }
    Timer {
        id: reportTimer
        interval: 250
        onTriggered: root.reportDesktopRect()
    }
    onXChanged: reportTimer.restart()
    onYChanged: reportTimer.restart()
    onWidthChanged: reportTimer.restart()
    onHeightChanged: reportTimer.restart()
    onPressedChanged: if (!pressed) reportTimer.restart()
    Component.onCompleted: reportTimer.restart()

    property bool needsColText: false
    property color dominantColor: Appearance.colors.colPrimary
    property bool dominantColorIsDark: dominantColor.hslLightness < 0.5
    property color colText: {
        const onNormalBackground = (GlobalStates.screenLocked && Config.options.lock.blur.enable)
        const adaptiveColor = ColorUtils.colorWithLightness(Appearance.colors.colPrimary, (dominantColorIsDark ? 0.8 : 0.12))
        return onNormalBackground ? Appearance.colors.colOnLayer0 : adaptiveColor;
    }

    property bool wallpaperIsVideo: Config.options.background.wallpaperPath.endsWith(".mp4") || Config.options.background.wallpaperPath.endsWith(".webm") || Config.options.background.wallpaperPath.endsWith(".mkv") || Config.options.background.wallpaperPath.endsWith(".avi") || Config.options.background.wallpaperPath.endsWith(".mov")
    property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath
    
    onWallpaperPathChanged: refreshPlacementIfNeeded()
    onPlacementStrategyChanged: refreshPlacementIfNeeded()
    Connections {
        target: Config
        function onReadyChanged() { refreshPlacementIfNeeded() }
    }
    function refreshPlacementIfNeeded() {
        if (!Config.ready) return;
        if (root.placementStrategy === "free" && !root.needsColText) return;
        leastBusyRegionProc.wallpaperPath = root.wallpaperPath;
        leastBusyRegionProc.running = false;
        leastBusyRegionProc.running = true;
    }
    Process {
        id: leastBusyRegionProc
        property string wallpaperPath: root.wallpaperPath
        // TODO: make these less arbitrary
        property int contentWidth: 300
        property int contentHeight: 300
        property int horizontalPadding: 200
        property int verticalPadding: 200
        command: [Quickshell.shellPath("scripts/images/least-busy-region-venv.sh") // Comments to force the formatter to break lines
            , "--screen-width", Math.round(root.scaledScreenWidth) //
            , "--screen-height", Math.round(root.scaledScreenHeight) //
            , "--width", contentWidth //
            , "--height", contentHeight //
            , "--horizontal-padding", horizontalPadding //
            , "--vertical-padding", verticalPadding //
            , wallpaperPath //
            , ...(root.placementStrategy === "mostBusy" ? ["--busiest"] : [])
            // "--visual-output",
        ]
        stdout: StdioCollector {
            id: leastBusyRegionOutputCollector
            onStreamFinished: {
                const output = leastBusyRegionOutputCollector.text;
                // console.log("[Background] Least busy region output:", output)
                if (output.length === 0) return;
                const parsedContent = JSON.parse(output);
                root.dominantColor = parsedContent.dominant_color || Appearance.colors.colPrimary;
                if (root.placementStrategy === "free") return;
                root.targetX = parsedContent.center_x * root.wallpaperScale - root.width / 2;
                root.targetY  = parsedContent.center_y * root.wallpaperScale - root.height / 2;
            }
        }
    }
}

